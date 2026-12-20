# hyprshell

Lekka powłoka pulpitu (pasek, launcher, powiadomienia, OSD, menu zasilania) dla
[Hyprlanda](https://hypr.land), napisana w QML na silniku
[Quickshell](https://quickshell.org). Instalator jest przygotowany pod **Ubuntu**.

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh)
```

Jedno polecenie uruchamia interaktywny instalator w terminalu – szczegóły w [Instalacja](#instalacja).

![Pulpit](docs/1-pulpit-2560x1440.jpg)

_Makieta wygenerowana z podglądu w przeglądarce; więcej w [docs/](docs/)._

## Funkcje

- **Pasek z dynamiczną wyspą** (na każdym monitorze) w dwóch stylach
  (`barStyle` w [settings.json](#ustawienia-settingsjson)): **wyspa** (domyślny) – cały
  pasek to pływająca, morfująca pigułka (Dynamic Island), albo **płaski** – pasek od
  krawędzi do krawędzi, którego środek (zegar, minutnik, pogoda) jest wyspą. U góry albo u dołu ekranu
  (`barPosition`). Obszary robocze, ikony otwartych aplikacji (jak w Waybarze), tytuł okna, mini-odtwarzacz (MPRIS), tray, układ
  klawiatury, Bluetooth, głośność (PipeWire), sieć (`nmcli`), bateria (UPower), DND
  i zasilanie. Wyspa płynnie zmienia kształt w rozwinięty odtwarzacz, kartę pogody,
  podgląd powiadomienia albo wskaźnik głośności/jasności.
- **Pogoda** na pasku i w karcie na wyspie (Open-Meteo, bez klucza API, zob. [Pogoda](#pogoda)).
- **Panel boczny** z narzędziami: minutnik, stoper, Pomodoro, notatki, kalendarz,
  monitor systemu (zob. [Panel boczny](#panel-boczny)).
- **Widżety pulpitu**: zegar analogowy i kalendarz kontrybucji GitHub, przeciągane myszą
  (zob. [Widżety pulpitu](#widżety-pulpitu)).
- **Panel multimediów**: winyl z okładką, pasek przewijania, korektor (cava) i
  zsynchronizowane teksty piosenek (zob. [Panel multimediów](#panel-multimediów)).
- **Aplikacje na pasku** obok kropek obszarów roboczych – oryginalne ikony otwartych okien
  bieżącego obszaru (albo monitora / wszystkich), podświetlona aktywna aplikacja, licznik
  okien, menu pod prawym przyciskiem (zob. [Aplikacje na pasku](#aplikacje-na-pasku)).
- **Dock** (domyślnie wyłączony) z przypiętymi i uruchomionymi aplikacjami, z autoukrywaniem
  (zob. [Dock](#dock)).
- **Launcher aplikacji** z wyszukiwaniem (pliki `.desktop`), ikonami aplikacji
  (oryginalne ikony aplikacji, zapasowo kafelek z inicjałem) i kategorią.
- **Powiadomienia**: hyprshell *sam jest demonem powiadomień*
  (`org.freedesktop.Notifications`), z trybem DND.
- **OSD** głośności i jasności.
- **Menu zasilania**: blokada (`loginctl lock-session` / `hyprlock`), wylogowanie,
  uśpienie, restart, wyłączenie (`systemctl`).
- **Tapety** rysowane przez samą powłokę (bez `swww`/`hyprpaper`) z płynnym przejściem
  i **karuzelą tapet** (podgląd na żywo, siatka, filtr kolorów, ostatnio używane,
  wyszukiwanie, pokaz slajdów – zob. [Tapety](#tapety)).
- **Szkło i animacje w stylu Apple**: launcher, panel „Wygląd”, menu zasilania i ściąga
  wyrastają z wyspy i chowają się z powrotem do niej (sprężyny, przerywalne w połowie),
  półprzezroczyste panele z rozmyciem tła, czcionka Inter (zob. [Wygląd i animacje](#wygląd-i-animacje)).
- **Panel ustawień** (`SUPER` + `,`): skala interfejsu i osobno czcionek, wybór czcionek,
  zaokrąglenie rogów okien Hyprlanda, motyw oraz opcje paska (także aplikacji na pasku), docka, widżetów i pogody –
  zmiany działają od razu (zob. [Panel ustawień](#panel-ustawień)).
- **IPC** – wszystko da się sterować z terminala i skrótów Hyprlanda.
- **Skróty klawiszowe do wszystkiego** + ściąga w powłoce (`SUPER` + `/` lub `SUPER` + `F1`).
- **Motywy kolorystyczne** przełączane razem z tapetą (panel „Wygląd”, `SUPER` + `T`):
  14 wbudowanych (Catppuccin Mocha/Macchiato/Latte, Tokyo Night, Gruvbox Dark/Light, Nord, Rosé Pine,
  Everforest, Dracula, Kanagawa, One Dark, Solarized Dark, Ayu Mirage),
  własne motywy w JSON, tryb **„Z tapety”** (paleta liczona z bieżącej tapety), płynne
  przejście kolorów i ramki okien Hyprlanda w kolorach motywu.
- **Każdy monitor i każda rozdzielczość**: monitory pionowe, ultrawide, małe ekrany i HiDPI.
  Wyspa ma progi szerokości (pełny → średni → kompaktowy → minimalny), panele otwierają
  się na aktywnym monitorze i dopasowują do jego rozmiaru (zob.
  [Monitory pionowe i rozdzielczości](#monitory-pionowe-i-rozdzielczości)).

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
`qml6-module-qtquick-effects`, `qml6-module-qt5compat-graphicaleffects`, …), `qt6-wayland`,
`qml6-module-qtquick-shapes`, `pipewire`, `wireplumber`, `upower`, `network-manager`,
`brightnessctl`, `bluez` (Bluetooth), `libnotify-bin` (`notify-send` – minutniki),
`sound-theme-freedesktop` (dźwięk minutnika), `cava` (korektor), czcionki
`fonts-inter` (tekst interfejsu) i `fonts-jetbrains-mono`, motywy ikon
(`papirus-icon-theme`, `adwaita-icon-theme`, `hicolor-icon-theme`), opcjonalnie
`pipewire-bin` (`pw-play`), `zenity` (okno wyboru pliku `.lrc`), `hyprlock`, `hyprland` (gdy go brak, a jest w repo) oraz – przy budowie ze źródeł –
nagłówki Qt (w tym prywatne), `cmake`, `ninja-build`, `libcli11-dev`, `libpipewire-0.3-dev`,
`libpam0g-dev`, `libpolkit-agent-1-dev`, `libjemalloc-dev`, `libgbm-dev`, `libvulkan-dev` itd.
Dodatkowo do `~/.local/share/fonts` pobierany jest **JetBrainsMono Nerd Font** (ikony).

## Instalacja

### Jednym poleceniem (zalecane)

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh)
```

Polecenie pobiera [`bootstrap.sh`](bootstrap.sh), który:

1. sprawdza, czy jest `git` (jeśli nie – proponuje `sudo apt install git`),
2. klonuje repozytorium (płytko, `--depth 1`) do `~/.local/share/hyprshell/src`
   albo aktualizuje istniejącą kopię,
3. uruchamia **interaktywny instalator (TUI)** – czysty bash, bez dodatkowych pakietów.

![Instalator TUI](docs/tui.jpg)

W TUI wybierasz w menu **Zainstaluj / Zaktualizuj / Odinstaluj**, potem:

- **Co zainstalować?** – zależności (apt), Quickshell (pakiet lub build ze źródeł), czcionki,
  konfigurację powłoki, domyślne tapety i dołączenie do `hyprland.conf` / `hyprland.lua`;
- **Opcje** – źródło Quickshell (auto / zawsze ze źródeł), styl paska (wyspa / płaski) i motyw
  startowy (14 motywów z podglądem palety);
- **Podsumowanie** – lista kroków i dokładne polecenie `install.sh`, które zostanie uruchomione;
- **instalacja** z paskiem postępu i podglądem logu (`~/.cache/hyprshell/install.log`); hasło
  `sudo` podajesz raz, na początku.

Klawisze: `↑↓` / `j k` – ruch, `spacja` – zaznacz, `a` – wszystko, `←→` / `Tab` – kolumna lub
przycisk, `Enter` – dalej, `Esc` – wstecz, `q` – wyjście. TUI wymaga terminala co najmniej
80×24, szanuje `NO_COLOR`, a przy `TERM=dumb` przechodzi na zwykłe pytania.

Bez TUI (np. w skrypcie) – opcje po `--` trafiają prosto do `install.sh`:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh) -- --yes --hypr-config
```

Działa też `curl -fsSL …/bootstrap.sh | bash` (klawisze są wtedy czytane z `/dev/tty`).
Zmienne: `HYPRSHELL_REF` (gałąź/tag, domyślnie `main`), `HYPRSHELL_DIR` (katalog na źródła).
Chcesz najpierw zobaczyć, co się stanie? `HYPRSHELL_TUI_DEMO=1` przed `bash` uruchamia TUI
w trybie symulacji (`install.sh --dry-run`) – nic nie zostanie zmienione.

### Ręcznie (git clone)

```bash
git clone https://github.com/maciejmleczko-ux/quickshell-hyprland.git
cd quickshell-hyprland
./install.sh                 # bez opcji: interaktywny instalator (TUI)
./install.sh --hypr-config   # z opcjami: klasyczny, skryptowalny instalator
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

