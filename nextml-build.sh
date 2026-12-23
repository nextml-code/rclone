#!/bin/bash
# Build rclone v1.76.1 with golang.org/x/net v0.64.0 (linux/amd64) and the
# rclone-bin wheel that carries it, exactly as published on nextml's index.
# Needs Docker and Python 3; a few minutes. Output: nextml-dist/
#
# The binary is built the way rclone builds its releases (bin/cross-compile.go:
# go build -trimpath -tags cmount, CGO_ENABLED=0, ldflags -s -X fs.Version),
# with the Go of v1.76.1's release, 1.27.5. With this branch reset to the tag
# v1.76.1, it gives rclone's own release binary, apart from the Go build ID.
set -e
cd "$(dirname "$0")"

VERSION=1.76.1+xnet0.64
GO_IMAGE=golang:1.27.5@sha256:3e9fdd830830e9c6005d172aefd8a14aa1fd193c9975c6cb244b7810173f6d1a

rm -rf nextml-dist && mkdir nextml-dist
docker run --rm -v "$PWD":/src -w /src \
    -e CGO_ENABLED=0 -e GOOS=linux -e GOARCH=amd64 -e GOAMD64=v1 \
    "$GO_IMAGE" sh -c "git config --global --add safe.directory /src && go build \
        --ldflags '-s -X github.com/rclone/rclone/fs.Version=v$VERSION' \
        -trimpath -tags cmount -o nextml-dist/rclone . && chown $(id -u):$(id -g) nextml-dist/rclone"

# The wheel: the layout of the PyPI rclone-bin wheels (pybin), with fixed
# timestamps, so the same binary gives the same wheel.
python3 - "$VERSION" <<'EOF'
import base64, hashlib, sys, zipfile
from pathlib import Path

version = sys.argv[1]
binary = Path("nextml-dist/rclone").read_bytes()
tag = "py3-none-manylinux2014_x86_64.musllinux_1_1_x86_64"
data, info = f"rclone_bin-{version}.data", f"rclone_bin-{version}.dist-info"
files = {
    f"{data}/scripts/rclone": binary,
    f"{info}/METADATA": (
        "Metadata-Version: 2.1\nName: rclone-bin\n"
        f"Version: {version}\n"
        "Summary: rclone v1.76.1 with golang.org/x/net v0.64.0, built by nextml\n"
        "License: MIT\nRequires-Python: >=3.7\n"
        "Project-URL: Repository, https://github.com/nextml-code/rclone/tree/nextml-v1.76.1-xnet0.64\n"
    ).encode(),
    f"{info}/WHEEL": (
        f"Wheel-Version: 1.0\nGenerator: nextml-build.sh\nRoot-Is-Purelib: false\nTag: {tag}\n"
    ).encode(),
}

def digest(content):
    return base64.urlsafe_b64encode(hashlib.sha256(content).digest()).rstrip(b"=").decode()

record = "".join(f"{name},sha256={digest(c)},{len(c)}\n" for name, c in files.items())
files[f"{info}/RECORD"] = (record + f"{info}/RECORD,,\n").encode()

path = Path(f"nextml-dist/rclone_bin-{version}-{tag}.whl")
with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as wheel:
    for name, content in files.items():
        entry = zipfile.ZipInfo(name, date_time=(2026, 12, 23, 0, 0, 0))
        entry.external_attr = (0o755 if name.endswith("/rclone") else 0o644) << 16
        entry.compress_type = zipfile.ZIP_DEFLATED
        wheel.writestr(entry, content)
print(path)
EOF
sha256sum nextml-dist/*
