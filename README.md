# OxiDNS Docker

镜像：`xlousp/oxidns`。镜像标签只使用完整的 OxiDNS 发行版本号。

## 获取最新版本号

执行以下命令，从 OxiDNS 官方最新发行版自动获取版本号（需要 `curl` 和 `jq`）：

```bash
export OXIDNS_VERSION="$(curl -fsSL https://api.github.com/repos/svenshi/oxidns/releases/latest | jq -r '.tag_name | ltrimstr("v")')"
echo "${OXIDNS_VERSION}"
```

以下命令均在当前终端中使用这个 `${OXIDNS_VERSION}`。

## 快速启动

```bash
docker pull "xlousp/oxidns:${OXIDNS_VERSION}"

docker run -d \
  --name oxidns \
  --restart unless-stopped \
  -p 53:53/udp \
  -p 53:53/tcp \
  -p 9199:9199/tcp \
  "xlousp/oxidns:${OXIDNS_VERSION}"
```

启动后：

- DNS 服务：`53/udp`、`53/tcp`
- WebUI/API：`9199/tcp`，访问 `http://<服务器IP>:9199`
- 就绪检查：`curl http://127.0.0.1:9199/api/readyz`，正常返回 `ready`
- 容器默认使用 UTC，可通过 `-e TZ=Asia/Shanghai` 修改时区

## 使用 Docker Compose

将以下内容保存为 `compose.yaml`：

```yaml
services:
  oxidns:
    image: xlousp/oxidns:${OXIDNS_VERSION:?请先设置 OXIDNS_VERSION}
    restart: unless-stopped
    ports:
      - "53:53/udp"
      - "53:53/tcp"
      - "9199:9199/tcp"
```

启动服务：

```bash
docker compose pull
docker compose up -d
```

如果在新终端中操作，可以先保存当前版本号，再启动服务：

```bash
printf 'OXIDNS_VERSION=%s\n' "${OXIDNS_VERSION}" > .env
docker compose pull
docker compose up -d
```

## 自定义配置

先导出当前版本的默认配置：

```bash
mkdir -p config
docker run --rm --entrypoint /bin/cat \
  "xlousp/oxidns:${OXIDNS_VERSION}" \
  /etc/oxidns/config.yaml > config/config.yaml
```

编辑 `config/config.yaml` 后，使用只读挂载重新启动：

```bash
docker rm -f oxidns

docker run -d \
  --name oxidns \
  --restart unless-stopped \
  -p 53:53/udp \
  -p 53:53/tcp \
  -p 9199:9199/tcp \
  -e TZ=Asia/Shanghai \
  -v "$PWD/config/config.yaml:/etc/oxidns/config.yaml:ro" \
  "xlousp/oxidns:${OXIDNS_VERSION}"
```

使用 Compose 时，可以增加 `compose.override.yaml`：

```yaml
services:
  oxidns:
    volumes:
      - ./config/config.yaml:/etc/oxidns/config.yaml:ro
```

如果修改了配置中的监听端口，请同步调整端口映射。

## 更新版本

重新获取最新版本号，然后拉取并启动：

```bash
export OXIDNS_VERSION="$(curl -fsSL https://api.github.com/repos/svenshi/oxidns/releases/latest | jq -r '.tag_name | ltrimstr("v")')"
printf 'OXIDNS_VERSION=%s\n' "${OXIDNS_VERSION}" > .env
docker compose pull
docker compose up -d
```

## 配置参考

更多配置项、WebUI 和故障排查请参考 [OxiDNS 官方 Docker 文档](https://oxidns.org/installation/docker)。
