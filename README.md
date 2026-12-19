# hyprshell

Lekka powłoka pulpitu (pasek, launcher, powiadomienia, OSD, menu zasilania) dla
[Hyprlanda](https://hypr.land), napisana w QML na silniku
[Quickshell](https://quickshell.org). Instalator jest przygotowany pod **Ubuntu**.

![Zrzut ekranu hyprshell](docs/screenshot.png)
<!-- TODO: dodaj zrzut ekranu do docs/screenshot.png -->

## Funkcje

- **Pasek jako dynamiczna wyspa** (na każdym monitorze): pływająca pigułka u góry
  ekranu z obszarami roboczymi, tytułem okna, zegarem, mini-odtwarzaczem (MPRIS),
  trayem, głośnością (PipeWire), siecią (`nmcli`), baterią (UPower), DND i przyciskiem
  zasilania. Płynnie zmienia kształt w rozwinięty odtwarzacz, podgląd powiadomienia
  albo wskaźnik głośności/jasności.
- **Launcher aplikacji** z wyszukiwaniem (pliki `.desktop`).
- **Powiadomienia**: hyprshell *sam jest demonem powiadomień*
  (`org.freedesktop.Notifications`), z trybem DND.
- **OSD** głośności i jasności.
- **Menu zasilania**: blokada (`loginctl lock-session` / `hyprlock`), wylogowanie,
  uśpienie, restart, wyłączenie (`systemctl`).
- **Tapety** rysowane przez samą powłokę (bez `swww`/`hyprpaper`) z płynnym przejściem
  i **menedżerem tapet** (siatka miniatur, podgląd, filtr, losowanie).
- **IPC** – wszystko da się sterować z terminala i skrótów Hyprlanda.
- **Motywy kolorystyczne** przełączane razem z tapetą (panel „Wygląd”, `SUPER` + `T`):
  7 wbudowanych (Catppuccin Mocha/Latte, Tokyo Night, Gruvbox, Nord, Rosé Pine, Everforest),
  własne motywy w JSON, tryb **„Z tapety”** (paleta liczona z bieżącej tapety), płynne
  przejście kolorów i ramki okien Hyprlanda w kolorach motywu.

## Wymagania

| Ubuntu | Status | Uwagi |
|---|---|---|
| 24.04 LTS (noble) | ❌ nieobsługiwane | Qt 6.4.2 (Quickshell wymaga ≥ 6.6), brak pakietu `hyprland` |
| 24.10 (oracular) | ❌ nieobsługiwane | EOL; `wayland-protocols` 1.36 (wymagane ≥ 1.41) |
| 25.04 (plucky) | ⚠️ działa, EOL | Qt 6.8, Hyprland 0.41.2 z repo, brak `hyprlock` |
| 25.10 (questing) | ⚠️ działa, EOL | Qt 6.9, Hyprland 0.41.2 z repo, brak `hyprlock` |
| **26.04 LTS (resolute)** | ✅ zalecane | Qt 6.10, Hyprland 0.53, `hyprlock` w repo; Quickshell budowany ze źródeł |
| 26.10 (stonking) | ✅ | `quickshell` dostępny w apt (0.3.0) – instalator używa pakietu |

Inne dystrybucje: instalator odmówi działania (pochodne Debiana/Ubuntu – tylko z `--force`).
Możesz jednak zainstalować Quickshell samodzielnie i użyć `./install.sh --no-deps`.

Instalowane zależności (apt): moduły QML Qt 6 (`qml6-module-qtquick*`,
`qml6-module-qt5compat-graphicaleffects`, …), `qt6-wayland`, `pipewire`, `wireplumber`,
`upower`, `network-manager`, `brightnessctl`, `fonts-jetbrains-mono`, opcjonalnie
`hyprlock`, `hyprland` (gdy go brak, a jest w repo) oraz – przy budowie ze źródeł –
nagłówki Qt (w tym prywatne), `cmake`, `ninja-build`, `libcli11-dev`, `libpipewire-0.3-dev`,
`libpam0g-dev`, `libpolkit-agent-1-dev`, `libjemalloc-dev`, `libgbm-dev`, `libvulkan-dev` itd.
Dodatkowo do `~/.local/share/fonts` pobierany jest **JetBrainsMono Nerd Font** (ikony).

## Szybka instalacja

```bash
git clone https://github.com/maciejmleczko-ux/quickshell-hyprland.git
cd quickshell-hyprland
./install.sh --hypr-config
```

Skrypt nie może być uruchomiony jako root – sam poprosi o `sudo` przy apt i instalacji
Quickshell. Budowa Quickshell trwa zwykle kilka–kilkanaście minut.

Po instalacji zaloguj się ponownie do sesji Hyprland albo uruchom powłokę ręcznie:

```bash
qs -c hyprshell -n -d
```

### Co robi instalator

1. Sprawdza `/etc/os-release` (Ubuntu i wersja), wersję Qt i `wayland-protocols` w repo.
2. Instaluje zależności przez `apt` (z repozytorium *universe*).
3. Instaluje Quickshell: z apt, jeśli wydanie ma pakiet `quickshell`, w przeciwnym razie
   klonuje [quickshell](https://git.outfoxxed.me/quickshell/quickshell)
   (mirror: `github.com/quickshell-mirror/quickshell`) do `~/.cache/hyprshell/quickshell-src`,
   buduje (`cmake -GNinja -DCMAKE_BUILD_TYPE=RelWithDebInfo`) i instaluje do `/usr/local`.
   Pomija ten krok, jeśli `qs` już jest (chyba że `--rebuild`).
4. Kopiuje `config/` do `~/.config/quickshell/hyprshell` (istniejący katalog trafia do kopii
   `…hyprshell.bak-RRRRMMDD-GGMMSS`).
5. Kopiuje `hypr/hyprshell.conf` i `hypr/hyprshell.lua` do `~/.config/hypr/`.
6. Z `--hypr-config` dopisuje dołączenie do Twojej konfiguracji Hyprlanda (z kopią zapasową).
7. Tworzy `~/Pictures/Wallpapers` i, jeśli katalog jest pusty, kopiuje do niego domyślne tapety;
   ostrzega, gdy działa (lub jest w autostarcie) `hyprpaper`/`swww`/`swaybg`.

Skrypt jest idempotentny – można go uruchamiać wielokrotnie (np. po `git pull`).

## Opcje `install.sh`

| Opcja | Opis |
|---|---|
| `--help` | Pomoc |
| `--no-deps` | Tylko kopiuje konfigurację (bez apt, budowania i czcionek) |
| `--no-build` | Nie instaluje/nie buduje Quickshell (zależności runtime nadal z apt) |
| `--rebuild` | Buduje Quickshell ponownie, nawet jeśli `qs` istnieje |
| `--from-source` | Buduje ze źródeł nawet tam, gdzie Ubuntu ma pakiet `quickshell` |
| `--quickshell-ref <tag\|gałąź>` | Wersja Quickshell (domyślnie `v0.3.2`; `latest` = najnowszy tag) |
| `--hypr-config` | Dopisuje `source = …/hyprshell.conf` do `hyprland.conf` lub `require("hyprshell")` do `hyprland.lua` |
| `--no-fonts` | Nie pobiera JetBrainsMono Nerd Font |
| `--yes`, `-y` | Tryb nieinteraktywny |
| `--force` | Pozwala na nieobsługiwaną dystrybucję/wersję |

Zmienne środowiskowe: `HYPRSHELL_QS_REPO` (repo Quickshell), `HYPRSHELL_PREFIX`
(domyślnie `/usr/local`), `HYPRSHELL_JOBS` (wątki kompilacji – zmniejsz przy małej ilości RAM).

## Integracja z Hyprlandem

Hyprland od wersji 0.55 domyślnie używa konfiguracji w **Lua** (`hyprland.lua`);
starsze wersje (np. 0.41 i 0.53 z Ubuntu 25.x/26.04) – `hyprland.conf`. Repo zawiera oba warianty:

- `hyprland.conf` → dodaj `source = ~/.config/hypr/hyprshell.conf`
- `hyprland.lua` → dodaj `require("hyprshell")`

Pliki `hyprshell.conf`/`.lua` są nadpisywane przy reinstalacji – własne skróty trzymaj
w głównym pliku konfiguracji. Jeśli w Twoim configu uruchamiasz `waybar`, `mako`, `dunst`
lub `swaync`, usuń je – hyprshell zastępuje pasek i demona powiadomień.

## Skróty klawiszowe

| Skrót | Akcja |
|---|---|
| `SUPER` + `D` / `SUPER` + `SPACE` | Launcher aplikacji |
| `SUPER` + `Escape` | Menu zasilania |
| `SUPER` + `SHIFT` + `N` | Tryb „nie przeszkadzać” |
| `SUPER` + `T` | Panel „Wygląd” – karta **Motywy** |
| `SUPER` + `SHIFT` + `T` | Następny motyw (kolory + tapeta) |
| `SUPER` + `W` | Panel „Wygląd” – karta **Tapety** (menedżer tapet) |
| `SUPER` + `SHIFT` + `W` | Losowa tapeta |
| `XF86AudioRaiseVolume` / `LowerVolume` | Głośność +/− (z OSD) |
| `XF86AudioMute` | Wycisz |
| `XF86MonBrightnessUp` / `Down` | Jasność +/− (z OSD) |

Klawisze multimedialne działają też przy zablokowanym ekranie.

## Dostosowywanie

Czcionki i rozmiary są w jednym pliku:

```
~/.config/quickshell/hyprshell/common/Theme.qml
```

Kolory pochodzą z aktywnego motywu – zamiast edytować `Theme.qml` dodaj własny motyw
(zob. [Motywy](#motywy)). Np. zmiana czcionki: `readonly property string font: "JetBrainsMono Nerd Font"`.
Quickshell przeładowuje konfigurację automatycznie po zapisaniu pliku.
Uwaga: ponowne `./install.sh` zrobi kopię zapasową Twojej zmodyfikowanej konfiguracji
i wgra wersję z repo – najlepiej edytuj `config/` w sklonowanym repo i instaluj ponownie.

## Tapety

hyprshell sam rysuje tapetę na warstwie tła (osobno na każdym monitorze, z płynnym
przejściem przy zmianie) – **nie potrzebujesz `swww`, `hyprpaper` ani `swaybg`**.
Jeśli któryś z nich startuje z Twojej konfiguracji Hyprlanda (`exec-once = hyprpaper`,
`swww-daemon`, …), usuń go, inaczej zobaczysz dwie tapety naraz (instalator ostrzega,
gdy wykryje taki program).

- **Gdzie trzymać tapety**: `~/Pictures/Wallpapers` (także podkatalogi, do 3 poziomów).
  Obsługiwane formaty: `.jpg`, `.jpeg`, `.png`, `.webp`, `.bmp`. Instalator tworzy ten
  katalog i – jeśli jest pusty – kopiuje do niego dołączone tapety (po jednej na motyw).
- **Menedżer tapet**: `SUPER` + `W` (karta „Tapety” panelu „Wygląd”). Strzałki/`Tab` – wybór, `Enter` – ustaw i zamknij,
  kliknięcie – ustaw, dwuklik – ustaw i zamknij, `R` – losowa, `/` (lub po prostu pisanie) –
  filtr po nazwie pliku, `Esc` – wyczyść filtr / zamknij. Tło za oknem pokazuje podgląd
  zaznaczonej tapety. Nowe pliki są wykrywane przy każdym otwarciu menedżera.
  W trybie motywu zmiana tapety nie zmienia kolorów; w trybie „Z tapety” kolory
  przeliczają się przy każdej zmianie tapety (zob. [Motywy](#motywy)).
- **Losowa tapeta**: `SUPER` + `SHIFT` + `W`.
- **Stan** (wybrana tapeta) zapisywany jest w `~/.local/state/hyprshell/wallpaper.json`
  i przywracany po restarcie. Gdy plik tapety zniknie, używana jest tapeta domyślna
  (`config/assets/wallpapers/hyprshell-aurora.jpg`).
- **Inny katalog** (np. polskie `~/Obrazy/Tapety`): dopisz w `wallpaper.json` klucz
  `"directory"`, np. `{"path": "", "directory": "~/Obrazy/Tapety"}`, albo zmień
  `defaultDir` w `services/Wallpaper.qml`.

Sterowanie z terminala (np. do skryptów albo `cron`/`systemd --user` timera zmieniającego
tapetę co godzinę):

```bash
qs -c hyprshell ipc call wallpaper set ~/Pictures/Wallpapers/las.png   # pełna ścieżka
qs -c hyprshell ipc call wallpaper set las.png                         # nazwa w katalogu tapet
qs -c hyprshell ipc call wallpaper next        # następna (alfabetycznie)
qs -c hyprshell ipc call wallpaper previous    # poprzednia
qs -c hyprshell ipc call wallpaper random      # losowa
qs -c hyprshell ipc call wallpaper get         # wypisuje ścieżkę bieżącej tapety
qs -c hyprshell ipc call wallpaper rescan      # ponowne skanowanie katalogu
qs -c hyprshell ipc call wallpaper togglePicker
```

## Motywy

Motyw to paleta kolorów **razem z dobraną do niej tapetą**. Wybór motywu w panelu
„Wygląd” zmienia kolory całej powłoki (z płynnym przejściem ~0,4 s), ustawia jego tapetę
i kolory ramek okien Hyprlanda.

**Wbudowane motywy** (każdy z własną, oryginalną tapetą):

| id | Nazwa | Typ | Tapeta |
|---|---|---|---|
| `catppuccin-mocha` | Catppuccin Mocha (domyślny) | ciemny | `hyprshell-aurora.jpg` |
| `catppuccin-latte` | Catppuccin Latte | jasny | `hyprshell-latte.jpg` |
| `tokyo-night` | Tokyo Night | ciemny | `hyprshell-tokyo-night.jpg` |
| `gruvbox-dark` | Gruvbox Dark | ciemny | `hyprshell-gruvbox.jpg` |
| `nord` | Nord | ciemny | `hyprshell-nord.jpg` |
| `rose-pine` | Rosé Pine | ciemny | `hyprshell-rose-pine.jpg` |
| `everforest` | Everforest | ciemny | `hyprshell-everforest.jpg` |

**Panel „Wygląd”** – `SUPER` + `T` otwiera kartę *Motywy*, `SUPER` + `W` kartę *Tapety*.
Każda karta motywu pokazuje miniaturę tapety, podgląd okna i 5 próbek kolorów; aktywny
motyw jest wyróżniony. Klawisze: `1` / `2` lub `Ctrl` + `Tab` – przełączanie kart,
strzałki/`Tab` – wybór, `Enter` – zastosuj i zamknij, `Shift` + `Enter` (lub
`Shift` + klik) – **tylko kolory**, bez zmiany tapety, klik – zastosuj, dwuklik – zastosuj
i zamknij, pisanie lub `/` – szukaj, `Esc` – zamknij. `SUPER` + `SHIFT` + `T` – następny motyw.

**Tryb „Z tapety”** (pierwsza karta): paleta jest wyliczana z bieżącej tapety
(`ColorQuantizer` z Quickshell – 16 dominujących kolorów). Jasność tapety decyduje o motywie
ciemnym/jasnym, najbardziej nasycony kolor zostaje akcentem, a jasność tekstu i akcentów
jest korygowana tak, by zachować czytelny kontrast (WCAG ≥ 4,5:1, tekst ≥ 9:1). W tym trybie
każda zmiana tapety (ręczna, `next`, `random`, z terminala) od razu przelicza kolory.

**Własny motyw** – utwórz plik JSON w `~/.config/hyprshell/themes/` (katalog nie jest
nadpisywany przy reinstalacji). Motyw pojawi się w panelu przy następnym otwarciu
(albo po `qs -c hyprshell ipc call theme reload`); zmiany w zapisanym pliku aktywnego
motywu są stosowane od razu. Ten sam `id` co motyw wbudowany – nadpisuje go.

```json
{
    "id": "moj-motyw",
    "name": "Mój motyw",
    "dark": true,
    "order": 100,
    "wallpaper": "~/Pictures/Wallpapers/las.jpg",
    "colors": {
        "bg": "#1b1d23",
        "bgAlt": "#15171c",
        "surface": "#2a2d36",
        "surfaceHi": "#3a3e4a",
        "fg": "#e2e4ea",
        "fgDim": "#a3a8b5",
        "accent": "#e8a87c",
        "accentAlt": "#c38fff",
        "good": "#9bd88f",
        "warn": "#f1cf7a",
        "bad": "#f0828f",
        "islandBg": "#000000"
    }
}
```

- `bg`, `fg`, `accent` są wymagane; brakujące kolory biorą wartość z Catppuccin Mocha.
- `bgAlt` – tło ciemniejsze/pod spodem, `surface`/`surfaceHi` – przyciski, pola, obramowania,
  `fgDim` – tekst drugorzędny, `good`/`warn`/`bad` – statusy (bateria, błędy…),
  `islandBg` – tło Dynamic Island (w jasnych motywach daj jasny kolor, bo tekst ma kolor `fg`),
  opcjonalnie `scrim` – kolor przyciemnienia za nakładkami.
- `wallpaper` – ścieżka bezwzględna, z `~/` albo względna wobec pliku JSON; może być pusta
  (motyw zmienia wtedy tylko kolory). `order` – kolejność w panelu (wbudowane: 10–70).

**Ramki okien**: przy każdej zmianie motywu hyprshell wykonuje
`hyprctl keyword general:col.active_border "rgba(<accent>ff) rgba(<accentAlt>ff) 45deg"` oraz
`general:col.inactive_border "rgba(<surfaceHi>aa)"` (także po `hyprctl reload`). W Hyprlandzie
0.55+ z konfiguracją **Lua** synchronizacja jest pomijana – ustaw kolory ramek w
`hyprland.lua`. Wyłączenie: `syncHyprBorders: false` w `services/ThemeService.qml`.

**Stan** (motyw, tryb i ostatnia paleta) zapisywany jest w
`~/.local/state/hyprshell/theme.json`, więc po restarcie powłoka od razu startuje we
właściwych kolorach.

```bash
qs -c hyprshell ipc call theme set tokyo-night   # motyw + jego tapeta
qs -c hyprshell ipc call theme next              # następny / poprzedni motyw
qs -c hyprshell ipc call theme previous
qs -c hyprshell ipc call theme fromWallpaper     # tryb „Z tapety” (także: theme set wallpaper)
qs -c hyprshell ipc call theme list              # id dostępnych motywów
qs -c hyprshell ipc call theme get               # id aktywnego motywu albo "wallpaper"
qs -c hyprshell ipc call theme reload            # ponowne wczytanie plików motywów
qs -c hyprshell ipc call theme togglePicker      # panel „Wygląd” – karta Motywy
```

## IPC

```bash
qs -c hyprshell ipc call shell toggleLauncher
qs -c hyprshell ipc call shell togglePowerMenu
qs -c hyprshell ipc call shell toggleDnd
qs -c hyprshell ipc call shell closeAll

qs -c hyprshell ipc call media volumeUp
qs -c hyprshell ipc call media volumeDown
qs -c hyprshell ipc call media toggleMute
qs -c hyprshell ipc call media brightnessUp
qs -c hyprshell ipc call media brightnessDown

qs -c hyprshell ipc call wallpaper togglePicker
qs -c hyprshell ipc call wallpaper set ~/Pictures/Wallpapers/góry.jpg
qs -c hyprshell ipc call wallpaper next
qs -c hyprshell ipc call wallpaper previous
qs -c hyprshell ipc call wallpaper random
qs -c hyprshell ipc call wallpaper get

qs -c hyprshell ipc call theme togglePicker
qs -c hyprshell ipc call theme set nord
qs -c hyprshell ipc call theme next
qs -c hyprshell ipc call theme previous
qs -c hyprshell ipc call theme fromWallpaper
qs -c hyprshell ipc call theme list
qs -c hyprshell ipc call theme get

qs -c hyprshell ipc show      # lista dostępnych celów i funkcji
```

## Odinstalowanie

```bash
./uninstall.sh                      # usuwa konfigurację (pyta) i dołączenie z hyprland.conf/.lua
./uninstall.sh --purge-quickshell   # dodatkowo usuwa Quickshell zbudowany przez install.sh
```

| Opcja | Opis |
|---|---|
| `--purge-quickshell` | Usuwa pliki Quickshell wg manifestu CMake (`~/.local/state/hyprshell/`) lub pakiet apt `quickshell` |
| `--keep-hypr` | Nie zmienia `~/.config/hypr` |
| `--yes`, `-y` | Bez pytań |

Zależności apt nie są usuwane.

## Rozwiązywanie problemów

- **Logi**: `qs log -c hyprshell` (lub uruchom `qs -c hyprshell` w terminalu).
- **Restart powłoki**: `qs kill -c hyprshell; qs -c hyprshell -n -d`.
- **Brak ikon / kwadraciki w pasku**: sprawdź `fc-list | grep -i "JetBrainsMono Nerd"`;
  w razie potrzeby `fc-cache -f` lub ponów instalację bez `--no-fonts`.
- **Powiadomienia nie pojawiają się**: inny demon zajął D-Bus. Sprawdź
  `pgrep -a 'mako|dunst|swaync'`, zatrzymaj go i usuń z autostartu
  (`sudo apt remove mako-notifier dunst`, jeśli są aktywowane przez D-Bus).
- **Jasność nie działa**: `brightnessctl` musi mieć dostęp do podświetlenia – sprawdź
  `brightnessctl set 5%+`; ewentualnie `sudo usermod -aG video $USER` i zaloguj się ponownie.
- **Dwie tapety / tapeta nie zmienia się**: działa `hyprpaper`, `swww-daemon` lub `swaybg`
  (`pgrep -a 'hyprpaper|swww|swaybg'`) – zatrzymaj go i usuń z autostartu Hyprlanda.
- **Sieć**: moduł korzysta z NetworkManagera (`nmcli`). Na systemach z samym
  `systemd-networkd` (np. serwerowe Ubuntu) wskaźnik nie pokaże danych.
- **Blokada ekranu**: menu wywołuje `loginctl lock-session`, a gdy to nie zadziała –
  `hyprlock`. Na Ubuntu 25.x `hyprlock` nie jest w repo – skonfiguruj `hypridle`/inny locker.
- **Błąd budowy „Qt … version 6.x”**: Twoje Ubuntu ma za stare Qt – patrz tabela wymagań.
- **Crash po aktualizacji Qt** (`apt upgrade`): Quickshell używa prywatnego API Qt i
  musi być przebudowany po każdej zmianie wersji Qt: `./install.sh --rebuild`.
- **Mało RAM podczas kompilacji**: `HYPRSHELL_JOBS=2 ./install.sh --rebuild`.

## Licencja

[MIT](LICENSE) © Maciej