### Drzewo plików po instalacji

Instalator zawsze kopiuje **oba** pliki integracji (`hyprshell.conf` i `hyprshell.lua`),
a Hyprland używa tego, który pasuje do Twojej konfiguracji:

- **Hyprland ≤ 0.54 (hyprlang, `hyprland.conf`)**: działa `hyprshell.conf`, dołączony linią
  `source = ~/.config/hypr/hyprshell.conf`.
- **Hyprland 0.55+ (Lua, `hyprland.lua`)**: działa `hyprshell.lua`, dołączony linią
  `require("hyprshell")`.

```text
~/.config/
├── hypr/
│   ├── hyprland.conf            # Twoja konfiguracja (hyprlang) – z --hypr-config dopisane:
│   │                            #   source = ~/.config/hypr/hyprshell.conf   (+ kopia .bak-DATA)
│   ├── hyprland.lua             # …albo Twoja konfiguracja Lua (0.55+) – dopisane:
│   │                            #   require("hyprshell")                     (+ kopia .bak-DATA)
│   ├── hyprshell.conf           # skróty, autostart `qs -c hyprshell`, rozmycie warstw (hyprlang)
│   ├── hyprshell.lua            # to samo dla konfiguracji Lua
│   └── hyprshell-settings.lua   # tylko Lua: generowany przez panel Ustawień (zaokrąglenie okien)
├── quickshell/
│   └── hyprshell/               # sama powłoka (kopia config/ z repo)
│       ├── shell.qml            #   punkt wejścia: qs -c hyprshell
│       ├── common/              #   Theme.qml (kolory, czcionki, skala), ShellState.qml
│       ├── services/            #   Settings, ThemeService, Wallpaper, Media, Weather, …
│       ├── modules/             #   island, launcher, settings, wallpaper, sidebar, media, …
│       ├── themes/              #   14 wbudowanych motywów (*.json)
│       └── assets/wallpapers/   #   tapety dobrane do motywów
└── hyprshell/
    ├── settings.json            # ustawienia (panel Ustawień, SUPER+,)
    └── themes/                  # (opcjonalnie) Twoje własne motywy *.json

~/.local/state/hyprshell/
├── theme.json                   # wybrany motyw i tryb („Z tapety”)
├── wallpaper.json               # bieżąca tapeta, ostatnie, pokaz slajdów
├── notes.json                   # notatki z panelu bocznego
├── timers.json                  # minutnik / stoper / Pomodoro
└── github-<user>-<rok>.json     # pamięć podręczna widżetu GitHub

~/.cache/hyprshell/
├── install.log                  # log instalatora (TUI); poprzedni: install.log.1
├── wallpaper-colors.json        # kolory tapet (filtr kolorów w karuzeli)
└── quickshell-src/              # źródła Quickshell, gdy jest budowany ze źródeł

~/.local/share/
├── hyprshell/src/               # repo pobrane przez bootstrap.sh (instalacja jednym poleceniem)
└── fonts/JetBrainsMonoNerd/     # JetBrainsMono Nerd Font (ikony paska)

~/Pictures/Wallpapers/           # domyślne tapety (kopiowane tylko do pustego katalogu)

/usr/local/bin/qs                # Quickshell zbudowany ze źródeł (z pakietu apt: /usr/bin/qs)
```

Pliki w `~/.config/quickshell/hyprshell`, `hyprshell.conf` i `hyprshell.lua` są nadpisywane
przy każdej instalacji/aktualizacji (stara wersja powłoki trafia do kopii `.bak-DATA`).
Własne zmiany trzymaj w `hyprland.conf` / `hyprland.lua`, `settings.json` i
`~/.config/hyprshell/themes/`.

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
| `--no-apt` | Pomija apt i instalację Quickshell (czcionki i konfiguracja – tak) |
| `--no-config` | Nie kopiuje konfiguracji powłoki ani `hyprshell.conf`/`.lua` |
| `--no-wallpapers` | Nie kopiuje domyślnych tapet do `~/Pictures/Wallpapers` |
| `--bar-style island\|flat` | Styl paska na start (zapisywany w `settings.json`, scalany z istniejącym) |
| `--theme <id>` | Motyw startowy, np. `tokyo-night` (lista: `config/themes/*.json`) |
| `--log <plik>` | Dopisuje całe wyjście instalatora do pliku |
| `--dry-run` | Symulacja: pokazuje kroki, niczego nie zmienia (też `HYPRSHELL_DRY_RUN=1`) |
| `--yes`, `-y` | Tryb nieinteraktywny |
| `--force` | Pozwala na nieobsługiwaną dystrybucję/wersję |
| `--tui` / `--no-tui` | Wymusza / wyłącza interaktywny instalator (bez opcji TUI startuje samo w terminalu) |

Zmienne środowiskowe: `HYPRSHELL_QS_REPO` (repo Quickshell), `HYPRSHELL_PREFIX`
(domyślnie `/usr/local`), `HYPRSHELL_JOBS` (wątki kompilacji – zmniejsz przy małej ilości RAM).

## Integracja z Hyprlandem

Hyprland od wersji 0.55 domyślnie używa konfiguracji w **Lua** (`hyprland.lua`);
starsze wersje (np. 0.41 i 0.53 z Ubuntu 25.x/26.04) – `hyprland.conf`. Repo zawiera oba warianty:

- `hyprland.conf` → dodaj `source = ~/.config/hypr/hyprshell.conf`
- `hyprland.lua` → dodaj `require("hyprshell")`

