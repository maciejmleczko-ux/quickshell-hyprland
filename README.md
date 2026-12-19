# hyprshell

Lekka powłoka pulpitu (pasek, launcher, powiadomienia, OSD, menu zasilania) dla
[Hyprlanda](https://hypr.land), napisana w QML na silniku
[Quickshell](https://quickshell.org). Instalator jest przygotowany pod **Ubuntu**.

![Zrzut ekranu hyprshell](docs/screenshot.png)
<!-- TODO: dodaj zrzut ekranu do docs/screenshot.png -->

## Funkcje

- **Pasek** (na każdym monitorze): obszary robocze Hyprlanda, tytuł aktywnego okna,
  zegar, zasobnik systemowy (tray), głośność (PipeWire), sieć (`nmcli`),
  bateria (UPower), przełącznik „nie przeszkadzać”, przycisk zasilania.
- **Launcher aplikacji** z wyszukiwaniem (pliki `.desktop`).
- **Powiadomienia**: hyprshell *sam jest demonem powiadomień*
  (`org.freedesktop.Notifications`), z trybem DND.
- **OSD** głośności i jasności.
- **Menu zasilania**: blokada (`loginctl lock-session` / `hyprlock`), wylogowanie,
  uśpienie, restart, wyłączenie (`systemctl`).
- **IPC** – wszystko da się sterować z terminala i skrótów Hyprlanda.
- Motyw w jednym pliku: `common/Theme.qml`.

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
| `XF86AudioRaiseVolume` / `LowerVolume` | Głośność +/− (z OSD) |
| `XF86AudioMute` | Wycisz |
| `XF86MonBrightnessUp` / `Down` | Jasność +/− (z OSD) |

Klawisze multimedialne działają też przy zablokowanym ekranie.

## Dostosowywanie

Kolory, czcionki i rozmiary są w jednym pliku:

```
~/.config/quickshell/hyprshell/common/Theme.qml
```

Np. zmiana czcionki: `readonly property string font: "JetBrainsMono Nerd Font"`.
Quickshell przeładowuje konfigurację automatycznie po zapisaniu pliku.
Uwaga: ponowne `./install.sh` zrobi kopię zapasową Twojej zmodyfikowanej konfiguracji
i wgra wersję z repo – najlepiej edytuj `config/` w sklonowanym repo i instaluj ponownie.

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
