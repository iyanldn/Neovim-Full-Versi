
# syntax=docker/dockerfile:1

# ========================
# Stage 1: Builder
# ========================
FROM debian:trixie AS builder

ENV DEBIAN_FRONTEND=noninteractive

ARG NEOVIM_VERSION
ARG ZIG_VERSION=0.17.1

# ========================
# Install Dependencies
# ========================
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    git \
    xz-utils \
    ninja-build \
    gettext \
    cmake \
    build-essential \
    pkg-config \
 && rm -rf /var/lib/apt/lists/*

# ========================
# Install Zig
# ========================
RUN set -eux; \
    test -n "${ZIG_VERSION}"; \
    mkdir -p /opt/zig; \
    curl -fsSL \
      "https://ziglang.org/download/${ZIG_VERSION}/zig-aarch64-linux-${ZIG_VERSION}.tar.xz" \
      -o /tmp/zig.tar.xz; \
    tar -xJf /tmp/zig.tar.xz \
      --strip-components=1 \
      -C /opt/zig; \
    ln -s /opt/zig/zig /usr/local/bin/zig; \
    test "$(zig version)" = "${ZIG_VERSION}"; \
    rm -f /tmp/zig.tar.xz

# ========================
# Clone Neovim
# ========================
RUN set -eux; \
    test -n "${NEOVIM_VERSION}"; \
    git clone \
      --depth 1 \
      --branch "${NEOVIM_VERSION}" \
      https://github.com/neovim/neovim.git \
      /neovim

WORKDIR /neovim

# ========================
# Build Neovim
# ========================
RUN make \
    CMAKE_BUILD_TYPE=Release \
    CMAKE_EXTRA_FLAGS="-DCMAKE_INSTALL_PREFIX=/nvim-arm64"

# ========================
# Install Neovim
# ========================
RUN make install

# ========================
# Verify Installation
# ========================
RUN set -eux; \
    test -x /nvim-arm64/bin/nvim; \
    test -d /nvim-arm64/share/nvim/runtime; \
    /nvim-arm64/bin/nvim --version

# ========================
# Package Artifacts
# ========================
WORKDIR /

RUN set -eux; \
    tar -czf /nvim-arm64.tar.gz -C / nvim-arm64; \
    cd /; \
    sha256sum nvim-arm64.tar.gz > sha256.txt; \
    sha256sum -c sha256.txt

# ========================
# Stage 2: Final
# ========================
FROM scratch

COPY --from=builder /nvim-arm64.tar.gz /
COPY --from=builder /sha256.txt /
