# OxiDNS Docker

镜像：`xlousp/oxidns:latest`

## 快速启动

```bash
docker pull xlousp/oxidns:latest

docker run -d \
  --name oxidns \
  --restart unless-stopped \
  -p 53:53/udp \
  -p 53:53/tcp \
  -p 9199:9199/tcp \
  xlousp/oxidns:latest
```

- DNS：`53/udp`、`53/tcp`
- 网络：默认桥接网络，通过 `-p` 映射端口，不启用 host 网络
- WebUI：`http://<服务器IP>:9199`
- 就绪检查：`curl http://127.0.0.1:9199/api/readyz`
- 时区：增加 `-e TZ=Asia/Shanghai`

## Docker Compose

```yaml
services:
  oxidns:
    image: xlousp/oxidns:latest
    restart: unless-stopped
    ports:
      - "53:53/udp"
      - "53:53/tcp"
      - "9199:9199/tcp"
```

```bash
docker compose up -d
```

## 自定义配置

```bash
mkdir -p config
docker run --rm --entrypoint /bin/cat \
  xlousp/oxidns:latest \
  /etc/oxidns/config.yaml > config/config.yaml
```

编辑 `config/config.yaml` 后挂载启动。上游地址示例：
`dns.example.com:53`（域名:端口）或 `203.0.113.53:53`（IP:端口）。

```bash
docker rm -f oxidns

docker run -d \
  --name oxidns \
  --restart unless-stopped \
  -p 53:53/udp \
  -p 53:53/tcp \
  -p 9199:9199/tcp \
  -v "$PWD/config/config.yaml:/etc/oxidns/config.yaml:ro" \
  xlousp/oxidns:latest
```

## 更新

```bash
docker pull xlousp/oxidns:latest
docker compose up -d
```

更多配置参考 [OxiDNS 官方 Docker 文档](https://oxidns.org/installation/docker)。
