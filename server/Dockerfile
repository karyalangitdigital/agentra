# ==========================================
# Step 1: Build binary using official Go
# ==========================================
FROM golang:1.22-alpine AS builder

WORKDIR /app

# Dependencies first so the module layer is cached until go.mod/go.sum change.
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod \
    go mod download

# Then the source.
COPY . .

# Build minimal statically linked binary
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=linux go build -ldflags="-w -s" -o chatia-server ./cmd/api

# ==========================================
# Step 2: Minimal runtime image
# ==========================================
FROM alpine:3.19

WORKDIR /app

RUN apk add --no-cache ca-certificates tzdata \
    && addgroup -S app && adduser -S -G app app

# Copy binary from builder
COPY --from=builder /app/chatia-server .
RUN chown -R app:app /app

USER app

# Expose API port
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD wget -q -O /dev/null "http://127.0.0.1:${PORT:-8080}/health" || exit 1

# Exec form keeps PID 1 on the server so it receives SIGTERM directly.
CMD ["./chatia-server"]