#!/usr/bin/env bash
# rice-kde installer: DarkShadow's Shell (Quickshell) on KDE Plasma / KWin, Arch Linux / CachyOS.
#
#   bash install.sh            install, test the new shell, and only then (after you agree) turn off Plasma's panel
#   bash install.sh --no-test  install files only, change nothing about Plasma
#
# Safety:
#   * nothing of KDE is deleted: Plasma's packages stay, its configs are backed up first
#   * the new shell is tested live; if you do not answer "TAK" within 90 s, Plasma's panel comes back by itself
#   * rice-kde-restore (in ~/.local/bin) undoes the switch at any time
set -uo pipefail

REPO_URL="https://github.com/RedPands2221/rice-kde"
WALLS_URL="$REPO_URL/releases/latest/download/wallpapers.tar.zst"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
QS="$HOME/.config/quickshell"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.local/share/rice-kde/backup-$STAMP"
STATE="$HOME/.local/share/rice-kde"
TEST_SECONDS=90

c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_err=$'\e[31m'; c_b=$'\e[1m'; c_0=$'\e[0m'
say()  { printf '%s==>%s %s\n' "$c_b" "$c_0" "$*"; }
ok()   { printf '%s ✓%s %s\n' "$c_ok" "$c_0" "$*"; }
warn() { printf '%s !%s %s\n' "$c_warn" "$c_0" "$*"; }
die()  { printf '%s ✗ %s%s\n' "$c_err" "$*" "$c_0" >&2; exit 1; }

NO_TEST=0
[ "${1:-}" = "--no-test" ] && NO_TEST=1

# ---------- 1. checks ----------
say "Sprawdzam system"
[ "$(id -u)" -ne 0 ] || die "Nie uruchamiaj jako root. Uruchom jako zwykły użytkownik (sudo zapyta o hasło sam)."
command -v pacman >/dev/null || die "To nie jest Arch / CachyOS (brak pacmana)."
if [ "$NO_TEST" -eq 0 ]; then
  case "${XDG_CURRENT_DESKTOP:-}" in *KDE*) ;; *) die "Uruchom installer w sesji KDE Plasma (teraz: ${XDG_CURRENT_DESKTOP:-brak}).";; esac
  [ "${XDG_SESSION_TYPE:-}" = wayland ] || die "Potrzebna sesja Plasma (Wayland). Wyloguj się i wybierz 'Plasma (Wayland)'."
fi
ok "Arch + KDE Plasma (Wayland)"

# ---------- 2. packages ----------
say "Instaluję pakiety"
PKGS=(quickshell qt6-5compat qt6-svg qt6-imageformats qt6-multimedia matugen awww cava cliphist wl-clipboard
      playerctl brightnessctl jq python spectacle libnotify networkmanager bluez-utils wireplumber
      noto-fonts noto-fonts-emoji fuzzel)
MISSING=()
for p in "${PKGS[@]}"; do pacman -Qq "$p" >/dev/null 2>&1 || MISSING+=("$p"); done
if [ "${#MISSING[@]}" -gt 0 ]; then
  REPO=(); AUR=()
  for p in "${MISSING[@]}"; do if pacman -Si "$p" >/dev/null 2>&1; then REPO+=("$p"); else AUR+=("$p"); fi; done
  [ "${#REPO[@]}" -gt 0 ] && { sudo pacman -S --needed --noconfirm "${REPO[@]}" || die "pacman nie zainstalował: ${REPO[*]}"; }
  if [ "${#AUR[@]}" -gt 0 ]; then
    AH=$(command -v paru || command -v yay || true)
    [ -n "$AH" ] || die "Te pakiety są tylko w AUR: ${AUR[*]}. Zainstaluj paru lub yay i uruchom installer ponownie."
    "$AH" -S --needed --noconfirm "${AUR[@]}" || die "$(basename "$AH") nie zainstalował: ${AUR[*]}"
  fi
fi
ok "Pakiety gotowe"

# ---------- 3. backup + files ----------
say "Kopia zapasowa obecnych ustawień -> $BACKUP"
mkdir -p "$BACKUP"
for f in kglobalshortcutsrc kwinrc kdeglobals kxkbrc plasma-org.kde.plasma.desktop-appletsrc plasmashellrc; do
  [ -f "$HOME/.config/$f" ] && cp -a "$HOME/.config/$f" "$BACKUP/"
