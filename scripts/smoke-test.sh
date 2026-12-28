#!/bin/bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cli="$here/mac-key-input"
"$cli" --self-test
"$cli" --dry-run com.example.app 'mkdir -p backup-vl16-$(date +%Y%m%d) $()[]{} !@#'
if "$cli" --dry-run com.example.app $'line\nbreak'; then echo "Unexpected newline acceptance" >&2; exit 1; fi
if "$cli" --dry-run com.example.app '中文'; then echo "Unexpected Unicode acceptance" >&2; exit 1; fi
if "$cli" --key com.example.app 'CTRL+C'; then echo "Unexpected shortcut acceptance" >&2; exit 1; fi
"$cli" --auto-abc --dry-run com.example.app 'ABC test'
echo 'PASS: non-interacting CLI smoke tests'
