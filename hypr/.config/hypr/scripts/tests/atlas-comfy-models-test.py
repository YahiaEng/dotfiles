#!/usr/bin/env python3
"""Exercise Civitai file selection and verified download publication offline."""

from dataclasses import replace
import hashlib
import io
import json
import os
from pathlib import Path
import runpy
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch
from urllib.error import HTTPError

module = runpy.run_path(str(Path(__file__).resolve().parents[1] / "atlas-comfy-models.py"))
namespace = module["install"].__globals__
PONY = module["PONY"]
ORIGIN = module["ORIGIN"]
RED = "https://civitai.red"
PAYLOAD = b"safe weights fixture"
WEIGHT = replace(PONY, size=len(PAYLOAD), sha256=hashlib.sha256(PAYLOAD).hexdigest())


def reply(payload, status=200, headers=None):
    stream = io.BytesIO(payload)
    stream.status = status
    stream.headers = headers or {}
    return stream


class ModelDownloads(unittest.TestCase):
    def test_version_accepts_lora_and_skips_unverified_weights(self):
        model = {
            "modelId": 3, "model": {"name": "Fixture", "type": "LORA"},
            "files": [
                {"id": 1, "name": "../bad.safetensors", "hashes": {"SHA256": WEIGHT.sha256}},
                {"id": 2, "name": "legacy.pt", "hashes": {"SHA256": WEIGHT.sha256}},
                {"id": 3, "name": "unsigned.safetensors"},
                {"id": 4, "name": "fixture.safetensors", "sizeKB": len(PAYLOAD) / 1024,
                 "hashes": {"SHA256": WEIGHT.sha256}},
            ],
        }
        with patch.dict(namespace, request=lambda *_: reply(json.dumps(model).encode())):
            weights = module["civitai_weights"](ORIGIN + "/models/3/fixture?modelVersionId=26", None)
        self.assertEqual(len(weights), 1)
        self.assertEqual(weights[0].folder, "loras")
        self.assertEqual(weights[0].download_url, ORIGIN + "/api/download/models/26?fileId=4")

    def test_red_model_page_uses_red_for_metadata_and_pony_download(self):
        metadata = {
            "modelId": 257749, "model": {"name": PONY.title, "type": "Checkpoint"},
            "files": [{
                "id": 228616, "name": "pony.safetensors", "sizeKB": PONY.size / 1024,
                "hashes": {"SHA256": PONY.sha256},
            }],
        }
        request = Mock(side_effect=[
            reply(b'{"modelVersions":[{"id":290640}]}'),
            reply(json.dumps(metadata).encode()),
        ])
        with patch.dict(namespace, request=request):
            weight, = module["civitai_weights"]("https://www.civitai.red/models/257749/pony", None)
        self.assertEqual([call.args[0] for call in request.call_args_list],
                         [RED + "/api/v1/models/257749", RED + "/api/v1/model-versions/290640"])
        self.assertEqual(weight, replace(PONY, download_url=RED + "/api/download/models/290640?fileId=228616"))

    def test_resumes_partial_and_publishes_once(self):
        with TemporaryDirectory() as home, patch.dict(os.environ, XDG_DATA_HOME=home):
            destination = Path(home) / "atlas-comfyui/models/checkpoints" / WEIGHT.basename
            destination.parent.mkdir(parents=True)
            partial = destination.with_name(f".{destination.name}.{WEIGHT.sha256[:12]}.part")
            partial.write_bytes(PAYLOAD[:5])

            def resumed(url, token, offset):
                self.assertEqual(offset, 5)
                return reply(PAYLOAD[offset:], 206, {
                    "Content-Range": f"bytes 5-{len(PAYLOAD) - 1}/{len(PAYLOAD)}"
                })

            with patch.dict(namespace, request=resumed):
                module["install"](WEIGHT, False)
            self.assertFalse(partial.exists())
            self.assertEqual(destination.read_bytes(), PAYLOAD)
            self.assertIn("already installed", module["install"](WEIGHT, False))

    def test_supplementary_vae_preserves_published_file_selector(self):
        model = {
            "modelId": 3, "model": {"name": "Fixture", "type": "Checkpoint"},
            "files": [{
                "id": 4, "name": "fixture.safetensors", "type": "VAE",
                "metadata": {"format": "SafeTensor"}, "sizeKB": len(PAYLOAD) / 1024,
                "hashes": {"SHA256": WEIGHT.sha256},
                "downloadUrl": ORIGIN + "/api/download/models/26?type=VAE&format=SafeTensor",
            }],
        }
        with patch.dict(namespace, request=lambda *_: reply(json.dumps(model).encode())):
            weight, = module["civitai_weights"](RED + "/api/download/models/26?type=VAE", None)
        self.assertEqual(weight.folder, "vae")
        self.assertEqual(weight.download_url, RED + "/api/download/models/26?type=VAE&format=SafeTensor")

    def test_red_auth_prompt_retries_the_same_action(self):
        def fetch(token):
            if token is None:
                raise HTTPError(RED + "/api/v1/model-versions/26", 401, "Unauthorized", {}, reply(b""))
            return token

        with patch.dict(os.environ), patch.dict(namespace, get_input=lambda *_: "example-key"):
            os.environ.pop("CIVITAI_API_TOKEN", None)
            self.assertEqual(module["with_token"](fetch), "example-key")

    def test_wrong_hash_discards_staging(self):
        with TemporaryDirectory() as home, patch.dict(os.environ, XDG_DATA_HOME=home):
            with patch.dict(namespace, request=lambda *_: reply(b"X" * len(PAYLOAD))):
                with self.assertRaisesRegex(ValueError, "did not match"):
                    module["install"](WEIGHT, False)
            self.assertFalse(list(Path(home).rglob("*.safetensors")))
            self.assertFalse(list(Path(home).rglob("*.part")))

    def test_token_stops_at_civitai_redirect(self):
        actual_opener = namespace["opener"]

        class Capture:
            def open(self, req, timeout):
                return req

        for origin in (ORIGIN, RED):
            with self.subTest(origin=origin):
                with patch.dict(namespace, opener=Capture()):
                    request = module["request"](origin + "/api/download/models/26", "example-key", 5)
                self.assertIs(namespace["opener"], actual_opener)
                redirected = module["HttpsRedirect"]().redirect_request(
                    request, None, 307, "", {}, "https://cdn.example/model"
                )
                self.assertEqual(request.get_header("Authorization"), "Bearer example-key")
                self.assertIsNone(redirected.get_header("Authorization"))
                self.assertEqual(redirected.get_header("Range"), "bytes=5-")

    def test_rejects_domains_that_only_look_like_civitai(self):
        for origin in ("https://civitai.red.example", "https://civitai.red@example.net", "http://civitai.red"):
            with self.subTest(origin=origin), self.assertRaises(ValueError):
                module["request"](origin + "/api/download/models/26", "example-key")


if __name__ == "__main__":
    unittest.main()
