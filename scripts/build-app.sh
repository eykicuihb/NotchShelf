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

echo "$app_dir"