Oprócz skrótów pliki zawierają regułę warstw, która włącza rozmycie pod szklanymi panelami
(zob. [Wygląd i animacje](#wygląd-i-animacje)). `hyprshell.lua` na końcu wczytuje jeszcze
(jeśli istnieje) generowany przez panel ustawień `~/.config/hypr/hyprshell-settings.lua`
(zaokrąglenie rogów okien, zob. [Panel ustawień](#panel-ustawień)). `hyprshell.conf` używa składni reguł
Hyprlanda 0.53+; instalator sam podmienia ją na starą składnię, gdy wykryje Hyprlanda < 0.53.

Pliki `hyprshell.conf`/`.lua` są nadpisywane przy reinstalacji – własne skróty trzymaj
w głównym pliku konfiguracji. Jeśli w Twoim configu uruchamiasz `waybar`, `mako`, `dunst`
lub `swaync`, usuń je – hyprshell zastępuje pasek i demona powiadomień.

## Skróty klawiszowe

Wszystkie funkcje powłoki mają skrót. **`SUPER` + `/`** (albo `SUPER` + `F1`) pokazuje
ściągę z tą samą listą (z wyszukiwarką; `Esc` zamyka). Skróty są zdefiniowane w
`hypr/hyprshell.conf` i `hypr/hyprshell.lua` (oba pliki mają identyczny zestaw), a ściąga
w `config/modules/cheatsheet/Cheatsheet.qml` – zmieniając skrót, popraw wszystkie trzy.

**Aplikacje**

| Skrót | Akcja |
|---|---|
| `SUPER` + `D` / `SUPER` + `SPACE` | Launcher aplikacji |

**Wygląd**

| Skrót | Akcja |
|---|---|
| `SUPER` + `T` | Panel „Wygląd” – karta **Motywy** |
| `SUPER` + `SHIFT` + `T` | Następny motyw (kolory + tapeta) |
| `SUPER` + `CTRL` + `T` | Poprzedni motyw |
| `SUPER` + `ALT` + `T` | Motyw z bieżącej tapety (tryb „Z tapety”) |
| `SUPER` + `W` | Panel „Wygląd” – karta **Tapety** (menedżer tapet) |
| `SUPER` + `SHIFT` + `W` | Losowa tapeta |
| `SUPER` + `CTRL` + `W` | Następna tapeta |
| `SUPER` + `CTRL` + `SHIFT` + `W` | Poprzednia tapeta |
| `SUPER` + `CTRL` + `ALT` + `W` | Pokaz slajdów tapet – włącz / wyłącz |

**Powiadomienia**

| Skrót | Akcja |
|---|---|
| `SUPER` + `N` | Zamknij najnowsze powiadomienie |
| `SUPER` + `ALT` + `N` | Wykonaj domyślną akcję najnowszego powiadomienia |
| `SUPER` + `CTRL` + `N` | Wyczyść wszystkie powiadomienia |
| `SUPER` + `SHIFT` + `N` | Tryb „nie przeszkadzać” (DND) |

**Multimedia** (odtwarzacz MPRIS, PipeWire, podświetlenie)

| Skrót | Akcja |
|---|---|
| `XF86AudioPlay` / `XF86AudioPause` / `SUPER` + `ALT` + `SPACE` | Odtwarzaj / pauza |
| `XF86AudioNext` / `SUPER` + `ALT` + `→` | Następny utwór |
| `XF86AudioPrev` / `SUPER` + `ALT` + `←` | Poprzedni utwór |
| `XF86AudioStop` | Zatrzymaj odtwarzanie |
| `XF86AudioRaiseVolume` / `SUPER` + `ALT` + `↑` | Głośniej (z podglądem na wyspie) |
| `XF86AudioLowerVolume` / `SUPER` + `ALT` + `↓` | Ciszej |
| `XF86AudioMute` / `SUPER` + `ALT` + `M` | Wycisz dźwięk |
| `XF86AudioMicMute` / `SUPER` + `ALT` + `SHIFT` + `M` | Wycisz mikrofon (domyślne źródło PipeWire) |
| `XF86MonBrightnessUp` / `SUPER` + `ALT` + `SHIFT` + `↑` | Jaśniej |
| `XF86MonBrightnessDown` / `SUPER` + `ALT` + `SHIFT` + `↓` | Ciemniej |
| `SUPER` + `O` | Panel multimediów |
| `SUPER` + `SHIFT` + `O` | Panel multimediów – karta „Tekst” |

Klawisze `XF86…` działają też przy zablokowanym ekranie; głośność i jasność powtarzają się
przy przytrzymaniu klawisza.

**Wyspa (pasek)**

| Skrót | Akcja |
|---|---|
| `SUPER` + `I` | Rozwiń / zwiń odtwarzacz na wyspie (monitor z fokusem) |
| `SUPER` + `SHIFT` + `B` | Ukryj / pokaż pasek (zwalnia miejsce; podglądy dalej się pojawiają) |
| `SUPER` + `ALT` + `W` | Karta pogody na wyspie |

**Narzędzia**

| Skrót | Akcja |
|---|---|
| `SUPER` + `A` | Panel boczny |
| `SUPER` + `SHIFT` + `A` | Panel boczny – notatki |
| `SUPER` + `CTRL` + `A` | Panel boczny – kalendarz |
| `SUPER` + `ALT` + `P` | Pomodoro: start / pauza |
| `SUPER` + `ALT` + `S` | Stoper: start / pauza |
| `SUPER` + `CTRL` + `P` | Minutnik 25 min (od nowa) |

**Dock**

| Skrót | Akcja |
|---|---|
| `SUPER` + `SHIFT` + `D` | Pokaż / ukryj dock (`dockEnabled`) |

**System**

| Skrót | Akcja |
|---|---|
| `SUPER` + `/` / `SUPER` + `F1` | Ściąga ze skrótami |
| `SUPER` + `,` | Panel ustawień (skala, czcionki, rogi okien, motyw, pasek …) |
| `SUPER` + `SHIFT` + `R` | Przeładuj powłokę (gdy nie działa – uruchom ją) |

**Zasilanie**

| Skrót | Akcja |
|---|---|
| `SUPER` + `Escape` | Menu zasilania (w menu: `L` blokada, `E` wyloguj, `S` uśpij, `R` restart, `P` wyłącz) |
| `SUPER` + `CTRL` + `L` | Zablokuj ekran |
| `SUPER` + `CTRL` + `S` | Uśpij |
| `SUPER` + `Escape`, potem `E` / `R` / `P` | Wyloguj / uruchom ponownie / wyłącz |

Wylogowanie, restart i wyłączenie celowo nie mają jednego skrótu (łatwo je wcisnąć
przypadkiem) – jeśli chcesz, dodaj je w swoim `hyprland.conf`, np.
`bind = SUPER CTRL SHIFT, P, exec, qs -c hyprshell ipc call power shutdown`.

**Konflikty**: skróty nie pokrywają się z domyślną konfiguracją Hyprlanda (`SUPER` + `Q`,
`C`, `M`, `E`, `V`, `R`, `P`, `J`, `S`, strzałki, `1`–`0`) – dlatego panel multimediów
ma `SUPER` + `O`, a nie `SUPER` + `M` (wyjście z Hyprlanda). Jeśli w Twoim configu
`SUPER` + `SPACE`, `SUPER` + `A`, `SUPER` + `O`, `SUPER` + `SHIFT` + `R` (np. submapa
zmiany rozmiaru) albo `SUPER` + `ALT` + strzałki są już zajęte, Hyprland wykona obie
akcje – usuń jeden z bindów.
W **launcherze** działa: pisanie – szukaj, `↑`/`↓`/`Tab` – wybór, `PgUp`/`PgDn`, `Enter` –
uruchom, `Esc` – zamknij.

## Ikony

Launcher, tray i powiadomienia pokazują ikony aplikacji z **motywu ikon**. W czystej sesji
Hyprlanda Qt zwykle nie ma ustawionego motywu (brak środowiska GNOME/KDE), dlatego
hyprshell wybiera go sam – w pierwszych liniach `shell.qml`:

```qml
//@ pragma UseQApplication
//@ pragma IconTheme Adwaita
```

- `IconTheme` to pragma Quickshell (`QIcon::setThemeName`); musi stać **przed** pierwszym
  `import`. Zmienna `QS_ICON_THEME` ustawia motyw tylko wtedy, gdy pragmy nie ma.
- Domyślnie **oryginalne ikony aplikacji**: `Adwaita` zawiera tylko ikony GNOME i ikony
  ogólne, a resztę dziedziczy z `hicolor`, gdzie każda aplikacja instaluje swoją własną ikonę
  (Firefox, VS Code, GIMP… wyglądają tak jak w oryginale). Jeśli wolisz jednolity, stylizowany
  wygląd, ustaw np. `Papirus-Dark` (pakiet `papirus-icon-theme` instaluje `install.sh`).
  Inne nazwy: `Papirus`, `Papirus-Light`, `breeze-dark`… – nazwa katalogu w `/usr/share/icons`. Motyw nie zmienia się
  w locie razem z motywem kolorystycznym. Pragmy są czytane tylko przy starcie procesu, więc
  po zmianie **uruchom powłokę od nowa** (`qs kill -c hyprshell; qs -c hyprshell -n -d`) –
  samo przeładowanie (`SUPER` + `SHIFT` + `R`) nie wystarczy.
- Kolejność wyszukiwania ikony: ścieżka bezwzględna z pliku `.desktop` → motyw ikon
  (z dziedziczeniem, np. Adwaita → hicolor) → **kafelek z pierwszą literą** nazwy w kolorze
  z bieżącego motywu (`common/AppIcon.qml`).

## Dostosowywanie

Czcionki i rozmiary są w jednym pliku:

```
~/.config/quickshell/hyprshell/common/Theme.qml
```

Kolory pochodzą z aktywnego motywu – zamiast edytować `Theme.qml` dodaj własny motyw
(zob. [Motywy](#motywy)). Skalę, czcionki i zaokrąglenie rogów zmienisz bez edycji plików
w [panelu ustawień](#panel-ustawień) (`SUPER` + `,`); domyślne czcionki to `defaultFont`
i `defaultFontMono` w `Theme.qml` (ikony, zegar i liczby używają `fontMono` – musi to być
Nerd Font).
Quickshell przeładowuje konfigurację automatycznie po zapisaniu pliku.
Uwaga: ponowne `./install.sh` zrobi kopię zapasową Twojej zmodyfikowanej konfiguracji
i wgra wersję z repo – najlepiej edytuj `config/` w sklonowanym repo i instaluj ponownie.

## Wygląd i animacje

**Wszystko wychodzi z wyspy.** Launcher (arkusz tuż pod paskiem), panel „Wygląd”, panel
ustawień, menu zasilania i ściąga skalują się (0.94 → 1) i pojawiają z dolnej krawędzi wyspy, a przy
zamykaniu wracają do niej tą samą drogą. Animacje to sprężyny (krytycznie tłumione dla
paneli, z lekkim odbiciem tylko dla samej wyspy) – zaczynają od bieżącego stanu, więc
ponowne otwarcie w trakcie zamykania płynnie odwraca ruch, a zamykający się panel nie
blokuje już klawiatury ani myszy. Powiadomienia wjeżdżają z prawej krawędzi i tam wyjeżdżają.

**Materiały.** Wyspa jest pełna (to „sprzęt”), duże powierzchnie są ze szkła: kolor tła
motywu z alfą ~0.78, jasna linia na górnej krawędzi i duży miękki cień (cień wymaga Qt ≥ 6.9 –
na starszym Qt panele są bez cienia). Rozmycie tego, co pod panelem, robi Hyprland – regułą
warstw z `hyprshell.conf` / `hyprshell.lua`:

```ini
# hyprland.conf (Hyprland 0.53+)
layerrule = match:namespace ^hyprshell-(launcher|appearance|power|cheatsheet|notifications|osd|sidebar|media|dock|settings)$, blur on, ignore_alpha 0.5, no_anim on
layerrule = match:namespace ^hyprshell-widgets$, no_anim on
```

```lua
-- hyprland.lua (Hyprland 0.55+)
hl.layer_rule({
    name = "hyprshell-glass",
    match = { namespace = "^hyprshell-(launcher|appearance|power|cheatsheet|notifications|osd|sidebar|media|dock|settings)$" },
    blur = true,
    ignore_alpha = 0.5,
    no_anim = true,
})
```

`ignore_alpha 0.5` sprawia, że rozmywany jest tylko sam panel, a nie przezroczysta reszta
okna, przyciemnienie (alfa 0.35) ani cień. Rozmycie musi być włączone w Hyprlandzie
(`decoration { blur { enabled = true } }` – domyślnie jest). Przestrzenie nazw warstw:
`hyprshell-island`, `hyprshell-launcher`, `hyprshell-appearance`, `hyprshell-power`,
`hyprshell-cheatsheet`, `hyprshell-notifications`, `hyprshell-osd`, `hyprshell-sidebar`,
`hyprshell-media`, `hyprshell-settings`, `hyprshell-dock`, `hyprshell-widgets`, `hyprshell-wallpaper`
(`hyprctl layers`).

**Typografia.** Tekst interfejsu: **Inter** (`fonts-inter`), z wagą (Medium/DemiBold) do
budowania hierarchii i ciaśniejszym odstępem liter w dużych rozmiarach. Ikony Nerd Font,
zegar na wyspie, procenty, czasy i klawisze w ściądze: **JetBrainsMono Nerd Font**
(cyfry o stałej szerokości). Skala rozmiarów i promieni (koncentryczne narożniki: element
wsunięty o `p` w panel o promieniu `R` ma promień `R − p`) jest w `common/Theme.qml`.

**Dostępność** (zmienne czytane przy starcie `qs`, jak `HYPRSHELL_UI_SCALE`):

| Zmienna | Efekt |
|---|---|
| `HYPRSHELL_REDUCE_MOTION=1` | bez sprężyn, skalowania i przesuwania – tylko krótkie przenikanie |
| `HYPRSHELL_REDUCE_TRANSPARENCY=1` | panele prawie nieprzezroczyste (alfa 0.97), mocniejsze przyciemnienie |

```ini
# hyprland.conf
env = HYPRSHELL_REDUCE_MOTION,1
env = HYPRSHELL_REDUCE_TRANSPARENCY,1
```

```lua
-- hyprland.lua
hl.env("HYPRSHELL_REDUCE_MOTION", "1")
hl.env("HYPRSHELL_REDUCE_TRANSPARENCY", "1")
```

## Monitory pionowe i rozdzielczości

hyprshell dopasowuje się do monitora, na którym jest – liczy się jego **logiczny** rozmiar,
czyli po skalowaniu i obrocie Hyprlanda (monitor 1920×1080 obrócony o 90° ma 1080×1920,
4K ze `scale 2` ma 1920×1080). Nic nie trzeba włączać.

Obrót ustawiasz w regule monitora polem `transform` (`1` = 90°, `2` = 180°, `3` = 270°,
`4`–`7` = to samo z odbiciem lustrzanym):

```ini
# hyprland.conf – DP-2 pionowo (obrót o 90°)
monitor = DP-2, 1920x1080@60, auto, 1, transform, 1
```

```lua
-- hyprland.lua (Hyprland 0.55+)
hl.monitor({ output = "DP-2", mode = "1920x1080@60", position = "auto", scale = 1, transform = 1 })
```

Jeśli monitor stoi „do góry nogami” w drugą stronę, użyj `transform, 3` (270°).

**Wyspa (pasek)** zawsze mieści się na ekranie. Progi liczone z szerokości ekranu
(podzielonej przez `uiScale`):

| Szerokość | Tryb | Co widać |
|---|---|---|
| ≥ 1600 | pełny | wszystko |
| 1100–1599 | średni | krótszy tytuł okna, bez nazwy sieci; tray z > 6 ikonami → przycisk; do 6 ikon aplikacji |
| 760–1099 (pionowe do 1279) | kompaktowy | bez tytułu, same ikony, tray pod jednym przyciskiem (popup), obszary robocze jako kropki, do 4 ikon aplikacji (reszta pod „+N”) |
| < 760 | minimalny | launcher · kropki · zegar · kropka multimediów · głośność · zasilanie (bez ikon aplikacji) |

Typowe pionowe monitory 1080 i 1200 px dostają tryb kompaktowy, 1440 px – średni.
Rozwinięte stany wyspy (odtwarzacz, podglądy) nigdy nie są szersze niż ekran minus 24 px.

**Panele** (launcher, menu zasilania, „Wygląd”, ściąga, powiadomienia, OSD) otwierają się na
**aktywnym monitorze** (tym z fokusem w Hyprlandzie w chwili otwarcia) i mają rozmiar
względem niego: launcher na pionowym ekranie pokazuje więcej wierszy, menu zasilania
łamie się na 2 wiersze, ściąga ma 1 kolumnę poniżej ~900 px, 2 normalnie i 3 na
bardzo szerokich (≥ 2400 px), a miniatury tapet pokazują ramkę z fragmentem, który
faktycznie będzie widoczny na tym monitorze (np. wąski pionowy pas na ekranie pionowym).

**Tapeta** jest przycinana do środka pod kształt każdego monitora i dekodowana w jego
fizycznej rozdzielczości (ostra na 4K/HiDPI). Ta sama tapeta jest na wszystkich monitorach.

### HiDPI i `uiScale`

Za HiDPI odpowiada Hyprland: **ustaw `scale` w `monitor=...`** (np. `monitor = eDP-1, preferred,
auto, 1.5`) – hyprshell skaluje się razem z całym systemem i rysuje ostro. `uiScale` służy
tylko do **dostrojenia** rozmiaru samej powłoki (paska, paneli, czcionek), np. o 10–25 %.
Najprościej ustawić go suwakiem **Skala interfejsu** w [panelu ustawień](#panel-ustawień)
(klucz `uiScale`, 0.75–1.75, działa od razu). Zmienna środowiskowa ma pierwszeństwo przed
panelem (panel pokazuje wtedy ostrzeżenie, a suwak jest wyłączony):

```ini
# hyprland.conf
env = HYPRSHELL_UI_SCALE,1.15
```

```lua
-- hyprland.lua
hl.env("HYPRSHELL_UI_SCALE", "1.15")
```

Zmienna jest czytana przy starcie procesu `qs`, więc `SUPER + SHIFT + R` (przeładowanie)
nie wystarczy: wyloguj się i zaloguj ponownie (albo `qs -c hyprshell kill`, a potem
`qs -c hyprshell -d` z terminala, w którym ta zmienna jest ustawiona). Zakres 0.5–3.0;
bez zmiennej obowiązuje `uiScale` z `settings.json` (domyślnie 1.0, `Theme.uiScale` w
`common/Theme.qml`). Większy `uiScale` wcześniej
przełącza wyspę w węższy tryb (progi są dzielone przez `uiScale`).

## Panel ustawień

![Panel ustawień](docs/10-ustawienia-2560x1440.jpg)

Graficzny panel do opcji z [settings.json](#ustawienia-settingsjson) – szklany arkusz, który
wyrasta z wyspy. Otwierasz go:

- skrótem **`SUPER` + `,`**,
- **prawym** kliknięciem zębatki na pasku (lewe nadal otwiera panel boczny z narzędziami),
- zębatką „Ustawienia” na pasku ikon panelu bocznego (`SUPER` + `A`),
- przez IPC: `qs -c hyprshell ipc call shell toggleSettings` albo
  `… shell openSettings bar` (sekcje: `appearance` / `bar` / `desktop` / `services`,
  działają też polskie `wyglad` / `pasek` / `pulpit` / `uslugi`).

Po lewej są sekcje (`Ctrl` + `1`…`4` albo `Ctrl` + `Tab`), po prawej pogrupowane wiersze:
opis po lewej, przełącznik / suwak / pole po prawej. `Tab` przechodzi między kontrolkami,
strzałki zmieniają suwak lub przełącznik segmentowy, `Esc` zamyka (w polu tekstowym –
najpierw z niego wychodzi). Każda zmiana trafia od razu do `settings.json` i działa bez
przeładowania.

**Wygląd**

- **Motyw** – te same karty co w panelu „Wygląd” (`SUPER` + `T`), w mniejszej siatce:
  kliknięcie ustawia motyw z jego tapetą, `Shift` + kliknięcie – same kolory, karta
  „Z tapety” dobiera kolory do bieżącej tapety. Przycisk **Otwórz Wygląd** prowadzi do
  menedżera tapet.
- **Przejście tapet** (`wallpaperTransition`) – jak pulpit zmienia tapetę: **Zoom**
  (domyślnie), **Zanik**, **Koło** albo **Brak** (zob. [Tapety](#tapety)).
- **Skala interfejsu** (`uiScale`, 75–175 %) – pasek, panele, odstępy, promienie i tekst.
  Działa po puszczeniu suwaka (strzałki i kółko myszy – od razu); „Domyślna” wraca do 100 %.
  Jeśli ustawiona jest zmienna `HYPRSHELL_UI_SCALE`, ma ona pierwszeństwo – panel to
  pokazuje i blokuje suwak.
- **Skala czcionek** (`fontScale`, 80–150 %) – tylko rozmiar tekstu, na dokładkę do skali
  interfejsu (pasek robi się odpowiednio wyższy). Pod suwakiem jest próbka tekstu w
  docelowym rozmiarze.
- **Czcionka interfejsu** i **czcionka o stałej szerokości** (`uiFont`, `monoFont`) – lista
  zainstalowanych krojów z wyszukiwarką, każdy wiersz napisany swoją czcionką; pierwsza
  pozycja wraca do domyślnej (Inter / JetBrainsMono Nerd Font). Czcionka o stałej szerokości
  rysuje też **ikony paska**, więc musi to być **Nerd Font** (lista pokazuje je na górze,
  a przy innej czcionce panel ostrzega) – inaczej ikony zamienią się w kwadraty.
- **Zaokrąglenie rogów okien** (`windowRounding`, 0–30 px) z podglądem na żywo. Dopóki nie
  ruszysz suwaka, hyprshell nie zmienia niczego (obowiązuje wartość z Twojej konfiguracji
  Hyprlanda, panel ją pokazuje); pierwszy ruch włącza `windowRoundingManaged`, a przycisk
  **Z konfiguracji** oddaje to ustawienie z powrotem Hyprlandowi.
  - `hyprland.conf`: `hyprctl keyword decoration:rounding N` (podgląd już w trakcie
    przeciągania), ponawiane po każdym `hyprctl reload` – tak jak kolory ramek motywu.
    „Z konfiguracji” robi `hyprctl reload`.
  - `hyprland.lua` (Hyprland 0.55+): `hyprctl keyword` tam nie działa, więc powłoka zapisuje
    `~/.config/hypr/hyprshell-settings.lua` z `hl.config({ decoration = { rounding = N } })`
    i wywołuje `hyprctl reload`; `hyprshell.lua` wczytuje ten plik na końcu (`pcall` +
    `dofile`, brak pliku niczego nie psuje). **Uwaga:** ta ścieżka nie była jeszcze
    sprawdzona na żywym Hyprlandzie 0.55+. Jeśli nie działa, ustaw rogi samodzielnie
    w `hyprland.lua` (`hl.config({ decoration = { rounding = 10 } })`), usuń plik
    `hyprshell-settings.lua` i kliknij „Z konfiguracji”.
- **Zaokrąglaj też panele powłoki** (`shellRoundingFollow`) – promienie paneli, kart
  i przycisków podążają za rogami okien (przy 10 px wyglądają jak domyślnie, przy 0 px są
  kanciaste).

**Pasek** – styl (Wyspa / Płaski), położenie (Góra / Dół), sekundy w zegarze, liczba
stałych obszarów roboczych, aplikacje na pasku (włącz / wyłącz, które okna: Pulpit /
Monitor / Wszystkie, grupowanie okien aplikacji).
**Pulpit** – dock (domyślnie wyłączony) i jego autoukrywanie, zegar analogowy, karta GitHub i nazwa użytkownika.
**Usługi** – pogoda (włącz / wyłącz, miasto, jednostki), teksty piosenek (LRCLIB),
wizualizer (cava).

Na dole każdej sekcji jest **Przywróć domyślne** z potwierdzeniem w miejscu (pierwsze
kliknięcie zamienia przycisk w czerwone „Na pewno? Kliknij ponownie”, po 4 s wraca).
W sekcji „Wygląd” resetuje skalę, czcionki i zaokrąglenie – motyw i tapeta zostają.

## Ustawienia (settings.json)

Opcje modułów są w `~/.config/hyprshell/settings.json` (z `$XDG_CONFIG_HOME`, jeśli jest
ustawione); większość z nich zmienisz też w [panelu ustawień](#panel-ustawień) (`SUPER` + `,`). Plik powstaje z wartościami domyślnymi przy pierwszym starcie, nie jest
nadpisywany przy reinstalacji, a zmiany zapisane ręcznie są stosowane od razu. Można je też
zmieniać przez IPC (wartość w JSON; zwykły tekst jest przyjmowany jako napis):

```bash
qs -c hyprshell ipc call settings set barStyle '"flat"'
qs -c hyprshell ipc call settings set barPosition bottom
qs -c hyprshell ipc call settings set weatherCity '"Kraków"'
qs -c hyprshell ipc call settings get dockPinned
qs -c hyprshell ipc call settings path
```

| Klucz | Domyślnie | Znaczenie |
|---|---|---|
| `barStyle` | `"island"` | `"flat"` – pasek od krawędzi do krawędzi (wysokość 32 px), środek jest wyspą; `"island"` – pływająca pigułka (34 px, 6 px od krawędzi) |
| `barPosition` | `"top"` | `"top"` lub `"bottom"` – krawędź ekranu z paskiem (zob. [Pasek u dołu](#pasek-u-dołu)) |
| `showSeconds` | `true` | Sekundy w zegarze na pasku i wskazówka sekundowa zegara na pulpicie |
| `workspaceCount` | `6` | Liczba stałych obszarów roboczych na pasku (inne zajęte też są widoczne) |
| `barApps` | `true` | Ikony otwartych aplikacji obok obszarów roboczych (zob. [Aplikacje na pasku](#aplikacje-na-pasku)) |
| `barAppsScope` | `"workspace"` | Które okna: `"workspace"` – bieżący obszar roboczy monitora, `"monitor"` – wszystkie obszary tego monitora, `"all"` – wszystkie okna |
| `barAppsGroup` | `true` | `true` – jedna ikona na aplikację (kropki = liczba okien); `false` – osobna ikona dla każdego okna |
| `weatherEnabled` | `true` | Pogoda na pasku i karta pogody |
| `weatherCity` | `""` | Miejscowość; pusta = przybliżona lokalizacja z adresu IP |
| `weatherUnits` | `"metric"` | `"metric"` (°C) lub `"imperial"` (°F) |
| `dockEnabled` | `false` | Dock na dole ekranu (`SUPER` + `SHIFT` + `D` przełącza); domyślnie wyłączony – otwarte aplikacje są na pasku |
| `dockAutoHide` | `true` | Autoukrywanie docka; wyłączone – dock rezerwuje miejsce |
| `dockPinned` | `["kitty", "firefox", "org.gnome.Nautilus", "code", "org.telegram.desktop", "obs", "vlc"]` | Przypięte aplikacje – id plików `.desktop` (bez `.desktop`) |
| `clockWidget` | `{ "enabled": true, "x": 0.72, "y": 0.22 }` | Zegar na pulpicie; `x`/`y` – lewy górny róg jako ułamek ekranu (0–1) |
| `githubWidget` | `{ "enabled": false, "x": 0.06, "y": 0.56 }` | Karta kontrybucji GitHub na pulpicie |
| `githubUser` | `""` | Nazwa użytkownika GitHub dla karty |
| `pomodoroWork` | `25` | Pomodoro: praca (min) |
| `pomodoroShortBreak` | `5` | Pomodoro: krótka przerwa (min) |
| `pomodoroLongBreak` | `15` | Pomodoro: długa przerwa (min) |
| `lyricsEnabled` | `true` | Pobieranie tekstów z LRCLIB (zob. [Teksty piosenek i prywatność](#teksty-piosenek-i-prywatność)) |
| `visualizerEnabled` | `true` | Korektor / widmo z `cava` w panelu multimediów |
| `uiScale` | `1.0` | Skala całej powłoki (0.75–1.75); `HYPRSHELL_UI_SCALE` ma pierwszeństwo (zob. [HiDPI i `uiScale`](#hidpi-i-uiscale)) |
| `fontScale` | `1.0` | Dodatkowa skala samych czcionek (0.8–1.5), mnożona przez `uiScale` |
| `uiFont` | `""` | Czcionka interfejsu; pusta = Inter |
| `monoFont` | `""` | Czcionka o stałej szerokości (ikony, zegar, liczby); pusta = JetBrainsMono Nerd Font – musi to być Nerd Font |
| `windowRounding` | `10` | Zaokrąglenie rogów okien Hyprlanda w px (0–30), stosowane tylko gdy `windowRoundingManaged` |
| `windowRoundingManaged` | `false` | `true` – hyprshell ustawia `decoration:rounding`; `false` – obowiązuje wartość z konfiguracji Hyprlanda (panel włącza to przy pierwszym ruchu suwaka) |
| `shellRoundingFollow` | `false` | Promienie paneli powłoki rosną razem z `windowRounding` (2,2× / 1,4× / 0,8×; przy 10 px bez zmian) |
| `wallpaperTransition` | `"zoom"` | Przejście przy zmianie tapety na pulpicie (karuzela, pokaz slajdów, IPC): `"zoom"` – nowa tapeta pojawia się, osiadając z 104 % do 100 %; `"fade"` – zwykłe przenikanie; `"wipe"` – koło rosnące od zastosowanej karty (z terminala / pokazu slajdów – od środka ekranu); `"none"` – bez animacji. Przy `HYPRSHELL_REDUCE_MOTION` zawsze krótkie przenikanie |

### Pasek u dołu

Z `barPosition: "bottom"` pasek, wyspa (rośnie w górę), tray (menu otwierają się w górę),
panel multimediów (nad lewym końcem paska), panel boczny, panel ustawień i dock (nad paskiem) dopasowują się
same, a powiadomienia przenoszą się do prawego górnego rogu (12 px od krawędzi).
Ograniczenia: launcher i karta „Motywy” panelu „Wygląd” zostają u góry ekranu i wyrastają
ze swojej górnej krawędzi, a nie z paska; menu zasilania i ściąga (wyśrodkowane) wyrastają
z paska, ale wjeżdżają lekko z góry; pasek narzędzi karuzeli tapet jest u góry, a podpowiedzi
klawiszy u dołu – nad paskiem (karuzela zakrywa cały ekran).

## Aplikacje na pasku

Obok kropek obszarów roboczych pasek pokazuje oryginalne ikony otwartych okien – podobnie
jak moduły `hyprland/workspaces` + `wlr/taskbar` w Waybarze, w obu stylach paska (wyspa
i płaski). Domyślnie są to okna **bieżącego obszaru roboczego** danego monitora
(`barAppsScope`: `"monitor"` – wszystkie obszary monitora, `"all"` – wszystkie okna,
posortowane według obszaru). Okna jednej aplikacji są zgrupowane pod jedną ikoną
(`barAppsGroup`), a małe kropki pod nią pokazują liczbę okien.

- Aplikacja z aktywnym oknem ma podświetlone tło i akcentowe podkreślenie, pozostałe są
  przygaszone; okno, które domaga się uwagi (urgent), ma czerwoną kropkę.
- **Lewy klik** – przełącz na okno aplikacji (kolejny klik – następne okno),
  **środkowy** – nowe okno (nowa instancja), **prawy** – menu: „Nowe okno”, „Przypnij do
  docka” (tylko gdy dock jest włączony), „Zamknij okno” / „Zamknij wszystkie okna”,
  **kółko** – kolejne okna aplikacji. Po najechaniu widać tytuł okna.
- Na szerokich ekranach mieści się do 8 ikon, w trybie średnim 6, w kompaktowym 4 (zob.
  [progi](#monitory-pionowe-i-rozdzielczości)); reszta trafia pod przycisk **„+N”**
  z listą pozostałych aplikacji. Ikony nigdy nie rozpychają wyspy poza ekran.
- Ikony i nazwy pochodzą z plików `.desktop` (tak jak w docku i launcherze); nieznana
  aplikacja dostaje kafelek z inicjałem.

Wyłączysz je w panelu ustawień (Pasek → „Aplikacje na pasku”) albo kluczem `barApps`.
Pionowy pasek po lewej stronie ekranu nie jest (jeszcze) obsługiwany – pasek jest
zawsze poziomy, u góry albo u dołu (`barPosition`).

## Pogoda

Bieżąca pogoda na pasku (ikona i temperatura) i karta z prognozą na 3 dni na wyspie
(klik w pogodę na pasku albo `SUPER` + `ALT` + `W`). Dane: [Open-Meteo](https://open-meteo.com)
(bez klucza API), odświeżane co 15 min (po błędzie wcześniej); ostatni wynik jest
zapisywany w `~/.local/state/hyprshell/weather.json` i pokazywany od razu po starcie.

**Lokalizacja i prywatność**: gdy `weatherCity` jest ustawione, nazwa miejscowości trafia
do wyszukiwarki geograficznej Open-Meteo. Gdy jest puste, przybliżona lokalizacja jest
ustalana z publicznego adresu IP przez [GeoJS](https://www.geojs.io) (`get.geojs.io`),
a zapasowo [ipapi.co](https://ipapi.co) – oba serwisy widzą Twój adres IP. Żeby tego
uniknąć, ustaw `weatherCity`. Open-Meteo dostaje tylko współrzędne. Pogodę wyłącza
`weatherEnabled: false`.

```bash
qs -c hyprshell ipc call weather toggle    # karta pogody na wyspie
qs -c hyprshell ipc call weather refresh
qs -c hyprshell ipc call weather status
```

## Panel boczny

`SUPER` + `A` (albo przycisk na lewym końcu paska) wysuwa z lewej krawędzi szklany panel
z narzędziami – pasek ikon przy krawędzi przełącza je:

- **Czas** – *Minutnik*, *Stoper* (z międzyczasami) i *Pomodoro* (czasy z
  `pomodoroWork`/`pomodoroShortBreak`/`pomodoroLongBreak`). Działający minutnik widać na
  pasku. Czas płynie także przy przeładowaniu lub wyłączonej powłoce (stan w
  `~/.local/state/hyprshell/timers.json`); koniec sygnalizuje powiadomienie (`notify-send`)
  i dźwięk (`pw-play`/`paplay`, motyw `sound-theme-freedesktop`).
- **Notatki** – szybkie notatki z odhaczaniem, w `~/.local/state/hyprshell/notes.json`.
- **Kalendarz** – miesiąc z numerami tygodni i polskimi świętami.
- **System** – procesor, pamięć, dysk `/`, temperatura i czas pracy (odświeżane tylko,
  gdy karta jest otwarta).

Klawisze: `Esc` – zamknij, `Ctrl` + `1`…`4` – narzędzie, `Tab` / `Shift` + `Tab` – karta
„Czasu”; w „Czasie”: `Spacja` start/pauza, `R` reset, `L` międzyczas, `S` pomiń fazę
Pomodoro, `↑`/`↓` ±1 min i `E` edycja minutnika; w kalendarzu `←`/`→`, `PgUp`/`PgDn`
– miesiąc, `Home` – dziś; w notatkach pisanie trafia do pola nowej notatki.

## Widżety pulpitu

Na warstwie pod oknami (nad tapetą): **zegar analogowy** i **kalendarz kontrybucji GitHub**.
Włącza się je w `settings.json` (`clockWidget.enabled`, `githubWidget.enabled`).
**Przeciągnij** widżet myszą, żeby go przesunąć – pozycja zapisuje się w `settings.json`
po puszczeniu. Rozmiar dopasowuje się do monitora (także pionowego).

Karta GitHub pokazuje publiczny kalendarz kontrybucji użytkownika `githubUser` (nazwę można
też wpisać w samej karcie) – pobierany ze strony
`https://github.com/users/<nazwa>/contributions`, **bez tokena i bez API** (widać tylko
publiczne kontrybucje). Wyniki są zapisywane w `~/.local/state/hyprshell/github-<nazwa>-<rok>.json`;
bieżący rok jest odświeżany co kilka godzin.

```bash
qs -c hyprshell ipc call github setUser octocat
qs -c hyprshell ipc call github setYear 2025
qs -c hyprshell ipc call github refresh
```

## Panel multimediów

`SUPER` + `O` (albo klik w okładkę / tytuł na pasku) otwiera duży panel odtwarzacza
w rogu ekranu przy lewym końcu paska: kręcący się winyl z okładką i pierścieniem widma,
tytuł, pasek przewijania, sterowanie, a pod spodem karty **Korektor** (widmo z `cava`,
tylko gdy coś gra i `visualizerEnabled`) i **Tekst** (zsynchronizowany tekst piosenki;
`SUPER` + `SHIFT` + `O` otwiera od razu tę kartę).

Klawisze: `Spacja`/`K` – odtwarzaj/pauza, `←`/`→` (`J`/`L`) – ±5 s (`Shift`: 15 s),
`↑`/`↓` – głośność, `N`/`P` – następny/poprzedni, `Tab` – karta, `S` – losowo,
`R` – powtarzanie (w karcie „Tekst”: wczytaj tekst ponownie), `[` / `]` – tekst
wcześniej/później, `O` – wybierz plik `.lrc`, `M` – wycisz, `Esc` – zamknij.

### Teksty piosenek i prywatność

Kolejność szukania tekstu przy każdej zmianie utworu:

1. plik wybrany ręcznie dla tego utworu (`O` w panelu albo `ipc call lyrics load <ścieżka>`),
2. lokalne pliki `.lrc`: `~/Music/Lyrics/` i `~/Muzyka/Lyrics/` (`<wykonawca> - <tytuł>.lrc`
   albo `<tytuł>.lrc`) oraz obok lokalnego pliku utworu (`piosenka.flac` → `piosenka.lrc`),
3. pamięć podręczna `~/.cache/hyprshell/lyrics/`,
4. [LRCLIB](https://lrclib.net) (bez klucza API) – **tylko gdy `lyricsEnabled` jest
   włączone**, bo do lrclib.net wysyłane są **wykonawca, tytuł, album i długość utworu**.
   Wyniki trafiają do pamięci podręcznej. Ustaw `lyricsEnabled: false`, żeby nic nie
   wysyłać – zostają pliki lokalne.

Okno wyboru pliku (`O`) używa `zenity`, a gdy go nie ma – `kdialog`; bez żadnego z nich
panel pokazuje pole na ścieżkę.

```bash
qs -c hyprshell ipc call lyrics reload
qs -c hyprshell ipc call lyrics load ~/Music/Lyrics/utwor.lrc
qs -c hyprshell ipc call lyrics status
qs -c hyprshell ipc call lyrics current      # bieżąca linijka
```

## Dock

**Domyślnie wyłączony** – otwarte aplikacje są na pasku (zob. [Aplikacje na pasku](#aplikacje-na-pasku)).
Włączysz go w panelu ustawień (`SUPER` + `,` → Pulpit → „Dock”), skrótem `SUPER` + `SHIFT` + `D`
albo wpisem `"dockEnabled": true` w `settings.json`.

Dock na dole każdego monitora (nad paskiem, gdy pasek jest u dołu): przypięte aplikacje
(`dockPinned`) i uruchomione, które nie są przypięte. Lewy klik – przełącz na okno
aplikacji (kolejny klik – następne okno) albo ją uruchom, środkowy – nowa instancja,
prawy – menu (przypnij/odepnij, akcje z pliku `.desktop`, zamknij). Okna pochodzą
z protokołu wlr-foreign-toplevel, więc działa tak samo z `hyprland.conf` i `hyprland.lua`.

Z `dockAutoHide` dock chowa się i wraca, gdy kursor dotknie dolnej krawędzi, gdy jest nad
nim, gdy jego menu jest otwarte i gdy obszar roboczy jest pusty; bez autoukrywania
rezerwuje miejsce. Na obszarach z oknem pełnoekranowym jest ukryty.

```bash
qs -c hyprshell ipc call dock toggle             # dockEnabled
qs -c hyprshell ipc call dock toggleAutoHide
qs -c hyprshell ipc call dock pin org.gnome.Calculator
qs -c hyprshell ipc call dock unpin vlc
qs -c hyprshell ipc call dock pinned
```

## Tapety

hyprshell sam rysuje tapetę na warstwie tła (osobno na każdym monitorze, z płynnym
przejściem przy zmianie) – **nie potrzebujesz `swww`, `hyprpaper` ani `swaybg`**.
Jeśli któryś z nich startuje z Twojej konfiguracji Hyprlanda (`exec-once = hyprpaper`,
`swww-daemon`, …), usuń go, inaczej zobaczysz dwie tapety naraz (instalator ostrzega,
gdy wykryje taki program).

- **Gdzie trzymać tapety**: `~/Pictures/Wallpapers` (także podkatalogi, do 3 poziomów).
  Obsługiwane formaty: `.jpg`, `.jpeg`, `.png`, `.webp`, `.bmp`. Instalator tworzy ten
  katalog i – jeśli jest pusty – kopiuje do niego dołączone tapety (po jednej na motyw).
- **Karuzela tapet**: `SUPER` + `W` (karta „Tapety” panelu „Wygląd”) – pełny ekran
  z podglądem na żywo zaznaczonej tapety, paskiem narzędzi u góry i talią pochylonych
  kart. Nowe pliki są wykrywane przy każdym otwarciu.

  | Klawisz / gest | Akcja |
  |---|---|
  | `←` / `→` | Przewijanie (szybkie naciśnięcia łączą się w jeden płynny ruch) |
  | przeciąganie myszą | Talia idzie 1:1 za kursorem; puszczenie z rozpędem rzuca ją dalej |
  | kółko myszy / touchpad | Jedna karta na ząbek; touchpad przesuwa płynnie i dociąga do karty |
  | `Home` / `End`, `PgUp` / `PgDn` | Pierwsza / ostatnia, ±5 |
  | `Enter` | Ustaw i zamknij |
  | `Spacja` | Ustaw i zostań w karuzeli |
  | klik | Na bocznej karcie – zaznacz; na środkowej – ustaw i zamknij |
  | `R` | Losowa (z pokazanych) |
  | `G` | Siatka ⇄ karuzela (siatka ma ramkę kadru dla monitorów pionowych / ultrawide) |
  | `H` | Tylko ostatnio używane (12 ostatnich) |
  | `P` | Pokaz slajdów – włącz / wyłącz |
  | `[` / `]` | Filtr koloru – poprzedni / następny |
  | `C` | Wyczyść filtry (kolor, ostatnie) |
  | `/`, `Ctrl` + `F` lub pisanie | Szukaj po nazwie pliku |
  | `1` / `2`, `Ctrl` + `Tab` | Karta „Motywy” / „Tapety” |
  | `Esc` | Wyczyść wyszukiwanie / zamknij |

  W trybie motywu zmiana tapety nie zmienia kolorów; w trybie „Z tapety” kolory
  przeliczają się przy każdej zmianie tapety (zob. [Motywy](#motywy)).
- **Animacje karuzeli** (wszystkie można przerwać – ruch zawsze zaczyna się od bieżącego
  stanu):
  - *Otwarcie* – podgląd w tle przybliża się lekko i ściemnia, pasek narzędzi wysuwa się
    z wyspy, karty rozkładają się jak wachlarz spod zaznaczonej – po kolei, im dalej od
    środka, tym później (najwyżej ~0,44 s także przy setkach tapet), a pochylenie narasta
    w trakcie; podpis i podpowiedzi klawiszy wjeżdżają na końcu.
  - *Zamknięcie* (`Esc`, przełączenie na „Motywy”, `G`) – ta sama droga w odwrotnej
    kolejności, szybciej (~60 % czasu). Ponowne otwarcie w trakcie zawraca ruch.
  - *Przewijanie* – klawisze, kółko i przeciąganie popychają tę samą sprężynę, więc ruch
    nigdy nie skacze. Przeciąganie jest 1:1 od miejsca chwytu, po puszczeniu karuzela
    „rzuca się” z prędkością palca (jak listy w iOS) i dociąga do najbliższej karty; za
    pierwszą i ostatnią kartą stawia gumowy opór. Zaznaczona karta jest lekko uniesiona
    (104 %, głębszy cień), obraz w kartach przesuwa się delikatnie w przeciwną stronę
    (paralaksa), a przyciemnienie sąsiadów zmienia się płynnie wraz z odległością.
  - *Filtr koloru, wyszukiwanie, „ostatnie”* – karty, które znikają, kurczą się i gasną,
    pozostałe przesuwają się sprężyście na nowe miejsca, nowe wyrastają.
  - *Zastosowanie* (`Enter` lub klik w środkową kartę) – karta rośnie do pełnego ekranu,
    prostując się i tracąc zaokrąglenie, reszta karuzeli się zwija, a pod spodem pulpit
    wykonuje swoje przejście do nowej tapety (`wallpaperTransition`; „Koło” startuje
    dokładnie spod karty), więc przekazanie jest bez szwu.
  - `HYPRSHELL_REDUCE_MOTION=1` – wszystko to staje się krótkim (≤ 150 ms) przenikaniem, bez
    skalowania, przesuwania i paralaksy.
- **Przejście tapety na pulpicie** (`wallpaperTransition` w [settings.json](#ustawienia-settingsjson)
  albo w panelu ustawień → Wygląd): **Zoom** (domyślnie – nowa tapeta pojawia się,
  osiadając ze 104 % do 100 %), **Zanik**, **Koło** (koło rosnące od zastosowanej karty,
  przy pokazie slajdów i z terminala – od środka ekranu) albo **Brak**. Działa tak samo dla
  karuzeli, pokazu slajdów, skrótów i `ipc call wallpaper set`. Szybka seria zmian nie
  zostawia półprzezroczystego stanu: trwające przejście kończy się przyspieszone od miejsca,
  w którym jest, a potem pokazuje się najnowsza tapeta.
- **Filtr kolorów**: dominujący kolor każdej tapety (czerwony, pomarańczowy, żółty,
  zielony, niebieski, fioletowy, różowy, szary) jest liczony w tle przy pierwszej
  potrzebie (otwarcie karuzeli, pokaz slajdów z filtrem) i zapisywany w
  `~/.cache/hyprshell/wallpaper-colors.json` (klucz: ścieżka + czas modyfikacji pliku).
- **Pokaz slajdów**: co `slideshowInterval` minut (domyślnie 15) losowa tapeta – także przy
  zamkniętym panelu; z ustawionym filtrem koloru tylko tapety w tym kolorze. Ręczna
  zmiana tapety liczy interwał od nowa.
- **Losowa tapeta**: `SUPER` + `SHIFT` + `W`; następna / poprzednia: `SUPER` + `CTRL` + `W` /
  `SUPER` + `CTRL` + `SHIFT` + `W`.
- **Stan** (wybrana tapeta, ostatnio używane, pokaz slajdów: `slideshow`,
  `slideshowInterval`, `slideshowFilter`) zapisywany jest w
  `~/.local/state/hyprshell/wallpaper.json` i przywracany po restarcie. Gdy plik tapety zniknie, używana jest tapeta domyślna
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
qs -c hyprshell ipc call wallpaper toggleSlideshow            # pokaz slajdów wł./wył.
qs -c hyprshell ipc call wallpaper slideshow true             # włącz (false – wyłącz)
qs -c hyprshell ipc call wallpaper setSlideshowInterval 30    # co 30 min
qs -c hyprshell ipc call wallpaper setSlideshowFilter blue    # tylko niebieskie ("" – wszystkie)
qs -c hyprshell ipc call wallpaper recent                     # ostatnio używane
qs -c hyprshell ipc call wallpaper colorOf las.png            # dominujący kolor tapety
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
| `dracula` | Dracula | ciemny | `hyprshell-dracula.jpg` |
| `kanagawa` | Kanagawa | ciemny | `hyprshell-kanagawa.jpg` |
| `catppuccin-macchiato` | Catppuccin Macchiato | ciemny | `hyprshell-macchiato.jpg` |
| `one-dark` | One Dark | ciemny | `hyprshell-one-dark.jpg` |
| `solarized-dark` | Solarized Dark | ciemny | `hyprshell-solarized.jpg` |
| `gruvbox-light` | Gruvbox Light | jasny | `hyprshell-gruvbox-light.jpg` |
| `ayu-mirage` | Ayu Mirage | ciemny | `hyprshell-ayu-mirage.jpg` |

**Panel „Wygląd”** – `SUPER` + `T` otwiera kartę *Motywy*, `SUPER` + `W` kartę *Tapety*.
Każda karta motywu pokazuje miniaturę tapety, podgląd okna i 5 próbek kolorów; aktywny
motyw jest wyróżniony. Klawisze: `1` / `2` lub `Ctrl` + `Tab` – przełączanie kart,
strzałki/`Tab` – wybór, `Enter` – zastosuj i zamknij, `Shift` + `Enter` (lub
`Shift` + klik) – **tylko kolory**, bez zmiany tapety, klik – zastosuj, dwuklik – zastosuj
i zamknij, pisanie lub `/` – szukaj, `Esc` – zamknij. `SUPER` + `SHIFT` + `T` / `SUPER` + `CTRL` + `T` –
następny / poprzedni motyw, `SUPER` + `ALT` + `T` – tryb „Z tapety”.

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

Każdy skrót wywołuje funkcję IPC – te same można wołać z terminala i skryptów
(`qs -c hyprshell ipc show` wypisuje wszystkie cele i funkcje).

```bash
# shell – panele powłoki
qs -c hyprshell ipc call shell toggleLauncher
qs -c hyprshell ipc call shell togglePowerMenu
qs -c hyprshell ipc call shell toggleCheatsheet   # ściąga ze skrótami
qs -c hyprshell ipc call shell toggleThemePicker
qs -c hyprshell ipc call shell toggleWallpaperPicker
qs -c hyprshell ipc call shell toggleSidebar
qs -c hyprshell ipc call shell openSidebarTab notes   # timer | stopwatch | pomodoro | notes | calendar | system
qs -c hyprshell ipc call shell toggleMediaPanel
qs -c hyprshell ipc call shell toggleSettings     # panel ustawień
qs -c hyprshell ipc call shell openSettings bar   # appearance | bar | desktop | services
qs -c hyprshell ipc call shell toggleDnd
qs -c hyprshell ipc call shell closeAll
qs -c hyprshell ipc call shell reload             # pełne przeładowanie konfiguracji

# island – pasek i wyspa
qs -c hyprshell ipc call island toggle            # rozwiń/zwiń odtwarzacz (monitor z fokusem)
qs -c hyprshell ipc call island toggleBar         # ukryj/pokaż pasek
qs -c hyprshell ipc call island showBar
qs -c hyprshell ipc call island hideBar

# media – dźwięk, jasność, odtwarzacz MPRIS
qs -c hyprshell ipc call media volumeUp
qs -c hyprshell ipc call media volumeDown
qs -c hyprshell ipc call media toggleMute
qs -c hyprshell ipc call media toggleMicMute
qs -c hyprshell ipc call media brightnessUp
qs -c hyprshell ipc call media brightnessDown
qs -c hyprshell ipc call media playPause          # aktywny odtwarzacz MPRIS
qs -c hyprshell ipc call media next
qs -c hyprshell ipc call media previous
qs -c hyprshell ipc call media stop

# mediaPanel – panel multimediów
qs -c hyprshell ipc call mediaPanel toggle
qs -c hyprshell ipc call mediaPanel open
qs -c hyprshell ipc call mediaPanel close
qs -c hyprshell ipc call mediaPanel showLyrics
qs -c hyprshell ipc call mediaPanel showEqualizer

# lyrics – teksty piosenek
qs -c hyprshell ipc call lyrics reload
qs -c hyprshell ipc call lyrics load ~/Music/Lyrics/utwor.lrc
qs -c hyprshell ipc call lyrics status
qs -c hyprshell ipc call lyrics current

# dock
qs -c hyprshell ipc call dock toggle
qs -c hyprshell ipc call dock toggleAutoHide
qs -c hyprshell ipc call dock pin firefox
qs -c hyprshell ipc call dock unpin firefox
qs -c hyprshell ipc call dock pinned

# notifications
qs -c hyprshell ipc call notifications dismissLatest
qs -c hyprshell ipc call notifications invokeLatest   # akcja „default” (lub jedyna akcja)
qs -c hyprshell ipc call notifications clearAll
qs -c hyprshell ipc call notifications hidePopups     # chowa dymki, historia zostaje
qs -c hyprshell ipc call notifications toggleDnd
qs -c hyprshell ipc call notifications count

# power
qs -c hyprshell ipc call power toggleMenu
qs -c hyprshell ipc call power lock
qs -c hyprshell ipc call power suspend
qs -c hyprshell ipc call power logout
qs -c hyprshell ipc call power reboot
qs -c hyprshell ipc call power shutdown

# theme
qs -c hyprshell ipc call theme togglePicker
qs -c hyprshell ipc call theme set nord
qs -c hyprshell ipc call theme next
qs -c hyprshell ipc call theme previous
qs -c hyprshell ipc call theme fromWallpaper
qs -c hyprshell ipc call theme reload
qs -c hyprshell ipc call theme list
qs -c hyprshell ipc call theme get

# wallpaper
qs -c hyprshell ipc call wallpaper togglePicker
qs -c hyprshell ipc call wallpaper set ~/Pictures/Wallpapers/góry.jpg
qs -c hyprshell ipc call wallpaper next
qs -c hyprshell ipc call wallpaper previous
qs -c hyprshell ipc call wallpaper random
qs -c hyprshell ipc call wallpaper rescan
qs -c hyprshell ipc call wallpaper get
qs -c hyprshell ipc call wallpaper recent
qs -c hyprshell ipc call wallpaper colorOf góry.jpg
qs -c hyprshell ipc call wallpaper toggleSlideshow
qs -c hyprshell ipc call wallpaper slideshow true
qs -c hyprshell ipc call wallpaper setSlideshowInterval 30
qs -c hyprshell ipc call wallpaper setSlideshowFilter green

# weather
qs -c hyprshell ipc call weather toggle
qs -c hyprshell ipc call weather refresh
qs -c hyprshell ipc call weather status

# timers – minutnik, stoper, Pomodoro
qs -c hyprshell ipc call timers startTimer 25     # minuty
qs -c hyprshell ipc call timers toggleTimer
qs -c hyprshell ipc call timers resetTimer
qs -c hyprshell ipc call timers toggleStopwatch
qs -c hyprshell ipc call timers lap
qs -c hyprshell ipc call timers resetStopwatch
qs -c hyprshell ipc call timers togglePomodoro
qs -c hyprshell ipc call timers skipPomodoro
qs -c hyprshell ipc call timers resetPomodoro
qs -c hyprshell ipc call timers stopAll
qs -c hyprshell ipc call timers status

# notes
qs -c hyprshell ipc call notes add "Kupić mleko"
qs -c hyprshell ipc call notes list
qs -c hyprshell ipc call notes clearDone

# github
qs -c hyprshell ipc call github setUser octocat
qs -c hyprshell ipc call github setYear 2025
qs -c hyprshell ipc call github refresh

# settings – settings.json
qs -c hyprshell ipc call settings get barStyle
qs -c hyprshell ipc call settings set barStyle '"flat"'
qs -c hyprshell ipc call settings path

qs -c hyprshell ipc show      # lista dostępnych celów i funkcji
```

## Odinstalowanie

```bash
./uninstall.sh                      # usuwa konfigurację (pyta), dołączenie z hyprland.conf/.lua
                                    # i ~/.config/hypr/hyprshell{.conf,.lua,-settings.lua}
./uninstall.sh --purge-quickshell   # dodatkowo usuwa Quickshell zbudowany przez install.sh
```

| Opcja | Opis |
|---|---|
| `--purge-quickshell` | Usuwa pliki Quickshell wg manifestu CMake (`~/.local/state/hyprshell/`) lub pakiet apt `quickshell` |
| `--keep-hypr` | Nie zmienia `~/.config/hypr` |
| `--yes`, `-y` | Bez pytań |
| `--dry-run` | Pokazuje, co zostałoby usunięte, niczego nie zmienia |

Zależności apt nie są usuwane. Odinstalować można też z TUI (`./install.sh` → **Odinstaluj**).

## Rozwiązywanie problemów

- **Logi**: `qs log -c hyprshell` (lub uruchom `qs -c hyprshell` w terminalu).
- **Restart powłoki**: `SUPER` + `SHIFT` + `R` albo `qs kill -c hyprshell; qs -c hyprshell -n -d`.
- **Brak ikon w launcherze** (same kafelki z literami): brak motywu ikon. Sprawdź
  `ls /usr/share/icons`; doinstaluj `sudo apt install adwaita-icon-theme hicolor-icon-theme`
  albo zmień `//@ pragma IconTheme …` w `~/.config/quickshell/hyprshell/shell.qml` na
  motyw, który masz (pragma musi być przed pierwszym `import`), i uruchom powłokę od nowa
  (`qs kill -c hyprshell; qs -c hyprshell -n -d`).
  Pojedyncza aplikacja bez ikony zwykle po prostu nie ma jej w żadnym motywie – zostaje kafelek.
- **Skrót nie działa**: sprawdź `hyprctl binds | grep hyprshell` (czy plik jest dołączony)
  i czy inny bind nie zajmuje tej samej kombinacji; ręcznie:
  `qs -c hyprshell ipc call shell toggleCheatsheet`. Po aktualizacji repo uruchom ponownie
  `./install.sh`, żeby wgrać nowe `hyprshell.conf`/`.lua`.
- **Brak ikon / kwadraciki w pasku**: sprawdź `fc-list | grep -i "JetBrainsMono Nerd"`;
  w razie potrzeby `fc-cache -f` lub ponów instalację bez `--no-fonts`. Tekst nie jest
  krojem Inter: `fc-list | grep -i inter`, ewentualnie `sudo apt install fonts-inter`.
- **Kwadraty zamiast ikon po zmianie czcionki**: w panelu ustawień wybrano czcionkę
  o stałej szerokości, która nie jest Nerd Font – wybierz pozycję „Domyślna” albo inną
  czcionkę z „Nerd Font” w nazwie (albo `qs -c hyprshell ipc call settings set monoFont '""'`).
- **Rogi okien wracają do starej wartości**: jeśli w `hyprland.conf` masz własne
  `decoration:rounding`, a w panelu wybrano wartość, wygrywa panel (ponawia ją po każdym
  przeładowaniu). Kliknij „Z konfiguracji” w panelu, żeby oddać to Hyprlandowi.
- **Panele bez rozmycia**: sprawdź `hyprctl layers` (przestrzenie nazw `hyprshell-*`),
  czy `hyprshell.conf`/`.lua` jest dołączony i czy w `decoration` jest włączony `blur`.
  Błąd konfiguracji przy `layerrule` oznacza starszego Hyprlanda – uruchom ponownie
  `./install.sh` (dobierze składnię) albo odkomentuj w `hyprshell.conf` linie dla ≤ 0.52.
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
