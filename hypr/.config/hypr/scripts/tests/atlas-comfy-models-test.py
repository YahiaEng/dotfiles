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
from unittest.mock import patch

module = runpy.run_path(str(Path(__file__).resolve().parents[1] / "atlas-comfy-models.py"))
namespace = module["install"].__globals__
PONY = module["PONY"]
ORIGIN = module["ORIGIN"]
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
        self.assertEqual(weights[0].endpoint, "/api/download/models/26?fileId=4")

    def test_resumes_partial_and_publishes_once(self):
        with TemporaryDirectory() as home, patch.dict(os.environ, XDG_DATA_HOME=home):
            destination = Path(home) / "atlas-comfyui/models/checkpoints" / WEIGHT.basename
            destination.parent.mkdir(parents=True)
            partial = destination.with_name(f".{destination.name}.{WEIGHT.sha256[:12]}.part")
            partial.write_bytes(PAYLOAD[:5])

            def resumed(endpoint, token, offset):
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
            weight, = module["civitai_weights"](ORIGIN + "/api/download/models/26?type=VAE", None)
        self.assertEqual(weight.folder, "vae")
        self.assertEqual(weight.endpoint, "/api/download/models/26?type=VAE&format=SafeTensor")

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

        with patch.dict(namespace, opener=Capture()):
            request = module["request"](WEIGHT.endpoint, "example-key", 5)
        self.assertIs(namespace["opener"], actual_opener)
        redirected = module["HttpsRedirect"]().redirect_request(
            request, None, 307, "", {}, "https://cdn.example/model"
        )
        self.assertEqual(request.get_header("Authorization"), "Bearer example-key")
        self.assertIsNone(redirected.get_header("Authorization"))
        self.assertEqual(redirected.get_header("Range"), "bytes=5-")


if __name__ == "__main__":
    unittest.main()
