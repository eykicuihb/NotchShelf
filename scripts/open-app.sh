#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
app_dir="$repo_root/dist/NotchShelf.app"

if [[ ! -d "$app_dir" ]]; then
    echo "Missing $app_dir. Run npm run package first." >&2
    exit 1
fi

if pgrep -x NotchShelf >/dev/null; then
    pkill -x NotchShelf || true
    for _ in {1..20}; do
        pgrep -x NotchShelf >/dev/null || break
        sleep 0.1
    done
fi

open "$app_dir"
echo "$app_dir"
