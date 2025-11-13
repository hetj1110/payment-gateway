# ===============================================
# Stage 1: Builder — Compile Go binary
# ===============================================
FROM golang:1.21-alpine AS builder

# Install git and ca-certificates (required for fetching Go modules)
RUN apk add --no-cache git ca-certificates

# Set working directory inside container
WORKDIR /app

# Copy go.mod first (needed to resolve dependencies)
COPY go.mod ./
RUN echo "📝 go.mod copied successfully"

# Copy entire source code (so tidy can see imports)
COPY . .
RUN echo "📦 Source code copied"

# Run 'go mod tidy' to download dependencies and generate go.sum
RUN echo "⚡ Running go mod tidy..." \
    && go mod tidy \
    && echo "✅ Dependencies downloaded and go.sum created if missing"


# Build the Go binary from main.go
RUN echo "🏗️ Building router binary..." \
    && go build -o router ./main.go \
    && echo "✅ Binary built successfully"

# ===============================================
# Stage 2: Minimal runtime image
# ===============================================
FROM alpine:3.18

# Install certificates for HTTPS requests (needed by the app if making HTTPS calls)
RUN apk add --no-cache ca-certificates

# Set working directory
WORKDIR /app

# Copy the compiled Go binary from the builder stage
COPY --from=builder /app/router .

# Expose the port that router service will listen on
EXPOSE 8090

# Default command to run the binary when container starts
CMD ["./router"]
