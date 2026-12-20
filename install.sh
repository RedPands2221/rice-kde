#!/usr/bin/env bash
# rice-kde installer: the user's Quickshell UI on the caelestia-kde engine (KDE Plasma 6, Arch / CachyOS).
#
# Two consents, nothing permanent before each one:
#   1. caelestia-kde (pinned commit) is installed with its own full installer. Its system changes are listed
#      first and need "TAK".
#   2. The user's UI is tested live for 90 s. Without "TAK", caelestia's own shell comes back.
# Back:  rice-kde-restore --caelestia   (caelestia's shell)   |   rice-kde-restore --plasma   (plain Plasma)
set -uo pipefail

REPO_URL="https://github.com/RedPands2221/rice-kde"
WALLS_URL="$REPO_URL/releases/latest/download/wallpapers.tar.zst"
CAELESTIA_URL="https://github.com/caelestia-kde/caelestia"
CAELESTIA_COMMIT="6ee615f7cf56bbeb6b31903b14f66e57a8e8293a"   # pinned: v3.0.0 line, tested API
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$HOME/.local/bin"
QS="$HOME/.config/quickshell"
STATE="$HOME/.local/share/rice-kde"
CAE="$STATE/caelestia"
UNITS="$HOME/.config/systemd/user"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$STATE/backup-$STAMP"
TEST_SECONDS=90

c_ok=$'\e[32m'; c_warn=$'\e[33m'; c_err=$'\e[31m'; c_b=$'\e[1m'; c_0=$'\e[0m'
say()  { printf '%s==>%s %s\n' "$c_b" "$c_0" "$*"; }
ok()   { printf '%s ✓%s %s\n' "$c_ok" "$c_0" "$*"; }
warn() { printf '%s !%s %s\n' "$c_warn" "$c_0" "$*"; }
die()  { printf '%s ✗ %s%s\n' "$c_err" "$*" "$c_0" >&2; exit 1; }
yes_tak() { [ "$1" = "TAK" ] || [ "$1" = "tak" ]; }

# ---------- 1. checks ----------
say "Sprawdzam system"
[ "$(id -u)" -ne 0 ] || die "Nie uruchamiaj jako root (sudo zapyta o hasło samo)."
command -v pacman >/dev/null || die "To nie jest Arch / CachyOS (brak pacmana)."
case "${XDG_CURRENT_DESKTOP:-}" in *KDE*) ;; *) die "Uruchom w sesji KDE Plasma (teraz: ${XDG_CURRENT_DESKTOP:-brak}).";; esac
[ "${XDG_SESSION_TYPE:-}" = wayland ] || die "Potrzebna sesja Plasma (Wayland)."
command -v git >/dev/null || sudo pacman -S --needed --noconfirm git || die "Brak gita."
ok "Arch + KDE Plasma (Wayland)"

# ---------- 1b. old version (rice-kde v1, without caelestia) ----------
mkdir -p "$STATE"
bash "$SRC/kde/rice-kde-cleanup-v1" || die "Nie udało się usunąć starej wersji."

# ---------- 2. backup ----------
say "Kopia zapasowa ustawień KDE -> $BACKUP"
mkdir -p "$BACKUP"
for f in kglobalshortcutsrc kwinrc kdeglobals kxkbrc kscreenlockerrc kwinrulesrc konsolerc \
         plasma-org.kde.plasma.desktop-appletsrc plasmashellrc; do
  [ -f "$HOME/.config/$f" ] && cp -a "$HOME/.config/$f" "$BACKUP/"
done
[ -d "$QS" ] && cp -a "$QS" "$BACKUP/quickshell"
echo "$BACKUP" > "$STATE/last-backup"
ok "Kopia gotowa"

# ---------- 3. consent 1: caelestia-kde ----------
if systemctl --user cat caelestia-shell.service >/dev/null 2>&1 && [ -d "$CAE/.git" ]; then
  ok "caelestia-kde już zainstalowana"
else
  cat <<EOF

${c_b}Krok 1 z 2: silnik caelestia-kde${c_0}  (${CAELESTIA_URL}, GPL-3.0)
Jego installer zmieni system NA STAŁE, zanim zobaczysz nowy pulpit:
  * pełna aktualizacja systemu (pacman -Syu) — tego nie da się cofnąć
  * ekran logowania SDDM w stylu Caelestii (+ reguła sudoers bez hasła do synchronizacji motywu)
  * reguła udev dla uinput, wyłączony keyd (jeśli był)
  * usunięte panele Plasmy, 5 pulpitów wirtualnych, zmiana powłoki logowania (chsh)
  * ekran blokady Caelestii, efekty KWin, skróty klawiszowe, kompilacja pluginu C++ (kilka-kilkanaście minut)
Większość (poza aktualizacją systemu) cofa:  rice-kde-restore --plasma

