#!/usr/bin/env bash
# Mesma fonte e tamanho em todo o sistema: KDE (interface, títulos, mono), Konsole e fontconfig.
# Uso: apply-fonts.sh [família] [tamanho]
set -euo pipefail
FAMILY="${1:-IosevkaTerm Nerd Font}"
SIZE="${2:-13}"
MONO="$FAMILY Mono"
qfont() { echo "$1,$SIZE,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"; }

# KDE / Qt
for key in font toolBarFont menuFont smallestReadableFont; do
  kwriteconfig6 --file kdeglobals --group General --key "$key" "$(qfont "$FAMILY")" --notify
done
kwriteconfig6 --file kdeglobals --group General --key fixed "$(qfont "$MONO")" --notify
kwriteconfig6 --file kdeglobals --group WM --key activeFont "$(qfont "$FAMILY")" --notify

# GTK (sem kde-gtk-config): gsettings para GTK4/libadwaita e settings.ini para GTK3/4
if command -v gsettings >/dev/null; then
  gsettings set org.gnome.desktop.interface font-name "$FAMILY $SIZE"
  gsettings set org.gnome.desktop.interface document-font-name "$FAMILY $SIZE"
  gsettings set org.gnome.desktop.interface monospace-font-name "$MONO $SIZE"
fi
for v in 3.0 4.0; do
  mkdir -p "$HOME/.config/gtk-$v"
  kwriteconfig6 --file "$HOME/.config/gtk-$v/settings.ini" --group Settings --key gtk-font-name "$FAMILY $SIZE"
done

# perfis do Konsole (nvim herda do terminal)
for p in "$HOME"/.local/share/konsole/*.profile; do
  [ -e "$p" ] || continue
  kwriteconfig6 --file "$p" --group Appearance --key Font "$(qfont "$MONO")"
done

echo "fontes: $FAMILY $SIZE (mono: $MONO)"
