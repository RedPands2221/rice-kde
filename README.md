# rice-kde — DarkShadow's Shell na silniku caelestia-kde

Własny pulpit (pasek, widżety, dashboard, ustawienia, ekran blokady, tapety) zbudowany w Quickshell,
działający na silniku [caelestia-kde](https://github.com/caelestia-kde/caelestia) (KDE Plasma 6, KWin, Wayland).
Dla Arch Linux / CachyOS. Caelestia daje integrację z KWin, efekty, skróty i ekran blokady; wygląd, pasek,
widżety, Ustawienia i tapety są moje.

## Instalacja

W sesji **Plasma (Wayland)** otwórz terminal i wklej:

```bash
git clone https://github.com/RedPands2221/rice-kde && cd rice-kde && bash install.sh
```

Installer ma **dwie zgody**:
1. Wypisuje zmiany, które zrobi installer caelestia-kde (m.in. pełna aktualizacja systemu, ekran logowania SDDM,
   usunięcie paneli Plasmy) i czeka na `TAK`. Caelestia jest pobierana w przypiętej, sprawdzonej wersji.
2. Pokazuje Twój nowy pulpit na próbę. Wpisz `TAK` w 90 s, inaczej wraca pasek Caelestii.

## Aktualizacja ze starej wersji

Wystarczy pobrać nowe repo i uruchomić `install.sh`: installer sam usuwa poprzednią wersję (bez Caelestii),
przywraca panel Plasmy i zostawia pobrane tapety.

```bash
rm -rf rice-kde && git clone https://github.com/RedPands2221/rice-kde && cd rice-kde && bash install.sh
```

## Powrót

```bash
rice-kde-restore --caelestia   # pasek Caelestii zamiast mojego UI
rice-kde-restore --plasma      # zwykła Plasma (odinstalowuje caelestia-kde; aktualizacji systemu nie cofa)
```

## Różnice względem wersji na Hyprland

- Alt+Tab to przełącznik okien KWin (przełącznik shella wymaga Hyprlanda).
- Ekran blokady pochodzi z Caelestii (Super+L).
- Zrzuty ekranu i nagrywanie robi Spectacle (Print, Shift+Print, Super+Shift+R).
- Brak odstępów między oknami (gaps) i kafelkowania: KWin układa okna po swojemu.
- „Auto-hide widgets” nie ukrywa widżetów, gdy są otwarte okna.

## Skróty

Super+R launcher · Super+Return terminal · Super+U ustawienia · Super+W tapety · Super+N centrum sterowania ·
Super+Q zamknij okno · Super+1…0 pulpity · Super+Shift+1…0 przenieś okno · Super+L blokada · Super+/ wszystkie skróty

Licencje czcionek w `assets/fonts`: SIL OFL / Apache 2.0 (Google Fonts, Material Symbols, Nerd Fonts Symbols).

## Licencja

UI w `quickshell/` jest na licencji **GPL-3.0-or-later** (`quickshell/LICENSE`), bo korzysta z pluginu
caelestia-kde (GPL-3.0, © ladybug-me i współtwórcy Caelestii). To repo nie zawiera kodu Caelestii: installer
pobiera go z oryginalnego repozytorium.
