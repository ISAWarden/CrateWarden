#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" || "$1" == -* ]]; then
    printf 'Usage: %s <image_name>\n' "$0" >&2
    exit 2
fi

test_data="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/test_data" && pwd)"

docker run --rm --network none \
    --mount "type=bind,source=$test_data,target=/test_data,readonly" \
    --workdir /test_data \
    "$1" cargo build --frozen --target-dir /tmp/rustbuilder-test \
    --target aarch64-unknown-linux-musl \
    --target x86_64-unknown-linux-musl
