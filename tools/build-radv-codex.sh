#!/usr/bin/env bash
# Run under Firejail from a reviewed checkout with bash tools/build-radv-codex.sh.
set -euo pipefail
cd "$(dirname "$0")/../codex-rs"
unset CODEX_BUILD_DRM_RENDER_NODE
cargo test --locked -p codex-linux-sandbox --lib render_node_tests
export CODEX_BUILD_DRM_RENDER_NODE=/dev/dri/renderD128
test -c "$CODEX_BUILD_DRM_RENDER_NODE"
command -v vulkaninfo >/dev/null
cargo build --locked --release -p codex-cli --bin codex --target-dir target-radv
unset CODEX_BUILD_DRM_RENDER_NODE
binary="$PWD/target-radv/release/codex"
version=$("$binary" --version)
printf '%s\n' "$version"
[[ "$version" == "codex-cli 0.179.0" ]] || exit 1
"$binary" sandbox -- /usr/bin/bash --noprofile --norc -ec '
    set -o pipefail
    test -c /dev/dri/renderD128
    ! compgen -G "/dev/dri/card*" >/dev/null || exit 1
    exec 3<>/dev/dri/renderD128
    exec 3>&-
    summary=$(vulkaninfo --summary)
    echo "$summary"
    grep -F "AMD Radeon RX 6950 XT (RADV" <<< "$summary"
'
printf 'RADV enumeration passed. GPU-enabled CLI: %s\n' "$binary"
