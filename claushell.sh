# claushell — talk to Claude straight from your shell prompt.
# Sourced from ~/.bashrc or ~/.zshrc. Needs Claude Code (`claude`) in PATH.
# https://altstud.io/claushell/

[ -n "${BASH_VERSION:-}${ZSH_VERSION:-}" ] || return 0
case $- in *i*) ;; *) return 0 ;; esac

# Settings (override in ~/.config/claushell/config, or export before sourcing):
#   CLAUSHELL_MODEL      model alias passed to claude            (default: haiku)
#   CLAUSHELL_HISTORY    number of past commands sent as context (default: 0 = none)
#   CLAUSHELL_EXEC       1 = let Claude run read-only commands   (default: 0)
#   CLAUSHELL_ALLOW      extra allowed commands, comma-separated (e.g. "cat,grep,docker ps")
#   CLAUSHELL_MIN_WORDS  lines shorter than this keep the normal "command not found" (default: 1)
#   CLAUSHELL_LANG       force the answer language               (default: language of the line)
[ -r "${XDG_CONFIG_HOME:-$HOME/.config}/claushell/config" ] && . "${XDG_CONFIG_HOME:-$HOME/.config}/claushell/config"

_claushell_os() {
  if [ -r /etc/os-release ]; then ( . /etc/os-release; printf '%s' "${PRETTY_NAME:-Linux}" )
  elif command -v sw_vers >/dev/null 2>&1; then printf 'macOS %s' "$(sw_vers -productVersion)"
  else uname -sr
  fi
}

_claushell_pm() {
  local pm
  for pm in dnf apt pacman zypper apk brew; do
    if command -v "$pm" >/dev/null 2>&1; then printf '%s' "$pm"; return; fi
  done
  printf 'unknown'
}

_claushell_history() {
  local n="${CLAUSHELL_HISTORY:-0}"
  [ "$n" -gt 0 ] 2>/dev/null || return 0
  if [ -n "${ZSH_VERSION:-}" ]; then
    fc -ln -"$n" 2>/dev/null
  else
    HISTTIMEFORMAT= history "$n" 2>/dev/null | sed 's/^ *[0-9]*\*\{0,1\} *//'
  fi
}

# _claushell_run <origin> <line...>   origin: notfound | direct
_claushell_run() {
  local origin="$1"; shift
  local line="$*"
  if ! command -v claude >/dev/null 2>&1; then
    echo "claushell: 'claude' (Claude Code) is not in PATH" >&2
    return 127
  fi

  local why hist sys
  if [ "$origin" = notfound ]; then
    why="The user typed a line at their shell prompt and its first word is not a known command, so the shell handed the line to you instead of printing 'command not found'. The shell already parsed the line (quotes, globs), so it may be mangled: guess the intent."
  else
    why="The user sent you this line on purpose from their shell prompt."
  fi

  sys="You are claushell, a helper living in the user's terminal. $why
Shell: ${ZSH_VERSION:+zsh}${BASH_VERSION:+bash}. System: $(_claushell_os). Package manager: $(_claushell_pm). Current directory: $PWD.
Work out what the line is:
- a question or a sentence meant for you: answer it directly;
- a real command that is not installed: name the package and give the install command for this system, in one or two lines;
- a typo: give the corrected command.
Never do anything that changes the machine (install, delete, write, restart, sudo): give the command to run instead.
Keep it short. Plain text for a terminal, no markdown. Put each command on its own line.
Answer in ${CLAUSHELL_LANG:-the language the line is written in; if the line is too short to tell, use the locale ${LANG:-en_US}}."

  hist="$(_claushell_history)"
  if [ -n "$hist" ]; then
    sys="$sys
The user's latest commands, most recent last (the last one is the typed line). Use them only if the line refers to them or they help to understand it:
$hist"
  fi

  local -a args
  args=(-p --model "${CLAUSHELL_MODEL:-haiku}" --strict-mcp-config --no-session-persistence)

  if [ "${CLAUSHELL_EXEC:-0}" = 1 ]; then
    sys="$sys
When the answer requires looking at the machine (disk size, memory, IP, ports, processes, directory content, git state...), run the allowed read-only commands yourself and give the result summed up in plain words. Then end with every command you ran, each on its own line prefixed with '\$ ', followed by one line explaining what it does and what its options are for, so the user can do it alone next time."
    # Read-only commands only. `find` is left out on purpose (-delete, -exec).
    local -a ro tools
    ro=(df du ls lsblk free uptime uname hostname whoami id date pwd ip ss ps nproc lscpu
        stat wc which type file netstat lsof sw_vers vm_stat
        "rpm -q" "dnf list" "dnf info" "apt list" "apt show" "dpkg -l" "pacman -Q" "brew list" "brew info"
        "systemctl status" "systemctl is-active"
        "git status" "git log" "git diff" "git branch")
    local c rest="${CLAUSHELL_ALLOW:-}"
    while [ -n "$rest" ]; do
      c="${rest%%,*}"
      if [ "$c" = "$rest" ]; then rest=""; else rest="${rest#*,}"; fi
      c="${c#"${c%%[! ]*}"}"; c="${c%"${c##*[! ]}"}"
      [ -n "$c" ] && ro+=("$c")
    done
    tools=()
    for c in "${ro[@]}"; do tools+=("Bash($c:*)"); done
    args+=(--tools Bash --allowedTools "${tools[@]}")
  else
    args+=(--tools "")
  fi

  claude "${args[@]}" --append-system-prompt "$sys" -- "Typed line: $line" < /dev/null
}

# Direct use:  claushell how do I list open ports
claushell() { _claushell_run direct "$@"; }

_claushell_not_found() {
  if [ "$#" -lt "${CLAUSHELL_MIN_WORDS:-1}" ]; then
    echo "$1: command not found" >&2
    return 127
  fi
  _claushell_run notfound "$@"
}

if [ -n "${ZSH_VERSION:-}" ]; then
  command_not_found_handler() { _claushell_not_found "$@"; }
  # Alt+Enter: send the raw line, untouched by the shell (apostrophes, ?, | ...)
  _claushell_widget() {
    local l="$BUFFER"
    [ -n "$l" ] || return 0
    print -s -- "$l"
    BUFFER=""
    zle -I
    print
    _claushell_run direct "$l"
    zle reset-prompt
  }
  zle -N _claushell_widget
  bindkey '^[^M' _claushell_widget
else
  command_not_found_handle() { _claushell_not_found "$@"; }
  _claushell_key() {
    [ -n "$READLINE_LINE" ] || return 0
    history -s -- "$READLINE_LINE"
    echo
    _claushell_run direct "$READLINE_LINE"
    READLINE_LINE=""; READLINE_POINT=0
  }
  bind -x '"\e\r": _claushell_key' 2>/dev/null
fi
