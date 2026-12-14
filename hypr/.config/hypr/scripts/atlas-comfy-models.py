#!/usr/bin/env python3
"""Fetch verified Civitai weights into Atlas's ComfyUI model directory."""

import argparse
from dataclasses import dataclass, replace
import fcntl
import hashlib
from html import escape
from http.client import HTTPException
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from urllib.error import HTTPError
from urllib.parse import parse_qs, urlencode, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener


ORIGIN = "https://civitai.com"
CIVITAI_HOSTS = {"civitai.com", "civitai.red"}
TITLE = "ComfyUI models"
DESTINATIONS = {
    "Checkpoint": "checkpoints",
    "LORA": "loras",
    "LoCon": "loras",
    "DoRA": "loras",
    "TextualInversion": "embeddings",
    "VAE": "vae",
    "Controlnet": "controlnet",
    "Upscaler": "upscale_models",
}


@dataclass(frozen=True)
class Weight:
    title: str
    folder: str
    basename: str
    download_url: str
    size: int
    sha256: str

    @property
    def size_text(self):
        return (f"{self.size / 2**30:.2f} GiB" if self.size >= 2**30
                else f"{self.size / 2**20:.1f} MiB")


PONY = Weight(
    "Pony Diffusion V6 XL", "checkpoints", "ponyDiffusionV6XL_v6StartWithThisOne.safetensors",
    ORIGIN + "/api/download/models/290640?fileId=228616", 6_938_041_050,
    "67ab2fd8ec439a89b3fedb15cc65f54336af163c7eb5e4f2acc98f090a29b0b3",
)


class Cancelled(Exception):
    pass


class HttpsRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        destination = urlsplit(newurl)
        if destination.scheme != "https" or destination.username or destination.password:
            raise ValueError("Civitai redirected to an invalid download address.")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


opener = build_opener(HttpsRedirect())


def civitai_origin(url):
    host = url.netloc.lower().removeprefix("www.")
    if url.scheme == "https" and host in CIVITAI_HOSTS:
        return f"https://{host}"
    return None


def request(url, token, offset=0):
    if not civitai_origin(urlsplit(url)):
        raise ValueError("Civitai requests require an HTTPS civitai.com or civitai.red address.")
    req = Request(url, headers={"User-Agent": "Atlas-ComfyUI"})
    if token:
        if not re.fullmatch(r"[!-~]+", token):
            raise ValueError("Enter a valid Civitai API key.")
        # urllib drops unredirected headers before following Civitai's CDN URL.
        req.add_unredirected_header("Authorization", "Bearer " + token)
    if offset:
        req.add_header("Range", f"bytes={offset}-")
    return opener.open(req, timeout=30)


