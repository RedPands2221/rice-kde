# rice-kde — DarkShadow's Shell na KDE Plasma

Własny pulpit (pasek, widżety, dashboard, ustawienia, ekran blokady, tapety) zbudowany w Quickshell,
przeniesiony z Hyprlanda na **KDE Plasma (KWin, Wayland)**. Dla Arch Linux / CachyOS.

## Instalacja

W sesji **Plasma (Wayland)** otwórz terminal i wklej:

```bash
git clone https://github.com/RedPands2221/rice-kde && cd rice-kde && bash install.sh
```

Installer:
1. doinstaluje brakujące pakiety (pacman, a z AUR przez paru/yay),
2. zrobi kopię Twoich ustawień KDE,
3. pobierze tapety (~290 MB) do `~/Pictures/Wallpapers`,
4. **pokaże nowy shell na próbę**. Jeśli działa, wpisz `TAK`. Jeśli nie odpowiesz w 90 s, wraca zwykła Plasma.

Dopiero po `TAK` panel Plasmy zostaje wyłączony. Pakiety KDE **nie są usuwane**.

## Powrót do zwykłej Plasmy

```bash
rice-kde-restore            # panel Plasmy wraca, nowy shell wyłączony
rice-kde-restore --configs  # dodatkowo przywraca ustawienia KDE z kopii
```

## Różnice względem wersji na Hyprland

- Alt+Tab to przełącznik okien KWin (przełącznik shella wymaga Hyprlanda).
- Zrzuty ekranu i nagrywanie robi Spectacle (Print, Shift+Print, Super+Shift+R).
- Brak odstępów między oknami (gaps) i kafelkowania: KWin układa okna po swojemu.
- „Auto-hide widgets” nie ukrywa widżetów, gdy są otwarte okna.
- Pole „okno z oknami” na workspace'ach pokazuje tylko bieżący pulpit.

## Skróty

Super+R launcher · Super+Return terminal · Super+U ustawienia · Super+W tapety · Super+N centrum sterowania ·
Super+Q zamknij okno · Super+1…0 pulpity · Super+Shift+1…0 przenieś okno · Super+L blokada · Super+/ wszystkie skróty

Licencje czcionek w `assets/fonts`: SIL OFL / Apache 2.0 (Google Fonts, Material Symbols, Nerd Fonts Symbols).
