#!/usr/bin/env bash
# Quando o KDE troca esquema de cores (claro/escuro):
# - avisa os nvim abertos (SIGUSR1); o nvim relê o kdeglobals e ajusta 'background' (ver lazyvim colorschemes.lua)
# - aponta o fundo do sddm para kde-tile-light.png ou kde-tile-dark.png (copiados pelo install.sh)
# --sddm-only: só ajusta o sddm para o esquema atual e sai (usado pelo install.sh).
set -u
SDDM_CONF=/usr/share/sddm/themes/breeze/theme.conf.user

sddm_background() {
  local mode=light
  case "$1" in *[Dd]ark*) mode=dark ;; esac
  # sem sed -i: a pasta do tema é do root, só o arquivo é do usuário
  printf '[General]\nbackground=kde-tile-%s.png\ntype=image\nshowClock=true\n' "$mode" >"$SDDM_CONF" 2>/dev/null ||
    echo "aviso: sem permissão em $SDDM_CONF (rode o install.sh)" >&2
}

if [ "${1:-}" = --sddm-only ]; then
  sddm_background "$(kreadconfig6 --file kdeglobals --group General --key ColorScheme)"
  exit
fi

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
          sddm_background "$scheme"
        fi
        ;;
    esac
  done
