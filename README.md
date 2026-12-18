# OxiDNS Docker

镜像：`xlousp/oxidns`

## 拉取镜像

```bash
docker pull xlousp/oxidns:1.7.1
```

如需跟随最新正式版本，可以使用：

```bash
docker pull xlousp/oxidns:latest
```

## 快速启动

```bash
docker run -d \
  --name oxidns \
  --restart unless-stopped \
  -p 53:53/udp \
  -p 53:53/tcp \
  -p 9199:9199/tcp \
  xlousp/oxidns:1.7.1
```

启动后：

- DNS 服务：`53/udp`、`53/tcp`
- WebUI/API：`9199/tcp`，访问 `http://<服务器IP>:9199`
- 就绪检查：`curl http://127.0.0.1:9199/api/readyz`，正常返回 `ready`

容器默认使用 UTC，可通过 `-e TZ=Asia/Shanghai` 修改时区。

## 使用 Docker Compose

将以下内容保存为 `compose.yaml`：

```yaml
services:
  oxidns:
    image: xlousp/oxidns:${OXIDNS_VERSION:-1.7.1}
    restart: unless-stopped
    ports:
      - "53:53/udp"
      - "53:53/tcp"
      - "9199:9199/tcp"
```

启动服务：

```bash
docker compose up -d
```

通过 `.env` 指定其他版本：

```dotenv
OXIDNS_VERSION=1.7.1
```

然后重新拉取并启动：

```bash
docker compose pull
docker compose up -d
```

## 自定义配置

先导出当前版本的默认配置：

```bash
mkdir -p config
docker run --rm --entrypoint /bin/cat \
  xlousp/oxidns:1.7.1 \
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
  xlousp/oxidns:1.7.1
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

修改 `compose.yaml` 或 `.env` 中的 `OXIDNS_VERSION` 为目标版本（例如 `1.7.1` 或 `latest`），然后执行：

```bash
docker compose pull
docker compose up -d
```

## 配置参考

更多配置项、WebUI 和故障排查请参考 [OxiDNS 官方 Docker 文档](https://oxidns.org/installation/docker)。
