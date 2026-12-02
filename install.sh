#!/usr/bin/env bash
# claushell installer:  curl -fsSL https://altstud.io/claushell/install.sh | bash
set -euo pipefail

BASE="${CLAUSHELL_URL:-https://altstud.io/claushell}"
DIR="${XDG_CONFIG_HOME:-$HOME/.config}/claushell"
LINE="[ -r \"$DIR/claushell.sh\" ] && . \"$DIR/claushell.sh\"  # claushell"

mkdir -p "$DIR"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]:-}")" 2>/dev/null && pwd || true)"
if [ -n "$SRC" ] && [ -f "$SRC/claushell.sh" ]; then
  cp "$SRC/claushell.sh" "$DIR/claushell.sh"
else
  curl -fsSL "$BASE/claushell.sh" -o "$DIR/claushell.sh"
fi

if [ ! -f "$DIR/config" ]; then
  cat > "$DIR/config" <<'CONF'
# claushell settings — uncomment what you want.
# CLAUSHELL_MODEL=haiku
# CLAUSHELL_HISTORY=15        # send your last 15 commands as context (they leave your machine)
# CLAUSHELL_EXEC=1            # let Claude run read-only commands (df, ls, ps, ss, git status...)
# CLAUSHELL_ALLOW="cat,grep"  # extra commands Claude may run when CLAUSHELL_EXEC=1
# CLAUSHELL_MIN_WORDS=2       # keep the normal error for single-word typos
# CLAUSHELL_LANG=French
CONF
fi

added=0
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [ -f "$rc" ] || continue
  if ! grep -q '# claushell$' "$rc"; then
    printf '\n%s\n' "$LINE" >> "$rc"
    echo "added to $rc"
  else
    echo "already in $rc"
  fi
  added=1
done
[ "$added" = 1 ] || echo "No ~/.bashrc or ~/.zshrc found. Add this line to your shell rc file yourself:
$LINE"

command -v claude >/dev/null 2>&1 || echo "Warning: 'claude' is not in PATH. Install Claude Code first: https://claude.com/claude-code"
echo "Installed in $DIR. Open a new terminal, then type a question at the prompt."
echo "Settings: $DIR/config"
