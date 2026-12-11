# syntax=docker/dockerfile:1
# The default image remains the full generator image below.
# --target tools exports only the pinned fork executable for dev-container reuse.
ARG GO_VERSION=1.27.0
ARG BASE_IMAGE=gcr.io/distroless/base-debian12
ARG TOOL_GO_VERSION=1.27.0

FROM golang:${GO_VERSION} AS builder
WORKDIR /go/src/app
COPY . .
RUN go mod download
RUN CGO_ENABLED=0 go build -o /go/bin/ogen ./cmd/ogen/main.go
RUN CGO_ENABLED=0 go build -o /go/bin/jschemagen ./cmd/jschemagen/main.go

FROM golang:${TOOL_GO_VERSION}-bookworm AS tool-builder
ARG OGEN_VERSION=v1.14.0-istforks.1
ENV GOBIN=/out
# Install the tagged module, not the current checkout: this also embeds its fork
# version in Go build information. Build on the target architecture in CI.
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 go install -trimpath github.com/istforks/ogen/cmd/ogen@${OGEN_VERSION} \
    && go version -m /out/ogen > /out/build-info.txt

FROM scratch AS tools
COPY --from=tool-builder /out/ogen /ogen
COPY --from=tool-builder /out/build-info.txt /build-info.txt
ENTRYPOINT ["/ogen"]

FROM ${BASE_IMAGE}
# We need go in resulting image to run goimports.
COPY --from=builder /usr/local/go/ /usr/local/go/
ENV PATH="/usr/local/go/bin:${PATH}"
# Copy built binary.
WORKDIR /
COPY --from=builder /go/bin/ogen /ogen
COPY --from=builder /go/bin/jschemagen /jschemagen
ENTRYPOINT ["/ogen"]
