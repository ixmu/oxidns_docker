# OxiDNS Docker 镜像构建

本项目基于 [OxiDNS](https://github.com/svenshi/oxidns) 官方文档和 GitHub Releases 中的 Linux musl 发行二进制构建容器镜像，并通过 GitHub Actions 推送到 Docker Hub。

镜像保持 OxiDNS 官方容器的运行约定：

- 使用官方 `full` 发行包中的 `oxidns`、默认 `config.yaml`、WebUI 和 `LICENSE`
- 工作目录 `/etc/oxidns`
- 默认监听 `53/udp`、`53/tcp` 和 `9199/tcp`（WebUI 与 API）
- 默认命令：`oxidns start -c /etc/oxidns/config.yaml -d /etc/oxidns`
- 支持 `linux/amd64`、`linux/arm64`、`linux/arm/v7`
- 运行时基于 BusyBox musl，包含 CA 证书、IANA 时区数据和 UTC 时区配置

## Docker Hub 自动发布

工作流位于 [`.github/workflows/dockerhub.yml`](.github/workflows/dockerhub.yml)，触发方式：

- 每天定时检查一次 OxiDNS 最新正式版本
- 在 GitHub Actions 页面手动运行，并可选择指定版本或强制覆盖已有版本

发布前必须配置以下仓库 Secrets：

| Secret | 用途 |
| --- | --- |
| `DOCKERHUB_USERNAME` | Docker Hub 用户名 |
| `DOCKERHUB_TOKEN` | Docker Hub Access Token，需要具备读取和写入权限 |

默认镜像名为 `<DOCKERHUB_USERNAME>/oxidns`。如需推送到其他命名空间或仓库，请配置仓库 Variable：

| Variable | 示例 | 说明 |
| --- | --- | --- |
| `DOCKERHUB_REPOSITORY` | `example/oxidns` | 可选的 Docker Hub `<namespace>/<repository>` |

### 版本与标签规则

镜像版本号始终来自 OxiDNS 项目自身的版本号，例如 OxiDNS `v1.7.1` 对应镜像版本 `1.7.1`，不会使用构建日期或 Git SHA 作为版本标签。

当构建目标是最新正式版本时，会生成以下标签：

- `1.7.1`（精确版本）
- `1.7`（次版本）
- `1`（主版本）
- `latest`

手动指定旧版本或预发布版本时，只发布精确版本标签，不会移动 `latest`、主版本或次版本标签。

### 防止覆盖已有版本

工作流在构建前会通过 Docker Hub 官方 API 查询是否已存在精确版本标签，例如 `example/oxidns:1.7.1`：

- 如果版本标签已存在，且没有开启强制覆盖，则直接跳过构建和推送，不修改任何已有标签
- 如果版本标签不存在，则正常构建并推送
- 如果版本标签已存在，但手动运行工作流时勾选了 **Force overwrite existing Docker Hub tags**，则会重新构建并覆盖该版本对应的标签

手动运行步骤：

1. 打开仓库的 **Actions** → **Build and Push Docker Image**
2. 点击 **Run workflow**
3. `OxiDNS version` 留空表示最新正式版本，也可以填写 `1.7.1` 或 `v1.7.1`
4. 仅在确实需要覆盖 Docker Hub 已有版本时，勾选 **Force overwrite existing Docker Hub tags**
5. 点击 **Run workflow**

## 本地构建

要求 Docker 和 Buildx。当前 Dockerfile 的默认版本为 `1.7.1`，也可以显式传入 OxiDNS 发行版本：

```bash
docker buildx build \
  --platform linux/amd64 \
  --build-arg OXIDNS_VERSION=1.7.1 \
  -t oxidns:1.7.1 \
  --load .
```

构建多架构并推送到自己的 Docker Hub 仓库：

```bash
docker buildx build \
  --platform linux/amd64,linux/arm64,linux/arm/v7 \
  --build-arg OXIDNS_VERSION=1.7.1 \
  -t <dockerhub-user>/oxidns:1.7.1 \
  --push .
```

Dockerfile 会从 `https://github.com/svenshi/oxidns/releases/download/v<版本>/` 下载对应架构的官方 musl 发行包，并在构建阶段校验：

- 发行包中必须包含 `oxidns`、`config.yaml`、`LICENSE` 和 `webui/index.html`
- 二进制 `oxidns --version` 输出的版本必须与 `OXIDNS_VERSION` 一致
- 默认配置中的监听端口会从 `5335` 调整为容器约定端口 `53`

## 使用 Compose 运行

仓库提供 [`compose.yaml`](compose.yaml)：

```bash
OXIDNS_VERSION=1.7.1 docker compose up -d --build
```

使用已推送到 Docker Hub 的镜像时，可以指定镜像名并跳过本地构建：

```bash
OXIDNS_IMAGE=<dockerhub-user>/oxidns OXIDNS_VERSION=1.7.1 docker compose pull
OXIDNS_IMAGE=<dockerhub-user>/oxidns OXIDNS_VERSION=1.7.1 docker compose up -d
```

也可以直接按照 OxiDNS 官方文档运行：

```bash
docker run -d \
  --name oxidns \
  --restart unless-stopped \
  -p 53:53/udp \
  -p 53:53/tcp \
  -p 9199:9199/tcp \
  <dockerhub-user>/oxidns:1.7.1
```

首次自定义配置时，先从镜像导出匹配版本的默认配置，再以只读文件或目录方式挂载：

```bash
docker run --rm --entrypoint /bin/cat \
  <dockerhub-user>/oxidns:1.7.1 \
  /etc/oxidns/config.yaml > config.yaml
```

更多配置、WebUI、升级和故障排查说明请参考 [OxiDNS 官方 Docker 部署文档](https://oxidns.org/installation/docker)。

## 标准容器约定

- `.dockerignore` 用于减少构建上下文
- 多阶段构建，构建阶段与 BusyBox 运行时分离
- 使用固定版本的基础镜像标签 `alpine:3.22.8` 和 `busybox:1.38.0-musl`
- 添加 OCI 镜像 labels（标题、描述、来源、文档、许可证、版本、修订）
- 保留官方镜像的 `ENTRYPOINT`、`CMD`、端口、配置路径、WebUI 路径和证书/时区布局
- 在 GitHub Actions 中启用 Buildx 多架构构建、GHA 缓存、Provenance 和 SBOM
