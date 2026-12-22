#!/usr/bin/env bash
# Run under Firejail from a reviewed checkout with bash tools/build-radv-codex.sh.
set -euo pipefail
cd "$(dirname "$0")/../codex-rs"
unset CODEX_BUILD_DRM_RENDER_NODE
cargo test --locked -p codex-linux-sandbox --lib render_node_tests
export CODEX_BUILD_DRM_RENDER_NODE=/dev/dri/renderD128
test -c "$CODEX_BUILD_DRM_RENDER_NODE"
cargo build --locked --release -p codex-cli --bin codex --target-dir target-radv
unset CODEX_BUILD_DRM_RENDER_NODE
binary="$PWD/target-radv/release/codex"
"$binary" sandbox -- /usr/bin/bash --noprofile --norc -ec '
    set -o pipefail
    test -c /dev/dri/renderD128
    test ! -e /dev/dri/card1
    exec 3<>/dev/dri/renderD128
    exec 3>&-
    vulkaninfo --summary | tee /dev/stderr | grep -F "AMD Radeon RX 6950 XT (RADV"
'
printf 'RADV enumeration passed. GPU-enabled CLI: %s\n' "$binary"
