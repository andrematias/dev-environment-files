#!/usr/bin/env bash
# mermaid-studio: validate/render Mermaid diagrams via @mermaid-js/mermaid-cli (mmdc).
# Usage:
#   render.sh validate <input.mmd|->            # parse check; exit!=0 on syntax error
#   render.sh render   <input.mmd|-> <out.svg|out.png> [--theme T] [--bg COLOR]
set -euo pipefail

MMDC=(npx --yes @mermaid-js/mermaid-cli)

die() { echo "mermaid-studio: $*" >&2; exit 2; }

cmd="${1:-}"; shift || true
[ -n "$cmd" ] || die "missing subcommand (validate|render)"

read_input() {
  # Echoes a real input file path; materializes stdin to a temp file when "-".
  local src="$1"
  if [ "$src" = "-" ]; then
    local tmp; tmp="$(mktemp --suffix=.mmd)"
    cat > "$tmp"
    echo "$tmp"
  else
    [ -f "$src" ] || die "input not found: $src"
    echo "$src"
  fi
}

case "$cmd" in
  validate)
    in_arg="${1:-}"; [ -n "$in_arg" ] || die "validate needs an input (file or -)"
    infile="$(read_input "$in_arg")"
    out="$(mktemp --suffix=.svg)"
    if "${MMDC[@]}" -i "$infile" -o "$out" >/dev/null 2>/tmp/mermaid-studio.err; then
      echo "OK: valid mermaid"
      rm -f "$out"
    else
      echo "INVALID:" >&2; cat /tmp/mermaid-studio.err >&2; exit 1
    fi
    ;;
  render)
    in_arg="${1:-}"; out="${2:-}"; shift 2 || true
    [ -n "$in_arg" ] && [ -n "$out" ] || die "render needs <input> <output>"
    theme="default"; bg="white"
    while [ $# -gt 0 ]; do
      case "$1" in
        --theme) theme="${2:?}"; shift 2 ;;
        --bg)    bg="${2:?}"; shift 2 ;;
        *) die "unknown flag: $1" ;;
      esac
    done
    infile="$(read_input "$in_arg")"
    "${MMDC[@]}" -i "$infile" -o "$out" -t "$theme" -b "$bg"
    echo "wrote $out"
    ;;
  *)
    die "unknown subcommand: $cmd (use validate|render)"
    ;;
esac
