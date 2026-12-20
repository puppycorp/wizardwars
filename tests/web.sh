#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
bun tests/web.mjs
exec python3 -B tests/browser.py
