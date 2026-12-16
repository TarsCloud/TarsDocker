[查看中文版本](README.zh.md)

[TARS documentations](https://github.com/TarsCloud/TarsDocs_en/blob/master/SUMMARY.md)

Please click [here](https://github.com/TarsCloud/TarsDocs_en/blob/master/installation/docker.md) to install TARS via docker.

## Offline compiler image (preview)

Run from the docker checkout with a trusted lock and matching Linux archive. The script verifies both SHA-256 digests, copies only the executable into a standalone image and prints the local image ID. Use amd64 instead of arm64 on x86 hosts. Output goes to the local gen directory.
```bash
set -e
dist=../protoc/dist
image=$(python3 compiler/build-tarsc.py --lock "$dist/tarsc.lock" --assets "$dist" --arch arm64)
docker run --rm --network none -v "$PWD:/work" "$image" --compat=tars2cpp --dir=gen hello.tars
```

Replace hello.tars with a local IDL. The existing compiler image retains the legacy tools including `/usr/local/tars/cpp/tools/tars2node` for TarsWeb. To roll back, use the previous image and command.


The offline compiler image builder also accepts `--arch armv7` (linux/arm/v7). The Windows ARM64 compiler ships as a separate ZIP for Windows hosts.
