#!/usr/bin/env bash
# KDE Plasma 6 com comportamento de i3 (Polonium + atalhos Alt).
# Cria symlinks dos arquivos deste diretório para ~/.config e ~/.local/share.
# Arquivos existentes que não são links são salvos como <arquivo>.bak-<data>.
# Compila e instala a decoração Klassy a partir de ./klassy (fonte + patches); pede sudo.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y%m%d%H%M%S)"

link() {
  local target="$1" dest="$2"
  if [ -e "$dest" ] && [ ! -L "$dest" ]; then
    mv "$dest" "$dest.bak-$STAMP"
    echo "backup: $dest.bak-$STAMP"
  fi
  mkdir -p "$(dirname "$dest")"
  ln -sfn "$target" "$dest"
  echo "link:   $dest -> $target"
}

for f in "$SRC"/config/*; do
  link "$f" "$HOME/.config/$(basename "$f")"
done
link "$SRC/kwin-scripts/polonium" "$HOME/.local/share/kwin/scripts/polonium"
for d in "$SRC"/look-and-feel/*; do
  link "$d" "$HOME/.local/share/plasma/look-and-feel/$(basename "$d")"
done

# claro/escuro automático usando os temas globais com Klassy (o Breeze trocaria a decoração)
kwriteconfig6 --file kdeglobals --group KDE --key DefaultLightLookAndFeel kde-like-i3-light.desktop
kwriteconfig6 --file kdeglobals --group KDE --key DefaultDarkLookAndFeel kde-like-i3-dark.desktop
kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel true --notify

# Klassy com patches locais
KLASSY_VER="$(cd "$SRC/klassy" && bash -c 'source PKGBUILD; echo "$pkgver-$pkgrel"')"
if [ "$(pacman -Q klassy 2>/dev/null | awk '{print $2}')" != "$KLASSY_VER" ]; then
  BUILD="$(mktemp -d)"
  (cd "$SRC/klassy" && BUILDDIR="$BUILD" PKGDEST="$BUILD" SRCDEST="$BUILD" makepkg -si --noconfirm)
  rm -rf "$BUILD"
else
  echo "klassy $KLASSY_VER já instalada"
fi

echo "Faça logout/login para o KWin e o kglobalaccel recarregarem tudo."