def civitai_weights(link, token):
    url = urlsplit(link.strip())
    origin = civitai_origin(url)
    page = re.fullmatch(r"/models/([1-9]\d*)(?:/[^/]*)?/?", url.path)
    direct = re.fullmatch(r"/api/download/models/([1-9]\d*)/?", url.path)
    if not origin or not (page or direct):
        raise ValueError("Paste an HTTPS model page or download link from civitai.com or civitai.red.")
    query = parse_qs(url.query)
    model_id = int(page[1]) if page else None
    version = direct[1] if direct else query.get("modelVersionId", [""])[0]
    file_id = query.get("fileId", [""])[0]
    filters = {key: query[key][0] for key in ("type", "format", "size", "fp") if direct and key in query}
    if not version:
        with request(f"{origin}/api/v1/models/{model_id}", token) as response:
            versions = json.load(response).get("modelVersions", [])
        if not versions:
            raise ValueError("Civitai has no published versions for this model.")
        version = str(versions[0]["id"])
    if not re.fullmatch(r"[1-9]\d*", version) or (file_id and not re.fullmatch(r"[1-9]\d*", file_id)):
        raise ValueError("This link has an invalid model version or file ID.")

    with request(f"{origin}/api/v1/model-versions/{version}", token) as response:
        details = json.load(response)
    if model_id and details.get("modelId") != model_id:
        raise ValueError("This version belongs to a different Civitai model.")
    model = details["model"]
    choices = []
    for file in sorted(details.get("files", []), key=lambda entry: not entry.get("primary")):
        metadata = file.get("metadata", {}) | {"type": file.get("type")}
        if any(str(metadata.get(key)).lower() != value.lower() for key, value in filters.items()):
            continue
        sha = file.get("hashes", {}).get("SHA256", "").lower()
        name = file["name"]
        category = "VAE" if file.get("type") == "VAE" else model["type"]
        folder = DESTINATIONS.get(category)
        if (not folder or Path(name).name != name or not name.lower().endswith(".safetensors")
                or not re.fullmatch(r"[a-f0-9]{64}", sha)
                or (file_id and str(file["id"]) != file_id)):
            continue
        size = round(file["sizeKB"] * 1024)
        if sha == PONY.sha256 and category == "Checkpoint":
            choices.append(replace(PONY, download_url=origin + PONY.download_url.removeprefix(ORIGIN)))
        elif size > 0:
            path = f"/api/download/models/{version}"
            published = urlsplit(file.get("downloadUrl") or "")
            params = parse_qs(published.query)
            if civitai_origin(published) and published.path == path:
                # Supplementary files can use a type selector in place of fileId.
                params = {key: value for key, value in params.items()
                          if key in ("fileId", "type", "format", "size", "fp")}
            else:
                params = {}
            download_url = origin + path + "?" + urlencode(params or {"fileId": file["id"]}, doseq=True)
            choices.append(Weight(model["name"], folder, f"civitai-{version}-{file['id']}/{name}",
                                  download_url, size, sha))
    if not choices:
        raise ValueError("Civitai has no supported SafeTensors files with a published SHA-256 for this version.")
    return choices


def dialog(*args, capture=False):
    return subprocess.run(["zenity", "--title", TITLE, *args], text=True, capture_output=capture)


def get_input(*args):
    result = dialog(*args, capture=True)
    if result.returncode:
        raise Cancelled
    return result.stdout.strip()


def with_token(action):
    token = os.environ.get("CIVITAI_API_TOKEN")
    try:
        return action(token)
    except HTTPError as error:
        if error.code not in (401, 403) or not civitai_origin(urlsplit(error.url)) or token:
            raise
        error.close()
    token = get_input("--entry", "--hide-text",
                      "--text=Enter a Civitai API key to access this file. The key is used for this request only.")
    if not token:
        raise Cancelled
    return action(token)


