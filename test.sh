#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" || "$1" == -* ]]; then
    printf 'Usage: %s <image_name>\n' "$0" >&2
    exit 2
fi

image="$1"
test_data="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/test_data" && pwd)"

docker image inspect "$image" >/dev/null

temp_dir="$(mktemp -d)"
runtime_image="cratewarden-hello-world:${temp_dir##*/}"
runtime_imported=false

cleanup() {
    local status=$?
    if "$runtime_imported" && ! docker image rm -- "$runtime_image"; then
        if [[ "$status" -eq 0 ]]; then
            status=1
        fi
    fi
    rm -rf -- "$temp_dir"
    exit "$status"
}
trap cleanup EXIT

docker run --rm --network none \
    --mount "type=bind,source=$test_data,target=/test_data,readonly" \
    --workdir /test_data \
    "$image" sh -eu -c '
        case "$(uname -m)" in
            aarch64) target=aarch64-unknown-linux-musl ;;
            x86_64) target=x86_64-unknown-linux-musl ;;
            *) echo "Unsupported container architecture: $(uname -m)" >&2; exit 1 ;;
        esac

        target_dir=/tmp/rustbuilder-test
        cargo build --frozen --target-dir "$target_dir" \
            --target aarch64-unknown-linux-musl \
            --target x86_64-unknown-linux-musl
        exec tar -C "$target_dir/$target/debug" -cf - hello-world
    ' > "$temp_dir/rootfs.tar"

docker image import --change 'ENTRYPOINT ["/hello-world"]' \
    "$temp_dir/rootfs.tar" "$runtime_image" >/dev/null
runtime_imported=true
docker run --rm --network none "$runtime_image"
