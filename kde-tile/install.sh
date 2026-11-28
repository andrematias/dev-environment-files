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
# perfis, esquemas de cores e keytabs do Konsole
link "$SRC/konsole" "$HOME/.local/share/konsole"

# claro/escuro automático usando os temas globais com Klassy (o Breeze trocaria a decoração)
kwriteconfig6 --file kdeglobals --group KDE --key DefaultLightLookAndFeel kde-tile-light.desktop
kwriteconfig6 --file kdeglobals --group KDE --key DefaultDarkLookAndFeel kde-tile-dark.desktop
kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel true --notify
# papel de parede com variante clara (images/) e escura (images_dark/); o Plasma troca sozinho
link "$SRC/wallpapers/kde-tile" "$HOME/.local/share/wallpapers/kde-tile"
plasma-apply-wallpaperimage "$HOME/.local/share/wallpapers/kde-tile" || echo "aviso: papel de parede não aplicado"

# Konsole troca de perfil junto com o claro/escuro do sistema
kwriteconfig6 --file konsolerc --group LightDarkTheme --key SyncProfileWithSystemTheme true
kwriteconfig6 --file konsolerc --group LightDarkTheme --key LightThemeProfile "VS Code Light"
kwriteconfig6 --file konsolerc --group LightDarkTheme --key DarkThemeProfile "VS Code Dark"

# mesma fonte e tamanho em todo o sistema (KDE, GTK, fontconfig; Konsole usa o perfil)
pacman -Q ttf-iosevkaterm-nerd >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm ttf-iosevkaterm-nerd
link "$SRC/fontconfig/50-kde-tile.conf" "$HOME/.config/fontconfig/conf.d/50-kde-tile.conf"
fc-cache -f >/dev/null 2>&1 || true
"$SRC/bin/apply-fonts.sh"

# Firefox: userChrome.css + user.js em todos os perfis (abas retas na altura da barra do Klassy).
# As cores vêm do tema GTK; o kde-gtk-config mantém o Breeze GTK com o esquema de cores do KDE.
pacman -Q kde-gtk-config >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm kde-gtk-config
qdbus6 org.kde.kded6 /kded org.kde.kded6.loadModule gtkconfig >/dev/null 2>&1 || true
qdbus6 org.kde.GtkConfig /GtkConfig org.kde.GtkConfig.setGtkTheme Breeze >/dev/null 2>&1 ||
  echo "aviso: tema GTK não aplicado; escolha Breeze em Estilo de aplicativos GNOME/GTK"
FF="$HOME/.mozilla/firefox"
if [ -f "$FF/profiles.ini" ]; then
  while IFS= read -r p; do
    case "$p" in /*) ;; *) p="$FF/$p" ;; esac
    link "$SRC/firefox/userChrome.css" "$p/chrome/userChrome.css"
    link "$SRC/firefox/user.js" "$p/user.js"
  done < <(sed -n 's/^Path=//p' "$FF/profiles.ini")
else
  echo "aviso: Firefox sem perfis; abra-o uma vez e rode o install.sh de novo"
fi

# watcher da troca claro/escuro: avisa os nvim (SIGUSR1) e troca o fundo do sddm
link "$SRC/bin/theme-watch.sh" "$HOME/.local/bin/kde-tile-theme-watch"
link "$SRC/systemd/kde-tile-theme-watch.service" "$HOME/.config/systemd/user/kde-tile-theme-watch.service"
systemctl --user daemon-reload
systemctl --user enable kde-tile-theme-watch.service
systemctl --user restart kde-tile-theme-watch.service

# Claude Code: edições como linha curta e /review abrindo o tuicr à direita
link "$SRC/bin/tuicr-review.sh" "$HOME/.local/bin/kde-tile-tuicr-review"
# split nativo do Konsole roda o tuicr com runCommand, que exige esta opção (reiniciar o Konsole)
kwriteconfig6 --file konsolerc --group KonsoleWindow --key EnableSecuritySensitiveDBusAPI true
CLAUDE_SETTINGS="$HOME/.claude/settings.json"
[ -f "$CLAUDE_SETTINGS" ] || echo '{}' > "$CLAUDE_SETTINGS"
tmp="$(mktemp)"
jq --arg d "$SRC/claude-mods/tuicr-review" \
  '.env = ((.env // {}) + {CLAUDE_CODE_PLUGIN_DIRS: $d})' "$CLAUDE_SETTINGS" > "$tmp" && mv "$tmp" "$CLAUDE_SETTINGS"

# atividade atual definida: sem ela o Polonium não aplica o layout (workspace.currentActivity vazio)
ACT="$(qdbus6 org.kde.ActivityManager /ActivityManager/Activities CurrentActivity 2>/dev/null || true)"
if [ -z "$ACT" ]; then
  ACT="$(qdbus6 org.kde.ActivityManager /ActivityManager/Activities ListActivities 2>/dev/null | head -1 || true)"
  [ -z "$ACT" ] && ACT="$(awk -F= '/^\[activities\]/{f=1;next} /^\[/{f=0} f&&NF{print $1;exit}' "$HOME/.config/kactivitymanagerdrc" 2>/dev/null || true)"
  [ -n "$ACT" ] && qdbus6 org.kde.ActivityManager /ActivityManager/Activities SetCurrentActivity "$ACT" >/dev/null 2>&1 || true
fi
if [ -n "$ACT" ]; then
  kwriteconfig6 --file kactivitymanagerdrc --group main --key currentActivity "$ACT"
  echo "atividade atual: $ACT"
else
  echo "aviso: nenhuma atividade encontrada; o Polonium pode não organizar as janelas"
fi

# login: SDDM (Breeze) no lugar do Plasma Login Manager, com o mesmo fundo do desktop
pacman -Q sddm sddm-kcm >/dev/null 2>&1 || sudo pacman -S --needed --noconfirm sddm sddm-kcm
# só desabilita: parar o serviço agora derrubaria a sessão atual
if pacman -Q plasma-login-manager >/dev/null 2>&1; then
  sudo systemctl disable plasmalogin.service
  sudo pacman -Rns --noconfirm plasma-login-manager
fi
sudo systemctl enable -f sddm.service
# o sddm não lê a home do usuário: as duas variantes do papel de parede vão para o tema e o
# theme.conf.user fica do usuário para o kde-tile-theme-watch trocar o fundo sem sudo
THEME=/usr/share/sddm/themes/breeze
WP="$SRC/wallpapers/kde-tile/contents"
sudo install -m644 "$WP"/images/*.png "$THEME/kde-tile-light.png"
sudo install -m644 "$WP"/images_dark/*.png "$THEME/kde-tile-dark.png"
sudo touch "$THEME/theme.conf.user"
sudo chown "$USER" "$THEME/theme.conf.user"
sudo chmod 644 "$THEME/theme.conf.user"
"$HOME/.local/bin/kde-tile-theme-watch" --sddm-only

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
