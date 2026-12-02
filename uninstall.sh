#!/usr/bin/env bash
set -euo pipefail
DIR="${XDG_CONFIG_HOME:-$HOME/.config}/claushell"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [ -f "$rc" ] || continue
  if grep -q '# claushell$' "$rc"; then
    tmp="$(mktemp)"
    grep -v '# claushell$' "$rc" > "$tmp" || true
    cat "$tmp" > "$rc"; rm -f "$tmp"
    echo "removed from $rc"
  fi
done
rm -rf "$DIR"
echo "claushell removed. Open a new terminal."
