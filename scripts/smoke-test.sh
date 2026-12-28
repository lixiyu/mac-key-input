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
"$cli" --dry-run --click com.example.app 100 200
"$cli" --dry-run --click com.example.app -100 200
"$cli" --dry-run --scroll com.example.app 100 200 -400
"$cli" --dry-run --scroll com.example.app 100 200 400
if "$cli" --dry-run --click com.example.app nan 200; then echo "Unexpected invalid point acceptance" >&2; exit 1; fi
if "$cli" --dry-run --click com.example.app 100 inf; then echo "Unexpected infinite point acceptance" >&2; exit 1; fi
if "$cli" --dry-run --scroll com.example.app 100 200 0; then echo "Unexpected zero scroll acceptance" >&2; exit 1; fi
if "$cli" --dry-run --scroll com.example.app 100 200 1201; then echo "Unexpected large scroll acceptance" >&2; exit 1; fi
if "$cli" --dry-run --scroll com.example.app 100 200 1.5; then echo "Unexpected fractional scroll acceptance" >&2; exit 1; fi
echo 'PASS: non-interacting CLI smoke tests (keyboard and mouse)'
