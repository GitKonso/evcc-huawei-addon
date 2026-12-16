# syntax=docker/dockerfile:1
#
# evcc (master) + Huawei OCPP RemoteStart-Retry-Patch als Home Assistant Add-on.
# Die Build-Stages entsprechen dem offiziellen evcc-Dockerfile.
#
# Lokaler Test (im Ordner evcc_huawei):
#   docker build -t evcc-huawei .

# Repo/Branch, die gebaut werden
ARG EVCC_REPO=https://github.com/evcc-io/evcc.git
ARG EVCC_REF=master

# Toolchain-Images. Der Workflow liest sie automatisch aus dem upstream-Dockerfile
# aus und überschreibt diese Defaults, damit sie zum aktuellen master passen.
ARG GO_IMAGE=golang:1.27-alpine
ARG UI_IMAGE=ghcr.io/voidzero-dev/vite-plus:1.8.0


# STEP 0: Quellcode klonen und Patch anwenden
FROM alpine:3.23 AS source

ARG EVCC_REPO
ARG EVCC_REF
# Commit-SHA von master; ändert sich der Wert, wird der Docker-Cache invalidiert
ARG EVCC_COMMIT=""

RUN apk add --no-cache git

WORKDIR /src
COPY huawei.patch /tmp/huawei.patch

# blobless clone: Tags/History bleiben erhalten (für die Versionsermittlung im Makefile)
RUN git clone --filter=blob:none --branch "${EVCC_REF}" "${EVCC_REPO}" . \
 && if [ -n "${EVCC_COMMIT}" ]; then git checkout --quiet "${EVCC_COMMIT}"; fi \
 && echo "Building evcc $(git describe --tags --always)" \
 && git apply --verbose /tmp/huawei.patch \
 && grep -q "restartTransaction" charger/ocpp.go


# STEP 1: UI bauen
FROM ${UI_IMAGE} AS ui

USER root
WORKDIR /build

COPY --from=source /src/ ./
RUN npm ci && make ui


# STEP 2: Go-Binary bauen
FROM ${GO_IMAGE} AS builder

RUN apk update && apk add --no-cache git make patch tzdata ca-certificates && update-ca-certificates

# RELEASE=1 blendet den Commit-Hash aus
ARG RELEASE=0

WORKDIR /build
ENV GOCACHE=/root/.cache/go-build
ENV GOMODCACHE=/root/.cache/go-mod

COPY --from=source /src/ ./

RUN go mod download \
 && make install \
 && make patch-asn1 \
 && make assets

COPY --from=ui /build/dist ./dist

RUN RELEASE=${RELEASE} make build


# STEP 3: Laufzeit-Image
FROM alpine:3.23

ARG BUILD_ARCH
ARG BUILD_VERSION

LABEL \
  io.hass.type="addon" \
  io.hass.name="evcc (Huawei OCPP Patch)" \
  io.hass.description="evcc master mit Huawei OCPP RemoteStart-Retry-Patch" \
  org.opencontainers.image.title="evcc (Huawei OCPP Patch)" \
  org.opencontainers.image.licenses="MIT"

ENV TZ=Europe/Berlin

COPY --from=builder /usr/share/zoneinfo /usr/share/zoneinfo
COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /build/evcc /usr/local/bin/evcc

# offizielles Entrypoint-Skript: liest /data/options.json (config_file, sqlite_file)
COPY --from=source /src/packaging/docker/bin/ /app/
RUN chmod +x /app/*

WORKDIR /app

EXPOSE 4712/tcp 5353/udp 7070/tcp 7090/udp 8887/tcp 8899/udp 9522/udp

COPY --chmod=755 run.sh /app/run.sh
ENTRYPOINT [ "/app/run.sh" ]
CMD [ "evcc" ]
