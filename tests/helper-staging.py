#!/usr/bin/env python3
import hashlib
import io
import json
import os
from pathlib import Path
import subprocess
import tarfile
import tempfile
from zipfile import ZipFile


tool = Path(__file__).resolve().parents[1] / "stashd-stage-helpers"
with tempfile.TemporaryDirectory() as temporary:
    work = Path(temporary)
    root = work / "root"
    package = root / "stashd-plugin"
    package.mkdir(parents=True)
    cache = work / "cache"
    cache.mkdir()
    platform = "linux-arm64"

    def add_asset(path, **archive):
        data = path.read_bytes()
        sha = hashlib.sha256(data).hexdigest()
        (cache / sha).write_bytes(data)
        return {"url": "https://example.invalid/asset", "sha256": sha, **archive}

    (work / "raw").write_bytes(b"raw executable")
    with tarfile.open(work / "archive.tar.xz", "w:xz") as archive:
        path = tarfile.TarInfo("distribution/bin/ffmpeg")
        content = b"tar executable"
        path.size = len(content)
        archive.addfile(path, io.BytesIO(content))
    with ZipFile(work / "archive.zip", "w") as archive:
        archive.writestr("deno", b"zip executable")
    assets = {
        "raw": add_asset(work / "raw"),
        "tar": add_asset(work / "archive.tar.xz", archive_binary="distribution/bin/ffmpeg"),
        "zip": add_asset(work / "archive.zip", archive_binary="deno", archive_format="zip"),
    }
    manifest = {"helpers": {name: {"executable": f"bin/{name}"} for name in assets}}
    (package / "plugin.json").write_text(json.dumps(manifest))
    lock = package / "helpers.lock.json"
    lock.write_text(json.dumps({"helpers": {name: {"platforms": {platform: asset}} for name, asset in assets.items()}}))
    command = [tool, root, platform]
    env = {**os.environ, "STASHD_HELPER_CACHE": str(cache)}

    subprocess.run(command, env=env, check=True)
    for name in assets:
        assert (root / "bin" / name).read_bytes() == f"{name} executable".encode()
        assert (root / "bin" / name).stat().st_mode & 0o777 == 0o555

    (cache / assets["zip"]["sha256"]).write_bytes(b"wrong bytes")
    (root / "bin" / "raw").unlink()
    result = subprocess.run(command, env=env, capture_output=True)
    assert result.returncode == 1 and b"SHA-256 mismatch for zip" in result.stderr
    assert not (root / "bin" / "raw").exists(), "published a helper before all assets verified"

    (root / "bin" / "raw").symlink_to(work / "raw")
    result = subprocess.run(command, env=env, capture_output=True)
    assert result.returncode == 1 and b"symlink in package path" in result.stderr
