#!/usr/bin/env bash
# KDE Plasma 6 com comportamento de i3 (Polonium + atalhos Alt).
# Cria symlinks dos arquivos deste diretório para ~/.config e ~/.local/share.
# Arquivos existentes que não são links são salvos como <arquivo>.bak-<data>.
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
for f in "$SRC"/color-schemes/*; do
  link "$f" "$HOME/.local/share/color-schemes/$(basename "$f")"
done

# esquema com a cor de foco do i3 (#ad3c03); fica gravado no kdeglobals
plasma-apply-colorscheme BreezeLightI3 || true

echo "Faça logout/login para o KWin e o kglobalaccel recarregarem tudo."
