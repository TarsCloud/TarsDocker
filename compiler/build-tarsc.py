"""Build an offline Linux compiler image from a trusted release lock."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import subprocess
import tempfile
import zipfile


def verify(data, expected):
    if hashlib.sha256(data).hexdigest() != expected:
        raise SystemExit("tarsc SHA-256 mismatch")
    return data


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lock", required=True, type=Path)
    parser.add_argument("--assets", required=True, type=Path)
    parser.add_argument("--arch", required=True, choices=["amd64", "arm64", "armv7"])
    args = parser.parse_args()
    lock = json.loads(args.lock.read_text(encoding="utf-8"))
    asset = lock["platforms"]["linux-" + args.arch]
    name = asset["file"]
    if Path(name).name != name:
        raise SystemExit("Expected an archive filename")
    archive = verify((args.assets / name).read_bytes(), asset["sha256"])
    with zipfile.ZipFile(io.BytesIO(archive)) as z:
        binary = verify(z.read("tarsc"), asset["binary_sha256"])
    with tempfile.TemporaryDirectory() as tmp:
        target = Path(tmp) / "tarsc"
        target.write_bytes(binary)
        target.chmod(0o755)
        recipe = Path(__file__).with_name("tarsc.Dockerfile")
        subprocess.run(["docker", "build", "--network=none", "--platform=linux/" + ("arm/v7" if args.arch == "armv7" else args.arch),
                        "--quiet", "--label", "org.opencontainers.image.version=" + lock["version"],
                        "--label", "org.opencontainers.image.revision=" + lock["commit"],
                        "-f", str(recipe), tmp], check=True)


if __name__ == "__main__":
    main()
