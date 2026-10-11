# ==========================================
# Step 1: Build binary using official Go
# ==========================================
FROM golang:1.22-alpine AS builder

WORKDIR /app

# Install git & certificates
RUN apk add --no-cache git ca-certificates

# Copy source code and modules
COPY . .

# Download dependencies and generate go.sum
RUN go mod tidy

# Build minimal statically linked binary
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags="-w -s" -o chatia-server ./cmd/api

# ==========================================
# Step 2: Minimal runtime image (~15MB only)
# ==========================================
FROM alpine:3.19

WORKDIR /app

RUN apk add --no-cache ca-certificates tzdata

# Copy binary from builder
COPY --from=builder /app/chatia-server .
COPY --from=builder /app/.env.example .env

# Expose API port
EXPOSE 8080

# Run the server
CMD ["./chatia-server"]
