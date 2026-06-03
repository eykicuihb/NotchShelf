#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
build_output="$("$repo_root/scripts/build-app.sh")"
printf '%s\n' "$build_output"
"$repo_root/scripts/open-app.sh"
