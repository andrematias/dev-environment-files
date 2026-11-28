#!/usr/bin/env bash
# Avisa os nvim abertos (SIGUSR1) quando o KDE troca esquema de cores (claro/escuro).
# O nvim relê o esquema do kdeglobals e ajusta 'background' (ver lazyvim colorschemes.lua).
set -u
last=""
dbus-monitor --session "type='signal',interface='org.kde.KGlobalSettings',member='notifyChange'" 2>/dev/null |
  while read -r line; do
    case "$line" in
      *member=notifyChange*)
        sleep 1
        scheme="$(kreadconfig6 --file kdeglobals --group General --key ColorScheme)"
        if [ "$scheme" != "$last" ]; then
          last="$scheme"
          pkill -USR1 -x nvim || true
        fi
        ;;
    esac
  done