done
[ -d "$QS" ] && cp -a "$QS" "$BACKUP/quickshell"
[ -d "$BIN" ] && { mkdir -p "$BACKUP/bin"; for f in "$SRC"/bin/* "$SRC"/kde/*; do [ -e "$BIN/$(basename "$f")" ] && cp -a "$BIN/$(basename "$f")" "$BACKUP/bin/"; done; }
echo "$BACKUP" > "$STATE/last-backup" 2>/dev/null || { mkdir -p "$STATE"; echo "$BACKUP" > "$STATE/last-backup"; }
ok "Kopia gotowa"

say "Kopiuję shell"
mkdir -p "$QS" "$BIN" "$HOME/.local/share/fonts/rice-kde" "$HOME/.config/rice"
cp -a "$SRC/quickshell/." "$QS/"
install -m755 "$SRC"/bin/* "$BIN/"
install -m755 "$SRC"/kde/* "$BIN/"
cp -a "$SRC/assets/fonts/." "$HOME/.local/share/fonts/rice-kde/"
fc-cache -f >/dev/null 2>&1
case ":$PATH:" in *":$BIN:"*) ;; *) warn "$BIN nie jest w PATH; skróty i tak działają (pełne ścieżki)";; esac
ok "Pliki na miejscu"

# ---------- 4. wallpapers ----------
WD="$HOME/Pictures/Wallpapers"
if [ -n "$(ls -A "$WD" 2>/dev/null)" ]; then
  ok "Tapety już są w $WD"
else
  say "Pobieram tapety (~300 MB)"
  mkdir -p "$WD"
  if curl -fL --progress-bar "$WALLS_URL" | tar --zstd -x -C "$WD"; then ok "Tapety w $WD"
  else warn "Nie udało się pobrać tapet. Shell działa bez nich; pobierz ręcznie: $WALLS_URL"; fi
fi

[ "$NO_TEST" -eq 1 ] && { ok "Zainstalowano (bez testu). Plasma nie została zmieniona."; exit 0; }

# ---------- 5. live test ----------
cat <<EOF

${c_b}Test nowego shella${c_0}
Za chwilę panel Plasmy zniknie i pojawi się nowy pasek z tapetą.
Okna i programy zostają otwarte. To okno terminala też.

  * Jeśli wszystko wygląda dobrze, wróć tutaj i wpisz ${c_b}TAK${c_0}.
  * Jeśli coś jest nie tak (albo nic nie widzisz), ${c_b}nic nie rób${c_0}:
    po ${TEST_SECONDS} sekundach Plasma wróci sama.

EOF
read -r -p "Naciśnij Enter, żeby zacząć test… " _

restore_plasma() {
  "$BIN/rice-desktop" stop >/dev/null 2>&1
  pkill -x awww-daemon 2>/dev/null
  systemctl --user start plasma-plasmashell.service 2>/dev/null || (setsid plasmashell >/dev/null 2>&1 &)
}
trap 'echo; warn "Przerwano: przywracam Plasmę"; restore_plasma; exit 1' INT TERM

systemctl --user stop plasma-plasmashell.service 2>/dev/null || kquitapp6 plasmashell 2>/dev/null
sleep 1
"$BIN/rice-walls" awww >/dev/null 2>&1 &
"$BIN/rice-kde-keys" apply
"$BIN/rice-desktop" start >/dev/null 2>&1 &

sleep 4
if ! "$BIN/rice-running" rice-desktop >/dev/null 2>&1 && ! pgrep -f "quickshell.*rice-desktop|qs .*rice-desktop" >/dev/null; then
  warn "Nowy shell nie wystartował. Przywracam Plasmę."
  "$BIN/rice-kde-keys" remove
  restore_plasma
  die "Test nieudany. Nic nie zostało wyłączone. Log: ~/.cache/rice/"
fi

ANSWER=""
read -r -t "$TEST_SECONDS" -p "Działa? Wpisz TAK, żeby zostawić nowy shell (inaczej powrót do Plasmy za ${TEST_SECONDS}s): " ANSWER || true
trap - INT TERM

if [ "$ANSWER" != "TAK" ] && [ "$ANSWER" != "tak" ]; then
  echo; warn "Brak potwierdzenia: wracam do Plasmy. Nic nie zostało wyłączone."
  "$BIN/rice-kde-keys" remove
  restore_plasma
  echo "Shell jest zainstalowany. Spróbuj ponownie: bash $SRC/install.sh"
  exit 0
fi

# ---------- 6. switch for good ----------
say "Wyłączam panel Plasmy na stałe (pakiety KDE zostają)"
systemctl --user mask plasma-plasmashell.service >/dev/null 2>&1
mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/rice-kde.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=DarkShadow's Shell (KDE)
Exec=sh -c "$BIN/rice-walls awww; $BIN/rice-kde-keys apply; $BIN/rice-desktop start"
X-KDE-autostart-phase=2
EOF
date > "$STATE/switched"
ok "Gotowe! Nowy shell startuje po każdym logowaniu."
echo
echo "Powrót do zwykłej Plasmy w dowolnej chwili:  ${c_b}rice-kde-restore${c_0}"