EOF
  read -r -p "Wpisz TAK, żeby zainstalować caelestia-kde (cokolwiek innego = przerwij): " A
  yes_tak "$A" || { warn "Przerwano. Nic nie zostało zmienione poza kopią zapasową."; exit 0; }

  say "Pobieram caelestia-kde @ ${CAELESTIA_COMMIT:0:7}"
  rm -rf "$CAE.tmp"
  git clone -q --recurse-submodules "$CAELESTIA_URL" "$CAE.tmp" || die "Nie udało się pobrać caelestia-kde."
  git -C "$CAE.tmp" checkout -q --detach "$CAELESTIA_COMMIT" || die "Brak commita $CAELESTIA_COMMIT."
  git -C "$CAE.tmp" submodule update -q --init --recursive
  [ "$(git -C "$CAE.tmp" rev-parse HEAD)" = "$CAELESTIA_COMMIT" ] || die "Zła wersja caelestia-kde."
  rm -rf "$CAE" && mv "$CAE.tmp" "$CAE"

  say "Instaluję caelestia-kde (to potrwa)"
  bash "$CAE/scripts/setup.sh" --yes --no-input --preset recommended --log-file "$STATE/caelestia-install.log"
  rc=$?
  [ "$rc" -eq 0 ] || die "Installer caelestia-kde zakończył się kodem $rc. Log: $STATE/caelestia-install.log i ~/.cache/caelestia-kde/latest.log"
  ok "caelestia-kde zainstalowana"
fi

# ---------- 4. user's UI files (nothing enabled yet) ----------
say "Kopiuję Twój shell"
mkdir -p "$QS" "$BIN" "$UNITS/caelestia-shell.service.d" "$HOME/.local/share/fonts/rice-kde" "$HOME/.config/rice"
for d in "$SRC"/quickshell/*/; do n=$(basename "$d"); [ "$n" = caelestia ] && continue; rm -rf "${QS:?}/$n"; cp -a "$d" "$QS/$n"; done
install -m755 "$SRC"/bin/* "$SRC"/kde/* "$BIN/"
install -m644 "$SRC/systemd/rice-shell.service" "$UNITS/rice-shell.service"
install -m644 "$SRC/systemd/caelestia-shell-rice.conf" "$UNITS/caelestia-shell.service.d/rice.conf"
cp -a "$SRC/assets/fonts/." "$HOME/.local/share/fonts/rice-kde/"
fc-cache -f >/dev/null 2>&1
systemctl --user daemon-reload
ok "Pliki na miejscu"

WD="$HOME/Pictures/Wallpapers/rice"
[ -s "$STATE/walls-dir" ] && WD="$(cat "$STATE/walls-dir")"     # wallpapers left by v1
if [ -n "$(ls -A "$WD" 2>/dev/null)" ]; then ok "Tapety już są w $WD"
else
  say "Pobieram tapety (~290 MB)"; mkdir -p "$WD"
  if curl -fL --progress-bar "$WALLS_URL" | tar --zstd -x -C "$WD"; then ok "Tapety w $WD"
  else warn "Nie udało się pobrać tapet: $WALLS_URL (shell działa bez nich)"; fi
fi

# ---------- 5. consent 2: live test ----------
cat <<EOF

${c_b}Krok 2 z 2: test Twojego pulpitu${c_0}
Pasek Caelestii zniknie, a pojawi się nowy. Okna i ten terminal zostają.
  * Wygląda dobrze -> wróć tutaj i wpisz ${c_b}TAK${c_0}.
  * Coś nie tak / nic nie widać -> ${c_b}nic nie rób${c_0}: po ${TEST_SECONDS} s wraca pasek Caelestii.

EOF
read -r -p "Enter = start testu… " _

rollback() {
  systemctl --user stop rice-shell-test.service 2>/dev/null
  "$BIN/rice-kde-keys" remove
  systemctl --user start caelestia-shell.service 2>/dev/null
}
trap 'echo; warn "Przerwano: wracam do Caelestii"; rollback; exit 1' INT TERM

systemctl --user stop caelestia-shell.service 2>/dev/null
sleep 1
"$BIN/rice-kde-keys" apply
systemd-run --user --unit=rice-shell-test --collect -q "$BIN/rice-desktop-kde"
sleep 5
if ! systemctl --user is-active -q rice-shell-test.service; then
  rollback; trap - INT TERM
  die "Twój shell nie wystartował (journalctl --user -u rice-shell-test). Wróciła Caelestia."
fi

ANSWER=""
read -r -t "$TEST_SECONDS" -p "Działa? Wpisz TAK (inaczej powrót do Caelestii za ${TEST_SECONDS}s): " ANSWER || true
trap - INT TERM
if ! yes_tak "$ANSWER"; then
  echo; warn "Brak potwierdzenia: wraca pasek Caelestii. Spróbuj ponownie: bash $SRC/install.sh"
  rollback; exit 0
fi

# ---------- 6. switch for good ----------
say "Ustawiam Twój pulpit na stałe"
systemctl --user stop rice-shell-test.service 2>/dev/null
touch "$STATE/switched"
echo 2 > "$STATE/version"
rm -f "$HOME/.config/autostart/rice-kde.desktop"
mkdir -p "$HOME/.config/autostart"
cat > "$HOME/.config/autostart/rice-kde-keys.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=rice-kde keys
Exec=$BIN/rice-kde-keys apply
X-KDE-autostart-phase=2
EOF
systemctl --user daemon-reload
systemctl --user enable --now rice-shell.service
ok "Gotowe! Twój pulpit startuje po każdym logowaniu (silnik: caelestia-kde)."
echo "Powrót: ${c_b}rice-kde-restore --caelestia${c_0} (pasek Caelestii) lub ${c_b}rice-kde-restore --plasma${c_0} (zwykła Plasma)"
