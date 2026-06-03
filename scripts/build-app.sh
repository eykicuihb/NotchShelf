#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

swift build -c debug --product NotchShelf
bin_dir="$(swift build -c debug --show-bin-path)"

app_dir="$repo_root/dist/NotchShelf.app"
contents_dir="$app_dir/Contents"
macos_dir="$contents_dir/MacOS"

rm -rf "$app_dir"
mkdir -p "$macos_dir"
cp "$bin_dir/NotchShelf" "$macos_dir/NotchShelf"
cp "$repo_root/packaging/Info.plist" "$contents_dir/Info.plist"
chmod +x "$macos_dir/NotchShelf"

codesign_identity="${CODESIGN_IDENTITY:--}"
if [[ "$codesign_identity" == "-" ]]; then
    cat >&2 <<'EOF'
Warning: signing NotchShelf.app with an ad-hoc identity.
Set CODESIGN_IDENTITY to a real local code-signing identity for stable development builds.
EOF
fi
codesign --force --deep --sign "$codesign_identity" "$app_dir" >/dev/null

echo "$app_dir"
