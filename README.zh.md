[View English](README.md)

Tars整体介绍文档请阅读: https://tarscloud.gitbook.io/

docker部署请参考[docker](https://tarscloud.github.io/TarsDocs/installation/docker.html)

# 使用 buildx 编译多平台docker

linxu内核请升级到4.0以上

```
export DOCKER_CLI_EXPERIMENTAL=enabled

docker buildx create --use --name tars-builder 

docker buildx inspect tars-builder --bootstrap 

docker buildx ls

# linux需要这步, mac不需要
docker run --rm --privileged docker/binfmt:a7996909642ee92942dcd6cff44b9b95f08dad64 && cat /proc/sys/fs/binfmt_misc/qemu-aarch64  

# 编译多平台镜像
docker buildx build -t tarscloud/tars-env-full:latest --platform=linux/amd64,linux/arm64 -f basedocker/full/Dockerfile basedocker/full 

docker buildx imagetools inspect tarscloud/tars-env-full:latest

```

## tarsnode

各个tarsnode版本的镜像实在dock hub上自动编译的.

## 离线编译器镜像（预览）

从 docker 仓库根目录运行。先通过可信渠道获取锁文件和匹配的 Linux 候选包。脚本分别验证 ZIP 和程序摘要，仅将校验过的程序复制进独立镜像，返回本地镜像 ID。示例使用 arm64，x86 主机改用 amd64。生成结果位于当前目录的 gen 子目录。
```bash
set -e
dist=../protoc/dist
image=$(python3 compiler/build-tarsc.py --lock "$dist/tarsc.lock" --assets "$dist" --arch arm64)
docker run --rm --network none -v "$PWD:/work" "$image" --compat=tars2cpp --dir=gen hello.tars
```

将 hello.tars 替换为当前目录中的 IDL。原 compiler 镜像继续提供传统工具，包括 TarsWeb 依赖的 `/usr/local/tars/cpp/tools/tars2node`。回退时恢复原镜像和调用命令。


离线编译器镜像构建脚本新增 `--arch armv7`，对应 linux/arm/v7。Windows ARM64 宿主机使用单独的 Windows ZIP。
