#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../game"
phones="$(mktemp -d)"
trap 'rm -rf -- "$phones"' EXIT
for action in write read; do
  for phone in A B; do
    mkdir -p "$phones/$phone"
    XDG_DATA_HOME="$phones/$phone" timeout 60 godot --headless --script ../tests/device_save.gd -- "$phone" "$action" 2>&1 | tee "$phones/output"
    grep -Fq 'DEVICE SAVE PASSED' "$phones/output"
    if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$phones/output"; then exit 1; fi
  done
done