class Progress:
    def __init__(self, weight, gui):
        self.weight = weight
        self.process = subprocess.Popen(
            ["zenity", "--progress", "--title", TITLE,
             "--text", escape(weight.title), "--auto-close"], stdin=subprocess.PIPE, text=True
        ) if gui else None
        self.percent = -1

    def update(self, count, verify=False):
        percent = min(99, count * 100 // self.weight.size)
        if self.process and self.process.poll() is not None:
            raise Cancelled
        if percent != self.percent or verify:
            self.percent = percent
            status = "Checking SHA-256…" if verify else f"{count / 2**20:,.0f} MiB of {self.weight.size_text}"
            if self.process:
                try:
                    self.process.stdin.write(f"# {status}\n{percent}\n")
                    self.process.stdin.flush()
                except BrokenPipeError as error:
                    raise Cancelled from error
            else:
                print(f"\r{status}", end="", file=sys.stderr, flush=True)

    def close(self, finished):
        if not self.process:
            print(file=sys.stderr)
            return
        if self.process.poll() is None:
            if finished:
                try:
                    self.process.stdin.write("100\n")
                    self.process.stdin.flush()
                except BrokenPipeError:
                    pass
            else:
                self.process.terminate()
        try:
            self.process.stdin.close()
        except BrokenPipeError:
            pass
        self.process.wait()


def download(weight, destination, partial, progress, token):
    offset = partial.stat().st_size if partial.exists() else 0
    if offset > weight.size:
        partial.unlink()
        offset = 0
    if shutil.disk_usage(destination.parent).free < weight.size - offset:
        raise ValueError(f"Free disk space for {weight.size_text} in {destination.parent}.")
    if offset < weight.size:
        with request(weight.download_url, token, offset) as response:
            if response.status == 206:
                span = response.headers.get("Content-Range")
                if span != f"bytes {offset}-{weight.size - 1}/{weight.size}":
                    raise ValueError("Civitai returned an unexpected byte range. Retry the download.")
            elif response.status == 200:
                offset = 0
            else:
                raise ValueError(f"Unexpected Civitai download status {response.status}.")
            with partial.open("ab" if offset else "wb") as output:
                progress.update(offset)
                while chunk := response.read(2**20):
                    offset += len(chunk)
                    if offset > weight.size:
                        raise ValueError("Civitai returned more data than the published size.")
                    output.write(chunk)
                    progress.update(offset)
        if offset != weight.size:
            raise ValueError("The download was interrupted. Select it again to resume.")

    progress.update(weight.size, verify=True)
    with partial.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != weight.sha256:
            partial.unlink()
            raise ValueError("The file did not match Civitai’s SHA-256. Select it again to retry.")
    progress.update(weight.size)
    partial.replace(destination)


def install(weight, gui):
    data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
    destination = data / "atlas-comfyui/models" / weight.folder / weight.basename
    destination.parent.mkdir(parents=True, exist_ok=True)
    partial = destination.with_name(f".{destination.name}.{weight.sha256[:12]}.part")
    with destination.with_name(f".{destination.name}.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError as error:
            raise ValueError("This file is already being downloaded.") from error
        if destination.exists():
            with destination.open("rb") as stream:
                if hashlib.file_digest(stream, "sha256").hexdigest() != weight.sha256:
                    raise ValueError(f"A different file already exists at {destination}. Move it before retrying.")
            return f"{weight.title} is already installed."
        if gui and dialog("--question", "--no-markup", "--ok-label=Download", "--cancel-label=Cancel",
                          "--text", f"Download {weight.title} ({weight.size_text}) to {weight.folder}?").returncode:
            raise Cancelled
        progress = Progress(weight, gui)
        finished = False
        try:
            if gui:
                with_token(lambda token: download(weight, destination, partial, progress, token))
            else:
                download(weight, destination, partial, progress, os.environ.get("CIVITAI_API_TOKEN"))
            finished = True
        finally:
            progress.close(finished)
    return f"{weight.title} is ready in {weight.folder}/{weight.basename}."


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("pony", "models"))
    parser.add_argument("url", nargs="?")
    parser.add_argument("--yes", action="store_true", help="Download from the terminal without dialogs")
    args = parser.parse_args()
    if args.action == "models" and args.yes and not args.url:
        parser.error("supply a Civitai URL with --yes")
    try:
        weight = PONY
        if args.action == "models":
            link = args.url or get_input("--entry", "--text=Paste a Civitai model page or download link.")
            if not link:
                raise Cancelled
            choices = (civitai_weights(link, os.environ.get("CIVITAI_API_TOKEN")) if args.yes
                       else with_token(lambda token: civitai_weights(link, token)))
            weight = choices[0]
            if len(choices) > 1 and not args.yes:
                rows = [cell for index, item in enumerate(choices)
                        for cell in (str(index), Path(item.basename).name, item.folder, item.size_text)]
                index = get_input("--list", "--text=Choose a file to install.", "--hide-column=1", "--ok-label=Select",
                                  "--column=Index", "--column=File", "--column=Folder", "--column=Size",
                                  "--width=560", "--height=300", "--", *rows)
                if not index:
                    raise Cancelled
                weight = choices[int(index)]
        message = install(weight, not args.yes)
        if args.yes:
            print(message)
        else:
            dialog("--info", "--no-markup", "--text", message)
    except Cancelled:
        return 0
    except (ValueError, OSError, KeyError, TypeError, HTTPException) as error:
        if isinstance(error, HTTPError):
            message = f"Civitai returned HTTP {error.code}. Check access to the model on Civitai and retry."
        else:
            message = str(error)
        if args.yes:
            print(message, file=sys.stderr)
        else:
            dialog("--error", "--no-markup", "--text", message)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
