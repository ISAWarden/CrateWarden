FROM debian:bookworm-slim AS builder
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    git wget sudo ca-certificates && \
    update-ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# musl-cross forces us to use a non-root account
RUN addgroup --gid 1234 nonroot && \
    adduser --uid 1001 --gid 1234 --disabled-password --gecos "" builder && \
    echo 'builder ALL=(ALL) NOPASSWD: ALL' >> /etc/sudoers

RUN --mount=type=cache,target=/home/builder/musl-cross chmod 777 -R /home/builder/musl-cross
USER builder

COPY ./build_musl.sh /home/builder/build_musl.sh
WORKDIR /home/builder
RUN --mount=type=cache,target=/home/builder/musl-cross bash build_musl.sh aarch64-unknown-linux-musl
RUN --mount=type=cache,target=/home/builder/musl-cross bash build_musl.sh x86_64-unknown-linux-musl

FROM rust:slim-bookworm
ARG RUST_TOOLCHAIN=stable
ENV RUSTUP_TOOLCHAIN=${RUST_TOOLCHAIN}
RUN rustup toolchain install "${RUST_TOOLCHAIN}" --profile minimal && \
    rustup default "${RUST_TOOLCHAIN}" && \
    rustup target add --toolchain "${RUST_TOOLCHAIN}" \
    x86_64-unknown-linux-musl \
    aarch64-unknown-linux-musl

RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    pkg-config libssl-dev perl make git wget && \
    rm -rf /var/lib/apt/lists/*

COPY --from=builder /opt/x-tools /opt/x-tools

ENV PATH="/opt/x-tools/aarch64-unknown-linux-musl/bin:/opt/x-tools/x86_64-unknown-linux-musl/bin:$PATH"
ENV CARGO_TARGET_AARCH64_UNKNOWN_LINUX_MUSL_LINKER=aarch64-unknown-linux-musl-gcc
ENV CARGO_TARGET_X86_64_UNKNOWN_LINUX_MUSL_LINKER=x86_64-unknown-linux-musl-gcc
