# syntax=docker/dockerfile:1

# Build from the official OxiDNS release archives. The resulting image keeps
# the same runtime layout, default configuration, WebUI files, and entrypoint
# documented at https://oxidns.org.
ARG OXIDNS_VERSION
ARG OXIDNS_REPOSITORY=svenshi/oxidns

FROM alpine:3.22.8 AS release

ARG OXIDNS_VERSION
ARG OXIDNS_REPOSITORY
ARG TARGETARCH
ARG TARGETVARIANT

RUN apk add --no-cache ca-certificates curl

WORKDIR /tmp/oxidns-release

RUN set -eux; \
    test -n "${OXIDNS_VERSION}" || { \
      echo "OXIDNS_VERSION build arg is required; the publish workflow resolves it from the latest official OxiDNS release." >&2; \
      exit 1; \
    }; \
    version="${OXIDNS_VERSION#v}"; \
    printf '%s' "${version}" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$' || { \
      echo "Invalid OXIDNS_VERSION: ${OXIDNS_VERSION}" >&2; \
      exit 1; \
    }; \
    printf '%s' "${OXIDNS_REPOSITORY}" | grep -Eq '^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$' || { \
      echo "Invalid OXIDNS_REPOSITORY: ${OXIDNS_REPOSITORY}" >&2; \
      exit 1; \
    }; \
    case "${TARGETARCH}${TARGETVARIANT:+_${TARGETVARIANT}}" in \
      amd64|amd64_v1) asset="oxidns-x86_64-unknown-linux-musl.tar.gz" ;; \
      arm64|arm64_v8) asset="oxidns-aarch64-unknown-linux-musl.tar.gz" ;; \
      arm_v7) asset="oxidns-armv7-unknown-linux-musleabihf.tar.gz" ;; \
      *) echo "Unsupported platform: ${TARGETARCH}${TARGETVARIANT:+/${TARGETVARIANT}}" >&2; exit 1 ;; \
    esac; \
    curl -fsSL --proto '=https' --retry 5 --retry-delay 2 \
      "https://github.com/${OXIDNS_REPOSITORY}/releases/download/v${version}/${asset}" \
      -o release.tar.gz; \
    tar -xzf release.tar.gz; \
    rm -f release.tar.gz; \
    test -x oxidns; \
    test -s config.yaml; \
    test -s LICENSE; \
    test -s webui/index.html; \
    actual_version="$(./oxidns --version | awk '{print $2}')"; \
    test "${actual_version}" = "${version}" || { \
      echo "Release archive version ${actual_version} does not match requested ${version}" >&2; \
      exit 1; \
    }; \
    mkdir -p /out/etc/oxidns /out/usr/local/bin /out/usr/share/licenses/oxidns; \
    cp oxidns /out/usr/local/bin/oxidns; \
    chmod 0755 /out/usr/local/bin/oxidns; \
    cp -R webui /out/etc/oxidns/webui; \
    cp LICENSE /out/usr/share/licenses/oxidns/LICENSE; \
    chmod 0644 /out/usr/share/licenses/oxidns/LICENSE; \
    sed \
      -e 's#listen:[[:space:]]*"[^"]*:5335"#listen: ":53"#g' \
      -e 's#listen:[[:space:]]*"[^"]*:9199"#listen: ":9199"#g' \
      config.yaml > /out/etc/oxidns/config.yaml; \
    test "$(grep -Ec 'listen:[[:space:]]*":53"' /out/etc/oxidns/config.yaml)" -ge 2; \
    grep -Eq 'listen:[[:space:]]*":9199"' /out/etc/oxidns/config.yaml

FROM alpine:3.22.8 AS certificates

RUN apk add --no-cache ca-certificates tzdata

FROM busybox:1.38.0-musl

ARG OXIDNS_VERSION

LABEL org.opencontainers.image.title="OxiDNS" \
      org.opencontainers.image.description="A high-performance, programmable DNS engine in Rust with flexible pipeline-based routing." \
      org.opencontainers.image.url="https://oxidns.org" \
      org.opencontainers.image.source="https://github.com/svenshi/oxidns" \
      org.opencontainers.image.documentation="https://oxidns.org" \
      org.opencontainers.image.licenses="GPL-3.0-or-later" \
      org.opencontainers.image.version="${OXIDNS_VERSION}"

WORKDIR /etc/oxidns

COPY --from=certificates /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=certificates /usr/share/zoneinfo /usr/share/zoneinfo
COPY --from=certificates /usr/share/zoneinfo/UTC /etc/localtime
COPY --from=release /out/ /

ENV OXIDNS_VERSION="${OXIDNS_VERSION}" \
    SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    TZ=UTC

EXPOSE 53/udp
EXPOSE 53/tcp
EXPOSE 9199/tcp

STOPSIGNAL SIGTERM

ENTRYPOINT ["/usr/local/bin/oxidns"]
CMD ["start", "-c", "/etc/oxidns/config.yaml", "-d", "/etc/oxidns"]
