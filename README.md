<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo/luashell-logo.svg">
  <source media="(prefers-color-scheme: light)" srcset="assets/logo/luashell-logo-light.svg">
  <img alt="luashell" src="assets/logo/luashell-logo.svg" width="420">
</picture>

**Dynamic Island shell dla Hyprlanda** – pasek, launcher, powiadomienia, tapety i widżety w QML

[![Licencja: MIT](https://img.shields.io/badge/licencja-MIT-89b4fa?style=flat-square)](LICENSE)
[![Hyprland 0.53+](https://img.shields.io/badge/Hyprland-0.53%2B-cba6f7?style=flat-square)](https://hypr.land)
[![Quickshell 0.3](https://img.shields.io/badge/Quickshell-0.3-f5c2e7?style=flat-square)](https://quickshell.org)
[![Dystrybucje](https://img.shields.io/badge/dystrybucje-Ubuntu%20·%20Debian%20·%20Arch%20·%20Fedora%20·%20openSUSE%20·%20Void-a6e3a1?style=flat-square)](#obsługiwane-dystrybucje)

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh)
```

</div>

**luashell** to lekka powłoka pulpitu (pasek, launcher, powiadomienia, OSD, menu zasilania) dla
[Hyprlanda](https://hypr.land), napisana w QML na silniku
[Quickshell](https://quickshell.org), z integracją z Hyprlandem w Lua (`luashell.lua`) albo
hyprlangu (`luashell.conf`). Instalator obsługuje **Ubuntu** (pełne wsparcie) oraz,
eksperymentalnie, Debiana, Mint/Pop!_OS, Arch (i pochodne), Fedorę, openSUSE i Void –
zob. [Obsługiwane dystrybucje](#obsługiwane-dystrybucje).

Jedno polecenie powyżej uruchamia interaktywny instalator w terminalu – szczegóły w [Instalacja](#instalacja).

> **Nowa nazwa.** Do wersji 0.4 projekt nazywał się *hyprshell*. Instalator sam przenosi starą
> instalację (zob. [Aktualizacja z hyprshell](#aktualizacja-z-hyprshell-04-i-starsze)). Repozytorium nadal jest pod
> adresem `maciejmleczko-ux/quickshell-hyprland`; jeśli zmieni nazwę na `…/luashell`, GitHub
> przekieruje stare adresy (także `git pull` i polecenie instalacji).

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
- **Edycja pulpitu i widżety**: 22 widżety do ułożenia na pulpicie – zegary (analogowe,
  cyfrowy, słowny po polsku, klapkowy, światowy), statystyki systemu (CPU, RAM, dysk, sieć,
  temperatura, bateria, czas pracy, przegląd), wizualizery muzyki (słupki, fala, okładka
  w pierścieniu widma), „Teraz gra”, pogoda, kalendarz, karteczki i GitHub. Galeria z podglądem
  na żywo, przeciąganie z przyciąganiem do siatki i prowadnic, skalowanie, opcje każdego widżetu
  (zob. [Edycja pulpitu i widżety](#edycja-pulpitu-i-widżety)).
- **Powitanie przy pierwszym uruchomieniu**: wyspa wita po imieniu, a kilka kart pomaga wybrać
  motyw, styl paska i skalę oraz pokazuje najważniejsze skróty (zob. [Pierwsze uruchomienie](#pierwsze-uruchomienie)).
- **Panel multimediów**: winyl z okładką, pasek przewijania, korektor (cava) i
  zsynchronizowane teksty piosenek (zob. [Panel multimediów](#panel-multimediów)).
- **Aplikacje na pasku** obok kropek obszarów roboczych – oryginalne ikony otwartych okien
  bieżącego obszaru (albo monitora / wszystkich), podświetlona aktywna aplikacja, licznik
  okien, menu pod prawym przyciskiem (zob. [Aplikacje na pasku](#aplikacje-na-pasku)).
- **Dock** (domyślnie wyłączony) z przypiętymi i uruchomionymi aplikacjami, z autoukrywaniem
  (zob. [Dock](#dock)).
- **Launcher aplikacji** z wyszukiwaniem (pliki `.desktop`), ikonami aplikacji
  (oryginalne ikony aplikacji, zapasowo kafelek z inicjałem) i kategorią.
- **Powiadomienia**: luashell *sam jest demonem powiadomień*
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
- **Przezroczystość okien** – wszystkich (aktywne / nieaktywne / pełny ekran, przyciemnianie)
  albo pojedynczych aplikacji, z podglądem na żywo; `SUPER` + `CTRL` + `O` – bieżące okno
  nieprzezroczyste (zob. [Przezroczystość okien](#przezroczystość-okien)).
- **Terminal i znak zachęty** – motyw kitty z palety powłoki (albo dowolnego motywu),
  czcionka, przezroczystość, kursor, karty i 6 stylów znaku zachęty z podglądem dla
  bash / zsh / fish / starship (zob. [Terminal (kitty) i znak zachęty](#terminal-kitty-i-znak-zachęty)).
- **IPC** – wszystko da się sterować z terminala i skrótów Hyprlanda.
- **Lekka**: panele ładowane dopiero przy otwarciu, próbkowanie tylko tego, co widać, i **tryb
  oszczędny** (automatycznie na baterii) – zob. [Wydajność](#wydajność).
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

- **Hyprland** (instalator doinstaluje go, jeśli go brak, a jest w oficjalnym repozytorium
  – patrz tabela niżej; `--without-hyprland` wyłącza to zachowanie),
- **Quickshell ≥ 0.3** – z pakietu dystrybucji, z COPR (Fedora), z AUR albo budowany przez
  instalator ze źródeł (tag `v0.3.2`); do budowy potrzebne jest **Qt ≥ 6.6** i
  `wayland-protocols` ≥ 1.41,
- `sudo`, `git`, `curl` (brakujące `git`/`curl` doinstaluje `bootstrap.sh` – po pytaniu).

Ubuntu w szczegółach:

| Ubuntu | Status | Uwagi |
|---|---|---|
| 24.04 LTS (noble) | ❌ nieobsługiwane | Qt 6.4.2 (Quickshell wymaga ≥ 6.6), brak pakietu `hyprland` |
| 24.10 (oracular) | ❌ nieobsługiwane | EOL; `wayland-protocols` 1.36 (wymagane ≥ 1.41) |
| 25.04 (plucky) | ⚠️ działa, EOL | Qt 6.8, Hyprland 0.41.2 z repo, brak `hyprlock` |
| 25.10 (questing) | ⚠️ działa, EOL | Qt 6.9, Hyprland 0.41.2 z repo, brak `hyprlock` |
| **26.04 LTS (resolute)** | ✅ zalecane | Qt 6.10, Hyprland 0.53, `hyprlock` w repo; Quickshell budowany ze źródeł |
| 26.10 (stonking) | ✅ | `quickshell` dostępny w apt (0.3.0) – instalator używa pakietu |

Instalowane zależności (na Ubuntu/Debianie przez apt; inne dystrybucje – odpowiedniki z
[`scripts/distros.sh`](scripts/distros.sh)): moduły QML Qt 6 (`qml6-module-qtquick*`,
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
Pakiety opcjonalne, których repozytorium nie ma, są pomijane (z informacją w logu).

## Obsługiwane dystrybucje

Instalator rozpoznaje dystrybucję po `/etc/os-release` (`ID`, `ID_LIKE`, `VERSION_ID`,
`UBUNTU_CODENAME`) i dobiera menedżer pakietów, nazwy pakietów i sposób instalacji Quickshell.
TUI pokazuje wykrytą rodzinę i poziom wsparcia (**Pełne** / **Eksperymentalne** / **Brak**).

> **Uczciwie:** instalator powstał pod Ubuntu 26.04/26.10. Pozostałe dystrybucje są
> **eksperymentalne (nietestowane)** – nie były uruchamiane na prawdziwym systemie, przechodzą
> tylko testy symulacji (`bash tests/distros.sh`: `--dry-run` i atrapy menedżerów pakietów),
> a nazwy części pakietów nie zostały sprawdzone na żywym systemie. Problemy zgłaszaj w Issues.

| Dystrybucja | Wersje | Hyprland | Quickshell | Poziom wsparcia | Uwagi |
|---|---|---|---|---|---|
| **Ubuntu** | 26.04 LTS, 26.10 | universe (0.53 / 0.56) | build ze źródeł (26.04) / apt 0.3.0 (26.10) | ✅ Pełne | główna platforma; 25.04/25.10 działają (EOL), 24.04 nie |
| Linux Mint, Pop!_OS, elementary, Zorin | z bazą Ubuntu 26.04+ | jak Ubuntu | jak Ubuntu | ⚠️ Eksperymentalne (nietestowane) | mapowanie przez `UBUNTU_CODENAME`; Mint 22.x (baza 24.04) – ❌ |
| **Debian** | 13 (trixie) + backports, 14/testing, sid | `trixie-backports` (0.55) / repo (0.57) | `trixie-backports` (0.3.0) / repo (0.3.2) | ⚠️ Eksperymentalne (nietestowane) | Debian 13: włącz `trixie-backports`; 12 – ❌ (Qt 6.4) |
| **Arch Linux** + EndeavourOS, CachyOS, Manjaro, Garuda | rolling | `[extra]` | `[extra]` (0.3.2); AUR jako zapas | ⚠️ Eksperymentalne (nietestowane) | `pacman -Syu --needed`; bez pakietu w repo → `yay`/`paru` (`--aur-helper`) albo build |
| **Fedora** | 42+ (testowane w symulacji: 44) | COPR `lionheartp/Hyprland` (tylko z `--with-hyprland`) | COPR `errornointernet/quickshell` | ⚠️ Eksperymentalne (nietestowane) | pakiet `quickshell` w Fedorze to 0.2.1 – za stary; `--no-copr` → build ze źródeł |
| **openSUSE** | Tumbleweed, Slowroll | repo OSS | pakiet, jeśli jest w repo; inaczej build | ⚠️ Eksperymentalne (nietestowane) | Leap – ❌ (brak Hyprlanda) |
| **Void Linux** | rolling | ❌ tylko zewnętrzne repo (instrukcja niżej) | pakiet, jeśli jest w repo; inaczej build | ⚠️ Eksperymentalne (nietestowane) | Hyprlanda instalujesz sam |
| **NixOS** | 26.05+ | nixpkgs | nixpkgs `quickshell` | ❌ Brak (instrukcja) | instalator wypisuje konfigurację i kończy; potem `./install.sh --no-deps` |
| **Gentoo** | – | hyproverlay | GURU `gui-apps/quickshell` | ❌ Brak (instrukcja) | jw. |
| inne (Alpine, RHEL, …) | – | – | build ze źródeł | ❌ Brak | tylko `--force` (bez instalacji pakietów) albo `--no-deps` |

Polecenia, których używa instalator (zawsze po potwierdzeniu, bez `--yes`; `--dry-run`
wypisuje pełną listę pakietów dla Twojej dystrybucji):

| Rodzina | Instalacja pakietów | Quickshell |
|---|---|---|
| Ubuntu / Debian | `sudo apt-get install -y …` (Debian 13: `-t trixie-backports` dla `quickshell`, `hyprland`) | `apt` albo build |
| Arch | `sudo pacman -Syu --needed --noconfirm …` (pełna aktualizacja – bez częściowych aktualizacji) | `pacman`, AUR (`yay`/`paru -S --needed --noconfirm quickshell`) albo build |
| Fedora | `sudo dnf install -y …` | `sudo dnf copr enable -y errornointernet/quickshell` (pytanie) albo build |
| openSUSE | `sudo zypper --non-interactive install …` | `zypper` albo build |
| Void | `sudo xbps-install -Sy …` | `xbps` albo build |

Symulacja innej dystrybucji (np. przed instalacją albo do zgłoszenia błędu):

```bash
LUASHELL_OS_RELEASE=tests/os-release/fedora-44 ./install.sh --dry-run --yes
```

### Uwagi dla poszczególnych dystrybucji

**Arch i pochodne** – `quickshell` i `hyprland` są w `[extra]`. Jeśli Twoje lustro (np. Manjaro
stable) jeszcze nie ma pakietu `quickshell`, instalator użyje helpera AUR (`yay` albo `paru`,
wybór: `--aur-helper paru`), a bez helpera zbuduje Quickshell ze źródeł.

**Fedora** – Hyprlanda nie ma w oficjalnych repozytoriach od F43; `./install.sh --with-hyprland`
włączy (po pytaniu) COPR `lionheartp/Hyprland` polecany przez wiki Hyprlanda. Ręcznie:

```bash
sudo dnf copr enable lionheartp/Hyprland && sudo dnf install hyprland
sudo dnf copr enable errornointernet/quickshell && sudo dnf install quickshell
```

**Debian 13** – włącz backports przed instalacją:

```bash
echo 'deb http://deb.debian.org/debian trixie-backports main' | sudo tee /etc/apt/sources.list.d/backports.list
sudo apt update
```

**Void Linux** – Hyprland tylko z repozytorium społeczności
([blackhole-vl](https://github.com/Event-Horizon-VL/blackhole-vl), za wiki Hyprlanda):

```bash
sudo cp /usr/share/xbps.d/00-repository-main.conf /etc/xbps.d/
sudo sed -i "1i repository=https://mirror.black-hole.dev/$(xbps-uhelper arch)" /etc/xbps.d/00-repository-main.conf
sudo xbps-install -S hyprland xdg-desktop-portal-hyprland
```

**NixOS** – instalator nie zmienia systemu; dodaj do `configuration.nix` i `sudo nixos-rebuild switch`:

```nix
programs.hyprland.enable = true;
environment.systemPackages = with pkgs; [
  quickshell cava brightnessctl libnotify zenity
  inter jetbrains-mono nerd-fonts.jetbrains-mono papirus-icon-theme
  kdePackages.qt5compat kdePackages.qtsvg sound-theme-freedesktop
];
services.upower.enable = true;
hardware.bluetooth.enable = true;
networking.networkmanager.enable = true;
```

Potem `./install.sh --no-deps --hypr-config` (tylko pliki w katalogu domowym).

**Gentoo** – Quickshell jest w nakładce GURU (`~amd64`/`~arm64`), Hyprland w hyproverlay:

```bash
sudo eselect repository enable guru hyproverlay
sudo emaint sync -r guru && sudo emaint sync -r hyproverlay
echo 'gui-apps/quickshell ~amd64' | sudo tee /etc/portage/package.accept_keywords/quickshell
sudo emerge --ask gui-wm/hyprland gui-apps/quickshell gui-apps/hyprlock media-sound/cava \
    app-misc/brightnessctl x11-libs/libnotify media-fonts/inter media-fonts/jetbrains-mono
./install.sh --no-deps --hypr-config
```

**Inna dystrybucja** – zainstaluj Hyprlanda i Quickshell (≥ 0.3) samodzielnie, potem
`./install.sh --no-deps`. `./install.sh --force` spróbuje zbudować Quickshell ze źródeł bez
instalowania pakietów i wypisze, czego potrzebuje (kompilator C++, cmake, ninja, Qt ≥ 6.6
z nagłówkami prywatnymi, CLI11, wayland-protocols, pipewire, pam, polkit, jemalloc, …).

Źródła informacji o pakietach (stan na 2026-12): [instalacja Quickshell](https://quickshell.org/docs/master/guide/install-setup),
[BUILD.md](https://github.com/quickshell-mirror/quickshell/blob/master/BUILD.md),
[Arch: quickshell](https://archlinux.org/packages/extra/x86_64/quickshell/),
[Debian: quickshell](https://tracker.debian.org/pkg/quickshell), [Debian: hyprland](https://tracker.debian.org/pkg/hyprland),
[Fedora: quickshell](https://packages.fedoraproject.org/pkgs/quickshell/quickshell/),
[Gentoo GURU](https://gpo.zugaina.org/gui-apps/quickshell),
[wiki Hyprlanda – instalacja](https://wiki.hypr.land/Getting-Started/Installation/).
Pełna lista z komentarzami: nagłówek [`scripts/distros.sh`](scripts/distros.sh).

## Instalacja

### Jednym poleceniem (zalecane)

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh)
```

Polecenie pobiera [`bootstrap.sh`](bootstrap.sh), który:

1. sprawdza, czy są `git` i `curl` (jeśli nie – proponuje instalację menedżerem pakietów
   Twojej dystrybucji: `apt-get`, `pacman`, `dnf`, `zypper` albo `xbps-install`; na NixOS
   i Gentoo podpowiada polecenie),
2. klonuje repozytorium (płytko, `--depth 1`) do `~/.local/share/luashell/src`
   albo aktualizuje istniejącą kopię,
3. uruchamia **interaktywny instalator (TUI)** – czysty bash, bez dodatkowych pakietów.

![Instalator TUI](docs/tui.jpg)

W TUI wybierasz w menu **Zainstaluj / Zaktualizuj / Odinstaluj**, potem:

- nagłówek – wykryta dystrybucja, rodzina / menedżer pakietów i poziom wsparcia
  (**Pełne** / **Eksperymentalne** / **Brak**, zob. [Obsługiwane dystrybucje](#obsługiwane-dystrybucje));
- **Co zainstalować?** – zależności (menedżer pakietów dystrybucji), Quickshell (pakiet, COPR
  lub build ze źródeł), czcionki, konfigurację powłoki, domyślne tapety, dołączenie do
  `hyprland.conf` / `hyprland.lua` oraz – gdy Hyprlanda jeszcze nie ma – sam **Hyprland**
  (na NixOS/Gentoo zależności są wyłączone: instalujesz je ręcznie);
- **Opcje** – źródło Quickshell (auto / zawsze ze źródeł), styl paska (wyspa / płaski) i motyw
  startowy (14 motywów z podglądem palety);
- **Podsumowanie** – lista kroków (z poleceniem menedżera pakietów, np.
  `sudo pacman -Syu --needed …`) i dokładne polecenie `install.sh`, które zostanie uruchomione;
- **instalacja** z paskiem postępu i podglądem logu (`~/.cache/luashell/install.log`); hasło
  `sudo` podajesz raz, na początku.

Klawisze: `↑↓` / `j k` – ruch, `spacja` – zaznacz, `a` – wszystko, `←→` / `Tab` – kolumna lub
przycisk, `Enter` – dalej, `Esc` – wstecz, `q` – wyjście. TUI wymaga terminala co najmniej
80×24, szanuje `NO_COLOR`, a przy `TERM=dumb` przechodzi na zwykłe pytania.

Bez TUI (np. w skrypcie) – opcje po `--` trafiają prosto do `install.sh`:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/maciejmleczko-ux/quickshell-hyprland/main/bootstrap.sh) -- --yes --hypr-config
```

Działa też `curl -fsSL …/bootstrap.sh | bash` (klawisze są wtedy czytane z `/dev/tty`).
Zmienne: `LUASHELL_REF` (gałąź/tag, domyślnie `main`), `LUASHELL_DIR` (katalog na źródła).
Chcesz najpierw zobaczyć, co się stanie? `LUASHELL_TUI_DEMO=1` przed `bash` uruchamia TUI
w trybie symulacji (`install.sh --dry-run`) – nic nie zostanie zmienione.

### Ręcznie (git clone)

```bash
git clone https://github.com/maciejmleczko-ux/quickshell-hyprland.git
cd quickshell-hyprland
./install.sh                 # bez opcji: interaktywny instalator (TUI)
./install.sh --hypr-config   # z opcjami: klasyczny, skryptowalny instalator
```

Skrypt nie może być uruchomiony jako root – sam poprosi o `sudo` przy instalacji pakietów
i Quickshell. Budowa Quickshell trwa zwykle kilka–kilkanaście minut.

Po instalacji zaloguj się ponownie do sesji Hyprland albo uruchom powłokę ręcznie:

```bash
qs -c luashell -n -d
```

### Co robi instalator

1. Sprawdza `/etc/os-release` (dystrybucja, rodzina, wersja), a przy budowie ze źródeł –
   wersję Qt i `wayland-protocols` w repo.
2. Instaluje zależności menedżerem pakietów dystrybucji (Ubuntu: `apt`, repozytorium
   *universe*; zob. [Obsługiwane dystrybucje](#obsługiwane-dystrybucje)), a gdy brak
   Hyprlanda i jest w oficjalnym repo – także `hyprland`.
3. Instaluje Quickshell: z pakietu (≥ 0.3), jeśli repozytorium go ma, z COPR (Fedora),
   z AUR (Arch bez pakietu w repo, gdy jest `yay`/`paru`), w przeciwnym razie
   klonuje [quickshell](https://git.outfoxxed.me/quickshell/quickshell)
   (mirror: `github.com/quickshell-mirror/quickshell`) do `~/.cache/luashell/quickshell-src`,
   buduje (`cmake -GNinja -DCMAKE_BUILD_TYPE=RelWithDebInfo`) i instaluje do `/usr/local`.
   Pomija ten krok, jeśli `qs` już jest (chyba że `--rebuild`).
4. Jeśli znajdzie instalację spod starej nazwy *hyprshell*, przenosi ją na `luashell`
   (zob. [Aktualizacja z hyprshell](#aktualizacja-z-hyprshell-04-i-starsze)).
5. Kopiuje `config/` do `~/.config/quickshell/luashell` (istniejący katalog trafia do kopii
   `…luashell.bak-RRRRMMDD-GGMMSS`) oraz plik `VERSION` z repozytorium obok `shell.qml`.
6. Kopiuje `hypr/luashell.conf` i `hypr/luashell.lua` do `~/.config/hypr/` i tworzy pusty
   `~/.config/hypr/luashell-settings.conf` (zarządzany przez panel ustawień) – tylko gdy go nie ma.
7. Z `--hypr-config` dopisuje dołączenie do Twojej konfiguracji Hyprlanda (z kopią zapasową).
8. Tworzy `~/Pictures/Wallpapers` i, jeśli katalog jest pusty, kopiuje do niego domyślne tapety;
   ostrzega, gdy działa (lub jest w autostarcie) `hyprpaper`/`swww`/`swaybg`.

Skrypt jest idempotentny – można go uruchamiać wielokrotnie (np. po `git pull`).

### Drzewo plików po instalacji

Instalator zawsze kopiuje **oba** pliki integracji (`luashell.conf` i `luashell.lua`),
a Hyprland używa tego, który pasuje do Twojej konfiguracji:

- **Hyprland ≤ 0.54 (hyprlang, `hyprland.conf`)**: działa `luashell.conf`, dołączony linią
  `source = ~/.config/hypr/luashell.conf`.
- **Hyprland 0.55+ (Lua, `hyprland.lua`)**: działa `luashell.lua`, dołączony linią
  `require("luashell")`.

```text
~/.config/
├── hypr/
│   ├── hyprland.conf            # Twoja konfiguracja (hyprlang) – z --hypr-config dopisane:
│   │                            #   source = ~/.config/hypr/luashell.conf    (+ kopia .bak-DATA)
│   ├── hyprland.lua             # …albo Twoja konfiguracja Lua (0.55+) – dopisane:
│   │                            #   require("luashell")                      (+ kopia .bak-DATA)
│   ├── luashell.conf            # skróty, autostart `qs -c luashell`, rozmycie warstw (hyprlang)
│   ├── luashell.lua             # to samo dla konfiguracji Lua
│   ├── luashell-settings.conf   # hyprlang: generowany przez panel Ustawień → Okna (rogi, przezroczystość,
│   │                            #   przyciemnianie, reguły aplikacji); instalator tworzy pusty, nie nadpisuje
│   └── luashell-settings.lua    # to samo dla konfiguracji Lua (hl.config + hl.window_rule)
├── kitty/                       # tylko po „Zastosuj” w Ustawienia → Terminal:
│   ├── kitty.conf               #   na końcu blok „# >>> luashell >>>” z `include luashell.conf`
│   │                            #   (kopia przed pierwszą zmianą: kitty.conf.bak-luashell)
│   └── luashell.conf            #   motyw (16 kolorów ANSI), czcionka, przezroczystość, kursor, karty
├── foot/                        # …jeśli jest foot:
│   ├── foot.ini                 #   na początku blok „# >>> luashell >>>” z `include=…`
│   └── luashell-colors.ini      #   kolory i przezroczystość
├── fish/conf.d/luashell-prompt.fish   # znak zachęty dla fish (zamiast wpisu w rc)
├── quickshell/
│   └── luashell/                # sama powłoka (kopia config/ z repo)
│       ├── shell.qml            #   punkt wejścia: qs -c luashell
│       ├── VERSION              #   wersja powłoki (O programie, powitanie)
│       ├── common/              #   Theme.qml (kolory, czcionki, skala), ShellState.qml
│       ├── services/            #   Settings, ThemeService, Wallpaper, Media, Weather, …
│       ├── modules/             #   island, launcher, settings, wallpaper, sidebar, media, …
│       │   └── desktop/widgets/ #   widżety pulpitu (zegary, system, wizualizery, …)
│       ├── themes/              #   14 wbudowanych motywów (*.json)
│       └── assets/wallpapers/   #   tapety dobrane do motywów
└── luashell/
    ├── settings.json            # ustawienia (panel Ustawień, SUPER+,)
    ├── themes/                  # (opcjonalnie) Twoje własne motywy *.json
    └── prompt/                  # znak zachęty (Ustawienia → Terminal, po „Zastosuj”):
        ├── prompt.bash          #   PS1 (truecolor, gałąź git, status)
        ├── prompt.zsh           #   PROMPT (precmd)
        ├── prompt.fish          #   fish_prompt
        └── starship.toml        #   gdy jest starship (STARSHIP_CONFIG – Twój starship.toml bez zmian)

~/.bashrc  albo  ~/.zshrc        # po „Zastosuj” znaku zachęty: blok „# >>> luashell >>>” z jedną linią
                                 #   `[ -f …/prompt.bash ] && . …/prompt.bash` (+ kopia .bak-luashell)

~/.local/state/luashell/
├── theme.json                   # wybrany motyw i tryb („Z tapety”)
├── wallpaper.json               # bieżąca tapeta, ostatnie, pokaz slajdów
├── notes.json                   # notatki z panelu bocznego
├── timers.json                  # minutnik / stoper / Pomodoro
├── welcome.json                 # powitanie pokazane (pierwsze uruchomienie)
└── github-<user>-<rok>.json     # pamięć podręczna widżetu GitHub

~/.cache/luashell/
├── install.log                  # log instalatora (TUI); poprzedni: install.log.1
├── wallpaper-colors.json        # kolory tapet (filtr kolorów w karuzeli)
└── quickshell-src/              # źródła Quickshell, gdy jest budowany ze źródeł

~/.local/share/
├── luashell/src/                # repo pobrane przez bootstrap.sh (instalacja jednym poleceniem)
└── fonts/JetBrainsMonoNerd/     # JetBrainsMono Nerd Font (ikony paska)

~/Pictures/Wallpapers/           # domyślne tapety (kopiowane tylko do pustego katalogu)

/usr/local/bin/qs                # Quickshell zbudowany ze źródeł (z pakietu/COPR/AUR: /usr/bin/qs)
```

Wszystko, co powłoka dopisuje do Twoich plików (`kitty.conf`, `foot.ini`, `~/.bashrc`,
`~/.zshrc`), jest między znacznikami `# >>> luashell >>>` … `# <<< luashell <<<` –
„Przywróć” w panelu i `uninstall.sh` usuwają dokładnie ten blok.

Pliki w `~/.config/quickshell/luashell`, `luashell.conf` i `luashell.lua` są nadpisywane
przy każdej instalacji/aktualizacji (stara wersja powłoki trafia do kopii `.bak-DATA`).
Własne zmiany trzymaj w `hyprland.conf` / `hyprland.lua`, `settings.json` i
`~/.config/luashell/themes/`.

### Aktualizacja z hyprshell (0.4 i starsze)

Do wersji 0.4 projekt nazywał się **hyprshell**. Wystarczy zwykła aktualizacja (TUI →
**Zainstaluj**/**Zaktualizuj**, `./install.sh --no-deps` albo polecenie z `bootstrap.sh` –
ten ostatni sam przenosi źródła z `~/.local/share/hyprshell/src`). Instalator wykrywa starą
instalację i przenosi ją na nową nazwę (z kopiami zapasowymi `*.bak-DATA` wszystkiego, co edytuje):

| Było (hyprshell) | Jest (luashell) |
|---|---|
| `~/.config/hyprshell/` (settings.json, motywy, prompt) | `~/.config/luashell/` – przeniesione |
| `~/.local/state/hyprshell/`, `~/.cache/hyprshell/` | `~/.local/state/luashell/`, `~/.cache/luashell/` – przeniesione (powitanie się nie powtarza) |
| `~/.config/quickshell/hyprshell/`, `qs -c hyprshell` | `~/.config/quickshell/luashell/`, `qs -c luashell` – stara kopia jako `hyprshell.bak-DATA` |
| `hypr/hyprshell.conf` / `.lua` | `hypr/luashell.conf` / `.lua` – stare pliki jako `.bak-DATA` |
| `hypr/hyprshell-settings.conf` / `.lua` (panel Okna) | `hypr/luashell-settings.*` – przeniesione |
| `source = …/hyprshell.conf`, `require("hyprshell")`, `qs -c hyprshell …`, `HYPRSHELL_*` w `hyprland.conf` / `.lua` | zamienione na `luashell` (kopia pliku obok) |
| kitty `hyprshell.conf`, foot `hyprshell-colors.ini`, fish `hyprshell-prompt.fish`, bloki `# >>> hyprshell >>>` w `kitty.conf` / `foot.ini` / `~/.bashrc` / `~/.zshrc` | nazwy i bloki `luashell` |
| tapety `hyprshell-*.jpg` (w `~/Pictures/Wallpapers` i zapisane ścieżki) | `luashell-*.jpg` (Twoje własne pliki bez zmian) |

Działająca instancja `qs -c hyprshell` jest zatrzymywana – uruchom nową: `qs -c luashell -n -d`
(albo zaloguj się ponownie). `./install.sh --dry-run` pokazuje migrację bez zmian na dysku.
Stare zmienne `HYPRSHELL_*` (np. `HYPRSHELL_UI_SCALE`, `HYPRSHELL_REF`) nadal działają jako
zamienniki `LUASHELL_*`, a `uninstall.sh` usuwa pliki obu nazw.

## Opcje `install.sh`

| Opcja | Opis |
|---|---|
| `--help` | Pomoc |
| `--no-deps` | Tylko kopiuje konfigurację (bez pakietów, budowania i czcionek) |
| `--no-build` | Nie instaluje/nie buduje Quickshell (zależności runtime nadal z menedżera pakietów) |
| `--rebuild` | Buduje Quickshell ponownie, nawet jeśli `qs` istnieje |
| `--from-source` | Buduje ze źródeł nawet tam, gdzie dystrybucja ma pakiet `quickshell` |
| `--quickshell-ref <tag\|gałąź>` | Wersja Quickshell (domyślnie `v0.3.2`; `latest` = najnowszy tag) |
| `--with-hyprland` | Instaluje Hyprlanda, jeśli go brak – także tam, gdzie wymaga to COPR (Fedora, po pytaniu) |
| `--without-hyprland` | Nigdy nie instaluje Hyprlanda (domyślnie: instaluje, gdy go brak, a jest w oficjalnym repo) |
| `--aur-helper yay\|paru` | Arch: helper AUR, gdy repozytorium nie ma pakietu `quickshell` (domyślnie wykryty `yay`/`paru`; bez helpera – build) |
| `--no-copr` | Fedora: nie włącza repozytoriów COPR (Quickshell budowany ze źródeł, Hyprland – sam) |
| `--hypr-config` | Dopisuje `source = …/luashell.conf` do `hyprland.conf` lub `require("luashell")` do `hyprland.lua` |
| `--no-fonts` | Nie pobiera JetBrainsMono Nerd Font |
| `--no-apt`, `--no-packages` | Pomija menedżer pakietów i instalację Quickshell (czcionki i konfiguracja – tak) |
| `--no-config` | Nie kopiuje konfiguracji powłoki ani `luashell.conf`/`.lua` |
| `--no-wallpapers` | Nie kopiuje domyślnych tapet do `~/Pictures/Wallpapers` |
| `--bar-style island\|flat` | Styl paska na start (zapisywany w `settings.json`, scalany z istniejącym) |
| `--theme <id>` | Motyw startowy, np. `tokyo-night` (lista: `config/themes/*.json`) |
| `--log <plik>` | Dopisuje całe wyjście instalatora do pliku |
| `--dry-run` | Symulacja: pokazuje kroki i pełne polecenia menedżera pakietów dla wykrytej dystrybucji, niczego nie zmienia (też `LUASHELL_DRY_RUN=1`) |
| `--yes`, `-y` | Tryb nieinteraktywny |
| `--force` | Pozwala na nieobsługiwaną dystrybucję/wersję (nieznana dystrybucja: build Quickshell bez instalacji pakietów) |
| `--tui` / `--no-tui` | Wymusza / wyłącza interaktywny instalator (bez opcji TUI startuje samo w terminalu) |

Zmienne środowiskowe: `LUASHELL_QS_REPO` (repo Quickshell), `LUASHELL_PREFIX`
(domyślnie `/usr/local`), `LUASHELL_JOBS` (wątki kompilacji – zmniejsz przy małej ilości RAM),
`LUASHELL_OS_RELEASE` (inny plik os-release – symulacja innej dystrybucji, np.
`tests/os-release/arch`), `LUASHELL_SUDO` (polecenie zamiast `sudo`). Każda z nich działa też pod starą
nazwą `HYPRSHELL_*` (sprzed 0.5.0).

Testy instalatora (bez roota i sieci, nic poza katalogiem tymczasowym):
`bash tests/distros.sh` – wykrywanie dystrybucji, `--dry-run` dla każdej rodziny i prawdziwa
ścieżka instalacji z atrapami `apt`/`pacman`/`dnf`/`zypper`/`xbps`.

## Integracja z Hyprlandem

Hyprland od wersji 0.55 domyślnie używa konfiguracji w **Lua** (`hyprland.lua`);
starsze wersje (np. 0.41 i 0.53 z Ubuntu 25.x/26.04) – `hyprland.conf`. Repo zawiera oba warianty:

- `hyprland.conf` → dodaj `source = ~/.config/hypr/luashell.conf`
- `hyprland.lua` → dodaj `require("luashell")`

Oprócz skrótów pliki zawierają regułę warstw, która włącza rozmycie pod szklanymi panelami
(zob. [Wygląd i animacje](#wygląd-i-animacje)). Oba pliki na końcu dołączają generowany
przez panel ustawień plik `~/.config/hypr/luashell-settings.conf` / `.lua` (rogi,
przezroczystość okien i aplikacji, zob. [Przezroczystość okien](#przezroczystość-okien));
w `luashell.conf` dołączenie jest otoczone `# hyprlang noerror true/false`, więc brak pliku
nie zgłasza błędu, a `luashell.lua` wczytuje go przez `pcall` + `dofile`. `luashell.conf` używa składni reguł
Hyprlanda 0.53+; instalator sam podmienia ją na starą składnię, gdy wykryje Hyprlanda < 0.53.

Pliki `luashell.conf`/`.lua` są nadpisywane przy reinstalacji – własne skróty trzymaj
w głównym pliku konfiguracji. Jeśli w Twoim configu uruchamiasz `waybar`, `mako`, `dunst`
lub `swaync`, usuń je – luashell zastępuje pasek i demona powiadomień.

## Skróty klawiszowe

Wszystkie funkcje powłoki mają skrót. **`SUPER` + `/`** (albo `SUPER` + `F1`) pokazuje
ściągę z tą samą listą (z wyszukiwarką; `Esc` zamyka). Skróty są zdefiniowane w
`hypr/luashell.conf` i `hypr/luashell.lua` (oba pliki mają identyczny zestaw), a ściąga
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
| `SUPER` + `,` | Panel ustawień (motyw, skala, pasek, okna, terminal …) |
| `SUPER` + `CTRL` + `E` | Edycja pulpitu – widżety (zob. [Edycja pulpitu i widżety](#edycja-pulpitu-i-widżety)) |
| `SUPER` + `CTRL` + `O` | Bieżące okno w pełni nieprzezroczyste / z powrotem (zob. [Przezroczystość okien](#przezroczystość-okien)) |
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
`bind = SUPER CTRL SHIFT, P, exec, qs -c luashell ipc call power shutdown`.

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
luashell wybiera go sam – w pierwszych liniach `shell.qml`:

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
  po zmianie **uruchom powłokę od nowa** (`qs kill -c luashell; qs -c luashell -n -d`) –
  samo przeładowanie (`SUPER` + `SHIFT` + `R`) nie wystarczy.
- Kolejność wyszukiwania ikony: ścieżka bezwzględna z pliku `.desktop` → motyw ikon
  (z dziedziczeniem, np. Adwaita → hicolor) → **kafelek z pierwszą literą** nazwy w kolorze
  z bieżącego motywu (`common/AppIcon.qml`).

## Dostosowywanie

Czcionki i rozmiary są w jednym pliku:

```
~/.config/quickshell/luashell/common/Theme.qml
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
warstw z `luashell.conf` / `luashell.lua`:

```ini
# hyprland.conf (Hyprland 0.53+)
layerrule = match:namespace ^luashell-(launcher|appearance|power|cheatsheet|notifications|osd|sidebar|media|dock|settings)$, blur on, ignore_alpha 0.5, no_anim on
layerrule = match:namespace ^luashell-widgets$, no_anim on
```

```lua
-- hyprland.lua (Hyprland 0.55+)
hl.layer_rule({
    name = "luashell-glass",
    match = { namespace = "^luashell-(launcher|appearance|power|cheatsheet|notifications|osd|sidebar|media|dock|settings)$" },
    blur = true,
    ignore_alpha = 0.5,
    no_anim = true,
})
```

`ignore_alpha 0.5` sprawia, że rozmywany jest tylko sam panel, a nie przezroczysta reszta
okna, przyciemnienie (alfa 0.35) ani cień. Rozmycie musi być włączone w Hyprlandzie
(`decoration { blur { enabled = true } }` – domyślnie jest). Przestrzenie nazw warstw:
`luashell-island`, `luashell-launcher`, `luashell-appearance`, `luashell-power`,
`luashell-cheatsheet`, `luashell-notifications`, `luashell-osd`, `luashell-sidebar`,
`luashell-media`, `luashell-settings`, `luashell-dock`, `luashell-widgets`, `luashell-wallpaper`
(`hyprctl layers`).

**Typografia.** Tekst interfejsu: **Inter** (`fonts-inter`), z wagą (Medium/DemiBold) do
budowania hierarchii i ciaśniejszym odstępem liter w dużych rozmiarach. Ikony Nerd Font,
zegar na wyspie, procenty, czasy i klawisze w ściądze: **JetBrainsMono Nerd Font**
(cyfry o stałej szerokości). Skala rozmiarów i promieni (koncentryczne narożniki: element
wsunięty o `p` w panel o promieniu `R` ma promień `R − p`) jest w `common/Theme.qml`.

**Dostępność** (zmienne czytane przy starcie `qs`, jak `LUASHELL_UI_SCALE`):

| Zmienna | Efekt |
|---|---|
| `LUASHELL_REDUCE_MOTION=1` | bez sprężyn, skalowania i przesuwania – tylko krótkie przenikanie |
| `LUASHELL_REDUCE_TRANSPARENCY=1` | panele prawie nieprzezroczyste (alfa 0.97), mocniejsze przyciemnienie |

```ini
# hyprland.conf
env = LUASHELL_REDUCE_MOTION,1
env = LUASHELL_REDUCE_TRANSPARENCY,1
```

```lua
-- hyprland.lua
hl.env("LUASHELL_REDUCE_MOTION", "1")
hl.env("LUASHELL_REDUCE_TRANSPARENCY", "1")
```

## Wydajność

Powłoka stara się nie robić nic, czego nie widać:

- **Panele nie istnieją, gdy są zamknięte.** Launcher, panel „Wygląd”, ustawienia, menu
  zasilania, ściąga, panel boczny, panel multimediów, edycja pulpitu, OSD i powitanie są
  ładowane przy otwarciu i zwalniane po animacji zamknięcia (`LazyLoader`); w panelu
  ustawień największe sekcje („Okna”, „Terminal”) istnieją tylko, gdy są pokazane.
- **Próbkowanie tylko dla widocznych odbiorców.** Statystyki systemu (`/proc`, czytane w
  procesie, bez uruchamiania programów) działają tylko, gdy widać widżet systemu albo kartę
  „System” w panelu bocznym – jedno wspólne próbkowanie dla wszystkich; `cava` tylko, gdy
  widać wizualizer **i** coś gra; wszystko pauzuje, gdy okna zasłaniają pulpit.
- **Mało procesów w tle.** Stan sieci przychodzi zdarzeniami z `nmcli monitor` (jeden proces
  na całą powłokę zamiast `nmcli` co 5 s na każdym monitorze), jasność i temperatura są
  czytane z `/sys` bez uruchamiania `brightnessctl` / `sh`; co 30 s zostaje tylko `df`.
- **Obrazy dekodowane w potrzebnym rozmiarze.** Tapeta jest dekodowana raz na monitor w jego
  rozdzielczości (stara jest zwalniana po przejściu), miniatury karuzeli mają 512 px
  wysokości (wspólna pamięć podręczna), ostre podglądy tylko dla karty w środku.
- **Cienie i maski tylko na widoku.** Miękki cień szklanego panelu (dwie warstwy poza
  ekranem) istnieje tylko, gdy panel jest widoczny.

### Tryb wydajności

**Ustawienia** (`SUPER` + `,`) → **Pulpit** → **Wydajność**, klucz `performanceMode`:

| Tryb | Co robi |
|---|---|
| **Auto** (`"auto"`, domyślnie) | na baterii (UPower) – oszczędny, na zasilaczu – pełny; przełącza się na żywo |
| **Pełny** (`"balanced"`) | pełny wygląd: sprężyny, paralaksa, obracająca się płyta, cienie, wizualizer 60 kl./s |
| **Oszczędny** (`"low"`) | jak `LUASHELL_REDUCE_MOTION` + `LUASHELL_REDUCE_TRANSPARENCY` (krótkie przenikania zamiast sprężyn, bez paralaksy i obracania płyty, tapeta zmienia się krótkim przenikaniem, panele prawie nieprzezroczyste); bez cieni paneli i kart, bez zanikających krawędzi list (launcher, teksty piosenek); wizualizer `cava` 30 kl./s; bez „oddychania” wizualizerów, gdy nic nie gra, i bez animowanego korektora na pasku; statystyki systemu co 5 s zamiast 1,5 s; miniatury tapet 360 px zamiast 512 px |

Przełącznik **Oszczędzaj efekty Hyprlanda** (`hyprEcoManaged`, domyślnie wyłączony) dopisuje do
generowanego `~/.config/hypr/luashell-settings.conf` / `.lua` (zob.
[Przezroczystość okien](#przezroczystość-okien)) – **tylko gdy tryb oszczędny działa** –
`decoration:blur:passes = 1` i wyłączenie cieni okien (`decoration:shadow:enabled = false`, na
Hyprlandzie < 0.45 `decoration:drop_shadow = false`), a po powrocie do trybu pełnego usuwa
je i przeładowuje Hyprlanda, więc wraca Twoja konfiguracja. Rozmycie i cienie liczy
kompozytor, więc to one najbardziej obciążają słabe GPU.

Szacunek (nie pomiar): miniatura 16:9 zdekodowana na 512 px wysokości to ok. 910 × 512 × 4 B ≈
1,8 MiB tekstury, na 360 px – ok. 0,9 MiB; karuzela trzyma kilka–kilkanaście miniatur naraz.
Rzeczywiste zużycie RAM / VRAM zależy od sterownika, liczby monitorów i widżetów –
sprawdź je sam, np. `ps -o rss,cmd -C qs` albo `nvtop` / `intel_gpu_top`.

### Wskazówki dla Hyprlanda

Te opcje są w Twoim `hyprland.conf` (powłoka ich nie zmienia, poza przełącznikiem wyżej):

```ini
# hyprland.conf – słabsze GPU / bateria
decoration {
    blur {
        passes = 1          # każdy przebieg rozmycia to kolejne renderowanie tła
    }
    shadow {
        enabled = false     # Hyprland < 0.45: drop_shadow = false
    }
}
misc {
    vfr = true              # mniej klatek, gdy nic się nie zmienia (domyślnie włączone)
}
```

- Ułamkowe skalowanie (np. `1.25`) kosztuje więcej niż całkowite (`1`, `2`) – przy
  przycięciach spróbuj skali całkowitej i dostrój `uiScale` w powłoce.
- Wyłączenie wizualizera (Ustawienia → Usługi) albo usunięcie widżetów wizualizera
  zatrzymuje `cava` całkowicie.
- `QT_QUICK_BACKEND=software` nie jest zalecane – rysowanie na CPU jest wolniejsze i nie
  obsługuje efektów, z których korzysta powłoka.

Sprawdzenie statyczne kodu pod kątem kosztownych wzorców (obrazy bez `sourceSize`, warstwy
zawsze włączone, timery i animacje bez warunku widoczności, panele ładowane na stałe):
`python3 tests/perf_audit.py -v`.

## Monitory pionowe i rozdzielczości

luashell dopasowuje się do monitora, na którym jest – liczy się jego **logiczny** rozmiar,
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
auto, 1.5`) – luashell skaluje się razem z całym systemem i rysuje ostro. `uiScale` służy
tylko do **dostrojenia** rozmiaru samej powłoki (paska, paneli, czcionek), np. o 10–25 %.
Najprościej ustawić go suwakiem **Skala interfejsu** w [panelu ustawień](#panel-ustawień)
(klucz `uiScale`, 0.75–1.75, działa od razu). Zmienna środowiskowa ma pierwszeństwo przed
panelem (panel pokazuje wtedy ostrzeżenie, a suwak jest wyłączony):

```ini
# hyprland.conf
env = LUASHELL_UI_SCALE,1.15
```

```lua
-- hyprland.lua
hl.env("LUASHELL_UI_SCALE", "1.15")
```

Zmienna jest czytana przy starcie procesu `qs`, więc `SUPER + SHIFT + R` (przeładowanie)
nie wystarczy: wyloguj się i zaloguj ponownie (albo `qs -c luashell kill`, a potem
`qs -c luashell -d` z terminala, w którym ta zmienna jest ustawiona). Zakres 0.5–3.0;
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
- przez IPC: `qs -c luashell ipc call shell toggleSettings` albo
  `… shell openSettings bar` albo `… settings open terminal` (sekcje: `appearance` / `bar` /
  `desktop` / `services` / `windows` / `terminal`, działają też polskie `wyglad` / `pasek` /
  `pulpit` / `uslugi` / `okna`).

Po lewej są sekcje (`Ctrl` + `1`…`6` albo `Ctrl` + `Tab`), po prawej pogrupowane wiersze:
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
  Jeśli ustawiona jest zmienna `LUASHELL_UI_SCALE`, ma ona pierwszeństwo – panel to
  pokazuje i blokuje suwak.
- **Skala czcionek** (`fontScale`, 80–150 %) – tylko rozmiar tekstu, na dokładkę do skali
  interfejsu (pasek robi się odpowiednio wyższy). Pod suwakiem jest próbka tekstu w
  docelowym rozmiarze.
- **Czcionka interfejsu** i **czcionka o stałej szerokości** (`uiFont`, `monoFont`) – lista
  zainstalowanych krojów z wyszukiwarką, każdy wiersz napisany swoją czcionką; pierwsza
  pozycja wraca do domyślnej (Inter / JetBrainsMono Nerd Font). Czcionka o stałej szerokości
  rysuje też **ikony paska**, więc musi to być **Nerd Font** (lista pokazuje je na górze,
  a przy innej czcionce panel ostrzega) – inaczej ikony zamienią się w kwadraty.
- **Okna** – skrót do sekcji „Okna” (rogi i przezroczystość przeniesione tam).

**Pasek** – styl (Wyspa / Płaski), położenie (Góra / Dół), sekundy w zegarze, liczba
stałych obszarów roboczych, aplikacje na pasku (włącz / wyłącz, które okna: Pulpit /
Monitor / Wszystkie, grupowanie okien aplikacji).
**Pulpit** – dock (domyślnie wyłączony) i jego autoukrywanie, „Widżety pulpitu: N · Dostosuj pulpit”
(otwiera [edycję pulpitu](#edycja-pulpitu-i-widżety)), przycisk „Dostosuj pulpit” na pustym pulpicie
(włącz / wyłącz), login GitHuba (gdy jest widżet GitHub) i grupa **O programie** – wersja (plik
`VERSION`) i „Pokaż powitanie ponownie”, a także **Wydajność** – tryb Auto / Pełny / Oszczędny i
„Oszczędzaj efekty Hyprlanda” (zob. [Wydajność](#wydajność)).
**Usługi** – pogoda (włącz / wyłącz, miasto, jednostki), teksty piosenek (LRCLIB),
wizualizer (cava).
**Okna** – zaokrąglenie rogów, przezroczystość wszystkich okien i pojedynczych aplikacji,
przyciemnianie nieaktywnych (zob. [Przezroczystość okien](#przezroczystość-okien)).
**Terminal** – motyw, czcionka i wygląd kitty oraz znak zachęty powłoki (zob.
[Terminal (kitty) i znak zachęty](#terminal-kitty-i-znak-zachęty)).

Na dole każdej sekcji jest **Przywróć domyślne** z potwierdzeniem w miejscu (pierwsze
kliknięcie zamienia przycisk w czerwone „Na pewno? Kliknij ponownie”, po 4 s wraca).
W sekcji „Wygląd” resetuje skalę, czcionki i przejście tapet – motyw i tapeta zostają;
w „Oknach” oddaje rogi, przezroczystość i reguły aplikacji z powrotem Hyprlandowi.

## Przezroczystość okien

![Okna – przezroczystość](docs/14-okna-przezroczystosc-2560x1440.jpg)

Sekcja **Okna** panelu ustawień (`SUPER` + `,`, potem `Ctrl` + `5`, albo
`qs -c luashell ipc call settings open windows`):

- **Zaokrąglenie rogów okien** (`windowRounding`, 0–30 px) z podglądem i **Zaokrąglaj też
  panele powłoki** (`shellRoundingFollow`).
- **Przezroczystość okien** – suwaki **Aktywne**, **Nieaktywne** i **Pełny ekran**
  (`decoration:active_opacity` / `inactive_opacity` / `fullscreen_opacity`) z podglądem
  dwóch okien na kolorowym tle.
- **Przyciemniaj nieaktywne okna** (`decoration:dim_inactive`) i jego **siła** (`dim_strength`).
- **Przezroczystość aplikacji** – lista reguł: ikona aplikacji, suwaki aktywne / nieaktywne,
  przełącznik „Pełny ekran 100 %” (filmy i gry bez przezroczystości) i kosz. **Dodaj** pokazuje
  klasy otwartych okien (bez tych, które już mają regułę) i pole na dowolną klasę
  (`hyprctl clients` → `class`). Wartości aplikacji są bezwzględne (`override`) – nie mnożą się
  z ustawieniem dla wszystkich okien.
- **`SUPER` + `CTRL` + `O`** (`qs -c luashell ipc call windows toggleOpaque`) przełącza
  bieżące okno na w pełni nieprzezroczyste i z powrotem (`setprop active opaque toggle`;
  tylko `hyprland.conf`).

Dopóki nie ruszysz suwaka, nic nie jest zmieniane – obowiązują wartości z Twojej konfiguracji
(panel je pokazuje). Pierwsza zmiana przejmuje dane ustawienie (`windowRoundingManaged`,
`windowOpacityManaged`, `windowDimManaged`), a **Z konfiguracji** oddaje je z powrotem.

Jak to działa – jeden mechanizm dla wszystkiego: powłoka generuje plik dołączany na końcu
`luashell.conf` / `luashell.lua`, zapisuje go atomowo i wywołuje `hyprctl reload`
(tylko gdy treść się zmieniła). Opcje niezarządzane w ogóle nie trafiają do pliku.

```ini
# ~/.config/hypr/luashell-settings.conf (hyprland.conf; generowany – nie edytuj)
decoration {
    rounding = 12
    active_opacity = 0.96
    inactive_opacity = 0.86
    fullscreen_opacity = 1
    dim_inactive = true
    dim_strength = 0.25
}

# Per-app opacity
windowrule = match:class ^(kitty)$, opacity 0.92 override 0.82 override 1 override
```

| Hyprland | Reguła aplikacji w wygenerowanym pliku |
|---|---|
| 0.53+ (`hyprland.conf`) | `windowrule = match:class ^(kitty)$, opacity 0.92 override 0.82 override [1 override]` |
| ≤ 0.52 (`hyprland.conf`) | `windowrulev2 = opacity 0.92 override 0.82 override [1 override], class:^(kitty)$` |
| 0.55+ (`hyprland.lua`) | `hl.window_rule({ name = "luashell-opacity-1", match = { class = "^(kitty)$" }, opacity = "0.92 override 0.82 override" })` |

Wersję powłoka odczytuje z `hyprctl version -j` (`qs -c luashell ipc call windows ruleSyntax`
pokazuje wybraną składnię). Z `hyprland.conf` suwaki działają na żywo już w trakcie
przeciągania (`hyprctl keyword`, dla aplikacji `hyprctl dispatch setprop` na jej otwartych
oknach), a po każdym `hyprctl reload` zarządzane wartości `decoration:*` są ustawiane ponownie –
nawet gdy Twój `hyprland.conf` ustawia je po linii `source`. W trybie Lua zmiana działa po
puszczeniu suwaka. **Uwaga:** składnia Lua (`hl.window_rule` z `opacity` jako napisem)
i nazwy właściwości `setprop` dla 0.53+ nie były jeszcze sprawdzone na żywym Hyprlandzie –
jeśli reguła nie działa, usuń ją w panelu i ustaw w swojej konfiguracji.

## Terminal (kitty) i znak zachęty

![Terminal – motyw kitty i znak zachęty](docs/13-terminal-2560x1440.jpg)

Sekcja **Terminal** (`SUPER` + `,`, potem `Ctrl` + `6`, albo
`qs -c luashell ipc call settings open terminal`). Panel wykrywa zainstalowane terminale
(kitty, foot, alacritty, wezterm, ghostty; `$TERMINAL` ma pierwszeństwo) – w pełni
obsługiwany jest **kitty**, dla **foot** ustawiane są kolory i przezroczystość; pozostałe
panel tylko pokazuje. Podgląd na górze to „okno kitty” z wybranymi kolorami, czcionką,
przezroczystością, paskiem kart, kursorem i znakiem zachęty.

**Nic nie jest zapisywane przed kliknięciem „Zastosuj”** – panel pokazuje wcześniej, które
pliki zmieni. Potem zmiany działają od razu, a **Przywróć** usuwa dopisane bloki
i wygenerowane pliki.

- **Kolory** – „Jak powłoka” (domyślnie: kolory terminala zmieniają się razem z motywem,
  `SUPER` + `T`) albo dowolny z 14 motywów niezależnie. 16 kolorów ANSI, tło, kursor,
  zaznaczenie i karty są wyliczane z palety motywu (czerwony = `bad`, zielony = `good`,
  żółty = `warn`, niebieski = `accent`, fioletowy = `accentAlt`, cyjan z odcienia akcentu;
  każdy kolor ma kontrast ≥ 3:1 z tłem, także w jasnych motywach).
- **Czcionka i okno** – czcionka (lista z wyszukiwarką, kroje o stałej szerokości na górze)
  i rozmiar, przezroczystość tła (`background_opacity`), margines (`window_padding_width`),
  kursor (blok / belka / podkreślenie, miganie), pasek kart (Powerline / Skos / Separator /
  Ukryty).
- **Znak zachęty** – sześć stylów z podglądem: **Minimalny ❯**, **Strzałka →**, **Lambda λ**,
  **Powerline** (segmenty), **Dwulinijkowy ╭─╰─**, **Klasyczny user@host:~$**, oraz
  elementy: użytkownik i host, gałąź git, kolor statusu (symbol na czerwono po błędzie),
  godzina, ścieżka (`~/skrócona` / pełna / ostatni katalog). Silnik: **Auto** (starship,
  jeśli jest zainstalowany), **Starship** albo **Skrypt**.

Pliki (kitty):

- `~/.config/kitty/luashell.conf` – generowany; `kitty.conf` dostaje na końcu blok
  `# >>> luashell >>>` z `include luashell.conf` (brak `kitty.conf` – powstaje; przed
  pierwszą zmianą kopia `kitty.conf.bak-luashell`). Zmiany wczytują się od razu we wszystkich
  oknach kitty (`SIGUSR1` = przeładowanie konfiguracji). Wyjątek: `background_opacity`
  zmienia się przy przeładowaniu tylko wtedy, gdy kitty wystartował już z
  `dynamic_background_opacity yes` (ustawia je ten plik) – czyli po pierwszym ponownym
  uruchomieniu kitty.
- foot: `~/.config/foot/luashell-colors.ini` i blok z `include=` na początku `foot.ini`
  (foot nie przeładowuje konfiguracji – działa w nowych oknach).

Pliki (znak zachęty) – w `~/.config/luashell/prompt/`: `prompt.bash`, `prompt.zsh`,
`prompt.fish` i `starship.toml`. Dotykany jest **tylko plik powłoki logowania** (`$SHELL`):

| Powłoka | Co dopisuje „Zastosuj” |
|---|---|
| bash | blok `# >>> luashell >>>` na końcu `~/.bashrc`: `[ -f '…/prompt.bash' ] && . '…/prompt.bash'` |
| zsh | to samo w `${ZDOTDIR:-~}/.zshrc` (`prompt.zsh`, hook `precmd`) |
| fish | plik `~/.config/fish/conf.d/luashell-prompt.fish` (bez zmian w `config.fish`) |

Ze starshipem fragment robi `export STARSHIP_CONFIG=…/prompt/starship.toml` i
`starship init` – **Twój `~/.config/starship.toml` zostaje bez zmian**. Bez starshipa PS1 /
PROMPT jest budowany przy każdym poleceniu (kolory motywu jako truecolor, gałąź przez
`git symbolic-ref --short HEAD`; nazwa gałęzi nigdy nie jest wykonywana jako kod). Strzałki
stylu Powerline i ikona gałęzi wymagają czcionki Nerd Font w terminalu. Otwórz nowe okno
terminala, aby zobaczyć zmianę.

## Ustawienia (settings.json)

Opcje modułów są w `~/.config/luashell/settings.json` (z `$XDG_CONFIG_HOME`, jeśli jest
ustawione); większość z nich zmienisz też w [panelu ustawień](#panel-ustawień) (`SUPER` + `,`). Plik powstaje z wartościami domyślnymi przy pierwszym starcie, nie jest
nadpisywany przy reinstalacji, a zmiany zapisane ręcznie są stosowane od razu. Można je też
zmieniać przez IPC (wartość w JSON; zwykły tekst jest przyjmowany jako napis):

```bash
qs -c luashell ipc call settings set barStyle '"flat"'
qs -c luashell ipc call settings set barPosition bottom
qs -c luashell ipc call settings set weatherCity '"Kraków"'
qs -c luashell ipc call settings get dockPinned
qs -c luashell ipc call settings path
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
| `desktopWidgets` | zegar „ciastko”, przegląd systemu, wizualizer – słupki | Lista widżetów pulpitu: `[{ "id", "type", "x", "y", "scale", "screen", "options" }]` – `x`/`y` to lewy górny róg jako ułamek ekranu (0–1), `scale` 0.5–2.5, `screen` nazwa monitora albo `null` (wszystkie), `options` zależnie od typu (zob. [Edycja pulpitu i widżety](#edycja-pulpitu-i-widżety)). **Migracja:** w plikach z wersji ≤ 0.3 (bez tego klucza) lista powstaje raz z `clockWidget` / `githubWidget` (włączony zegar → `clock-cookie`, włączona karta → `github`, z tymi samymi pozycjami) |
| `desktopEditButton` | `true` | Przycisk „Dostosuj pulpit” na dole pustego pulpitu (gdy na obszarze roboczym nie ma okien) |
| `clockWidget`, `githubWidget` | – | Stare klucze (≤ 0.3), czytane tylko do migracji powyżej |
| `githubUser` | `""` | Nazwa użytkownika GitHub dla widżetu „GitHub” |
| `pomodoroWork` | `25` | Pomodoro: praca (min) |
| `pomodoroShortBreak` | `5` | Pomodoro: krótka przerwa (min) |
| `pomodoroLongBreak` | `15` | Pomodoro: długa przerwa (min) |
| `lyricsEnabled` | `true` | Pobieranie tekstów z LRCLIB (zob. [Teksty piosenek i prywatność](#teksty-piosenek-i-prywatność)) |
| `visualizerEnabled` | `true` | Korektor / widmo z `cava` w panelu multimediów |
| `uiScale` | `1.0` | Skala całej powłoki (0.75–1.75); `LUASHELL_UI_SCALE` ma pierwszeństwo (zob. [HiDPI i `uiScale`](#hidpi-i-uiscale)) |
| `fontScale` | `1.0` | Dodatkowa skala samych czcionek (0.8–1.5), mnożona przez `uiScale` |
| `uiFont` | `""` | Czcionka interfejsu; pusta = Inter |
| `monoFont` | `""` | Czcionka o stałej szerokości (ikony, zegar, liczby); pusta = JetBrainsMono Nerd Font – musi to być Nerd Font |
| `windowRounding` | `10` | Zaokrąglenie rogów okien Hyprlanda w px (0–30), stosowane tylko gdy `windowRoundingManaged` |
| `windowRoundingManaged` | `false` | `true` – luashell ustawia `decoration:rounding` (w `luashell-settings.conf` / `.lua`); `false` – obowiązuje wartość z konfiguracji Hyprlanda (panel włącza to przy pierwszym ruchu suwaka) |
| `shellRoundingFollow` | `false` | Promienie paneli powłoki rosną razem z `windowRounding` (2,2× / 1,4× / 0,8×; przy 10 px bez zmian) |
| `windowOpacityManaged` | `false` | `true` – luashell ustawia `decoration:active_opacity` / `inactive_opacity` / `fullscreen_opacity` (zob. [Przezroczystość okien](#przezroczystość-okien)) |
| `windowActiveOpacity`, `windowInactiveOpacity`, `windowFullscreenOpacity` | `1.0` | Przezroczystość okien aktywnych / nieaktywnych / pełnoekranowych (0.1–1) |
| `windowDimManaged` | `false` | `true` – luashell ustawia `decoration:dim_inactive` i `dim_strength` |
| `windowDimInactive` | `false` | Przyciemnianie nieaktywnych okien |
| `windowDimStrength` | `0.3` | Siła przyciemnienia (0–1) |
| `windowAppOpacity` | `[]` | Reguły aplikacji: `[{ "class": "kitty", "active": 0.92, "inactive": 0.82, "opaqueFullscreen": true }]` |
| `terminalManaged` | `false` | `true` po „Zastosuj” w sekcji Terminal – powłoka utrzymuje `~/.config/kitty/luashell.conf` (i kolory foot) |
| `terminalTheme` | `""` | `""` – kolory terminala jak motyw powłoki; albo id motywu, np. `"gruvbox-dark"` |
| `terminalFont`, `terminalFontSize` | `""`, `11` | Czcionka kitty (`""` = własna kitty) i rozmiar w pt |
| `terminalOpacity` | `1.0` | `background_opacity` (0.3–1) |
| `terminalPadding` | `8` | `window_padding_width` w px |
| `terminalCursor`, `terminalCursorBlink` | `"beam"`, `true` | Kształt kursora (`"block"` / `"beam"` / `"underline"`) i miganie |
| `terminalTabBar` | `"powerline"` | Pasek kart: `"powerline"`, `"slant"`, `"separator"`, `"hidden"` |
| `promptManaged` | `false` | `true` po „Zastosuj” znaku zachęty – rc powłoki wczytuje wygenerowany fragment |
| `promptPreset` | `"minimal"` | `"minimal"`, `"arrow"`, `"lambda"`, `"powerline"`, `"twoline"`, `"classic"` |
| `promptEngine` | `"auto"` | `"auto"` (starship, jeśli jest), `"starship"`, `"shell"` (wygenerowany skrypt) |
| `promptUserHost`, `promptGit`, `promptStatus`, `promptTime` | `false`, `true`, `true`, `false` | Elementy znaku zachęty: user@host, gałąź git, kolor statusu, godzina |
| `promptPath` | `"short"` | Ścieżka: `"short"` (`~/…`), `"full"`, `"last"` (ostatni katalog) |
| `wallpaperTransition` | `"zoom"` | Przejście przy zmianie tapety na pulpicie (karuzela, pokaz slajdów, IPC): `"zoom"` – nowa tapeta pojawia się, osiadając z 104 % do 100 %; `"fade"` – zwykłe przenikanie; `"wipe"` – koło rosnące od zastosowanej karty (z terminala / pokazu slajdów – od środka ekranu); `"none"` – bez animacji. Przy `LUASHELL_REDUCE_MOTION` zawsze krótkie przenikanie |
| `performanceMode` | `"auto"` | Tryb wydajności: `"auto"` – oszczędny na baterii (UPower), pełny na zasilaczu; `"balanced"` – zawsze pełny; `"low"` – zawsze oszczędny (bez sprężyn, paralaksy i cieni, panele prawie nieprzezroczyste, wizualizer 30 kl./s, statystyki co 5 s, mniejsze miniatury) – zob. [Wydajność](#wydajność) |
| `hyprEcoManaged` | `false` | W trybie oszczędnym także `decoration:blur:passes = 1` i wyłączone cienie okien w generowanym `luashell-settings.conf` / `.lua` |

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
zapisywany w `~/.local/state/luashell/weather.json` i pokazywany od razu po starcie.

**Lokalizacja i prywatność**: gdy `weatherCity` jest ustawione, nazwa miejscowości trafia
do wyszukiwarki geograficznej Open-Meteo. Gdy jest puste, przybliżona lokalizacja jest
ustalana z publicznego adresu IP przez [GeoJS](https://www.geojs.io) (`get.geojs.io`),
a zapasowo [ipapi.co](https://ipapi.co) – oba serwisy widzą Twój adres IP. Żeby tego
uniknąć, ustaw `weatherCity`. Open-Meteo dostaje tylko współrzędne. Pogodę wyłącza
`weatherEnabled: false`.

```bash
qs -c luashell ipc call weather toggle     # karta pogody na wyspie
qs -c luashell ipc call weather refresh
qs -c luashell ipc call weather status
```

## Panel boczny

`SUPER` + `A` (albo przycisk na lewym końcu paska) wysuwa z lewej krawędzi szklany panel
z narzędziami – pasek ikon przy krawędzi przełącza je:

- **Czas** – *Minutnik*, *Stoper* (z międzyczasami) i *Pomodoro* (czasy z
  `pomodoroWork`/`pomodoroShortBreak`/`pomodoroLongBreak`). Działający minutnik widać na
  pasku. Czas płynie także przy przeładowaniu lub wyłączonej powłoce (stan w
  `~/.local/state/luashell/timers.json`); koniec sygnalizuje powiadomienie (`notify-send`)
  i dźwięk (`pw-play`/`paplay`, motyw `sound-theme-freedesktop`).
- **Notatki** – szybkie notatki z odhaczaniem, w `~/.local/state/luashell/notes.json`.
- **Kalendarz** – miesiąc z numerami tygodni i polskimi świętami.
- **System** – procesor, pamięć, dysk `/`, temperatura i czas pracy (odświeżane tylko,
  gdy karta jest otwarta).

Klawisze: `Esc` – zamknij, `Ctrl` + `1`…`4` – narzędzie, `Tab` / `Shift` + `Tab` – karta
„Czasu”; w „Czasie”: `Spacja` start/pauza, `R` reset, `L` międzyczas, `S` pomiń fazę
Pomodoro, `↑`/`↓` ±1 min i `E` edycja minutnika; w kalendarzu `←`/`→`, `PgUp`/`PgDn`
– miesiąc, `Home` – dziś; w notatkach pisanie trafia do pola nowej notatki.

## Edycja pulpitu i widżety

![Edycja pulpitu](docs/11-edycja-pulpitu-2560x1440.jpg)

Widżety leżą na warstwie pod oknami (nad tapetą), więc są widoczne zawsze, gdy pulpit jest
odsłonięty; gdy zwykłe (nie pływające) okna zasłaniają pulpit, widżety wstrzymują odświeżanie
(statystyki, cava, zegary). Układ zapisuje się w `desktopWidgets` w `settings.json`.

**Jak otworzyć edycję pulpitu**:

- przycisk **„Dostosuj pulpit”** – pojawia się na dole po ok. sekundzie, gdy na bieżącym obszarze
  roboczym nie ma okien, i znika, gdy otworzysz okno (`desktopEditButton`),
- **prawy klik** na pustym pulpicie → „Dostosuj pulpit” (w tym menu też tapeta, motywy i ustawienia),
- `SUPER` + `CTRL` + `E`,
- panel ustawień → Pulpit → „Dostosuj pulpit”,
- `qs -c luashell ipc call desktop toggleEdit` (`openEdit`, `closeEdit`).

W edycji pulpit przygasa, pojawia się delikatna siatka, a z dołu wysuwa się **galeria** z kartami
wszystkich widżetów (grupy Zegary / System / Audio / Inne, każda karta to działający podgląd).
**Klik** w kartę dodaje widżet w wolnym miejscu, **przeciągnięcie** – tam, gdzie go upuścisz.
Na pulpicie: przeciągnij widżet, żeby go przesunąć (przyciąga się do siatki, środka ekranu
i krawędzi innych widżetów – widać wtedy prowadnice), **narożnik** zmienia rozmiar, **×** usuwa,
**koło zębate** (albo prawy klik / dwuklik) otwiera opcje. `Delete` usuwa zaznaczony widżet,
`Esc` zamyka opcje, a potem edycję (albo „Gotowe”). Każda zmiana zapisuje się od razu.
Edycja działa na monitorze, na którym ją otwarto; przy kilku monitorach nowy widżet trafia na
ten monitor, a w opcjach można go pokazać na wszystkich („Monitor: Ten / Wszystkie”).

| Typ (`type`) | Widżet | Opcje (`options`) |
| --- | --- | --- |
| `clock-cookie` | Zegar analogowy „ciastko” (falisty, bez cyfr) | `seconds`, `accent` |
| `clock-digital` | Duży zegar cyfrowy z datą | `seconds`, `h24`, `date`, `accent` |
| `clock-minimal` | Cienki zegar analogowy | `seconds`, `ticks`, `accent` |
| `clock-word` | Godzina słownie po polsku („za dziesięć ósma”, co 5 min) | `accent` |
| `clock-flip` | Zegar klapkowy (animowane klapki) | `seconds`, `h24`, `accent` |
| `clock-world` | Zegar światowy: tutaj + do 4 miast | `cities` (np. `"Tokio +9, Nowy Jork -5, Delhi +5:30"`), `accent` |
| `sys-overview` | Przegląd: CPU, RAM, dysk `/`, temperatura, wykres CPU, czas pracy | `accent` |
| `sys-cpu` / `sys-ram` | Pierścień obciążenia procesora / pamięci + wykres | `sparkline`, `accent` |
| `sys-disk` | Zajętość dysku | `mount` (domyślnie `/`), `accent` |
| `sys-net` | Pobieranie / wysyłanie z wykresami | `accent` |
| `sys-temp` | Temperatura CPU (hwmon / thermal_zone; bez czujnika widżet się chowa) | `accent` (`auto` = kolor wg temperatury) |
| `sys-battery` | Bateria (bez baterii widżet się chowa) | `accent` (`auto`) |
| `sys-uptime` | Czas pracy i obciążenie | `accent` |
| `viz-bars` | Widmo z `cava` – słupki | `mirrored`, `card`, `accent` |
| `viz-wave` | Widmo – symetryczna fala | `card`, `accent` |
| `viz-circle` | Widmo w pierścieniu wokół obracającej się okładki | `art`, `accent` |
| `now-playing` | „Teraz gra”: okładka, tytuł, postęp, przyciski | `accent` |
| `weather` | Pogoda z prognozą (ta sama usługa co na pasku) | `forecast`, `accent` |
| `calendar` | Kalendarz miesiąca (‹ › zmienia miesiąc) | `weekNumbers`, `accent` |
| `note` | Karteczka z własnym tekstem | `text`, `color` (`warn` / `good` / `accent` / `bad`) |
| `github` | Kalendarz kontrybucji GitHub | – (login: `githubUser`) |

`accent`: `"accent"`, `"alt"`, `"good"`, `"warn"`, `"bad"`, `"fg"` (kolory motywu) albo własny
`"#rrggbb"`. Statystyki czyta jedna wspólna usługa (`/proc`, `/sys`, `df` – co 1,5 s, temperatura
co 5 s, dysk i bateria co 30 s) i tylko wtedy, gdy jakiś widżet systemowy jest widoczny;
wizualizery dzielą jeden proces `cava`, uruchamiany tylko, gdy wizualizer jest widoczny i coś gra
(`visualizerEnabled`). Zablokowany ekran (hyprlock) nie jest wykrywany – widżety pod nim
odświeżają się dalej, chyba że okna zasłaniają pulpit.

```bash
qs -c luashell ipc call desktop toggleEdit
qs -c luashell ipc call settings get desktopWidgets
```

### Widżet GitHub

Karta GitHub pokazuje publiczny kalendarz kontrybucji użytkownika `githubUser` (nazwę można
też wpisać w samej karcie) – pobierany ze strony
`https://github.com/users/<nazwa>/contributions`, **bez tokena i bez API** (widać tylko
publiczne kontrybucje). Wyniki są zapisywane w `~/.local/state/luashell/github-<nazwa>-<rok>.json`;
bieżący rok jest odświeżany co kilka godzin.

```bash
qs -c luashell ipc call github setUser octocat
qs -c luashell ipc call github setYear 2025
qs -c luashell ipc call github refresh
```

## Pierwsze uruchomienie

![Powitanie](docs/12-powitanie-2560x1440.jpg)

Przy pierwszym starcie (brak `~/.local/state/luashell/welcome.json` albo `"welcomeShown": false`)
wyspa na chwilę zmienia się w powitanie „Cześć, &lt;imię&gt;!” (imię z pola GECOS w `getent passwd`,
zapasowo `$USER`), a potem z wyspy wysuwa się karta z pięcioma krokami: powitanie z logo,
**motyw**, **pasek i skala** (styl, położenie, sekundy, skala interfejsu), **najważniejsze skróty**
i zapowiedź **edycji pulpitu** („Dostosuj pulpit teraz” / „Zaczynamy”). `←` / `→` albo kropki –
kroki, `Enter` – dalej, `Esc` – pomiń. Zakończenie albo pominięcie zapisuje `welcome.json`
(`{ "welcomeShown": true, "version": "0.4.0" }`), więc powitanie nie wraca.

Ponownie: panel ustawień → Pulpit → O programie → „Pokaż powitanie ponownie” albo
`qs -c luashell ipc call shell showWelcome`. Wersja powłoki pochodzi z pliku `VERSION`.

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
3. pamięć podręczna `~/.cache/luashell/lyrics/`,
4. [LRCLIB](https://lrclib.net) (bez klucza API) – **tylko gdy `lyricsEnabled` jest
   włączone**, bo do lrclib.net wysyłane są **wykonawca, tytuł, album i długość utworu**.
   Wyniki trafiają do pamięci podręcznej. Ustaw `lyricsEnabled: false`, żeby nic nie
   wysyłać – zostają pliki lokalne.

Okno wyboru pliku (`O`) używa `zenity`, a gdy go nie ma – `kdialog`; bez żadnego z nich
panel pokazuje pole na ścieżkę.

```bash
qs -c luashell ipc call lyrics reload
qs -c luashell ipc call lyrics load ~/Music/Lyrics/utwor.lrc
qs -c luashell ipc call lyrics status
qs -c luashell ipc call lyrics current       # bieżąca linijka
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
qs -c luashell ipc call dock toggle              # dockEnabled
qs -c luashell ipc call dock toggleAutoHide
qs -c luashell ipc call dock pin org.gnome.Calculator
qs -c luashell ipc call dock unpin vlc
qs -c luashell ipc call dock pinned
```

## Tapety

luashell sam rysuje tapetę na warstwie tła (osobno na każdym monitorze, z płynnym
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
  - `LUASHELL_REDUCE_MOTION=1` – wszystko to staje się krótkim (≤ 150 ms) przenikaniem, bez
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
  `~/.cache/luashell/wallpaper-colors.json` (klucz: ścieżka + czas modyfikacji pliku).
- **Pokaz slajdów**: co `slideshowInterval` minut (domyślnie 15) losowa tapeta – także przy
  zamkniętym panelu; z ustawionym filtrem koloru tylko tapety w tym kolorze. Ręczna
  zmiana tapety liczy interwał od nowa.
- **Losowa tapeta**: `SUPER` + `SHIFT` + `W`; następna / poprzednia: `SUPER` + `CTRL` + `W` /
  `SUPER` + `CTRL` + `SHIFT` + `W`.
- **Stan** (wybrana tapeta, ostatnio używane, pokaz slajdów: `slideshow`,
  `slideshowInterval`, `slideshowFilter`) zapisywany jest w
  `~/.local/state/luashell/wallpaper.json` i przywracany po restarcie. Gdy plik tapety zniknie, używana jest tapeta domyślna
  (`config/assets/wallpapers/luashell-aurora.jpg`).
- **Inny katalog** (np. polskie `~/Obrazy/Tapety`): dopisz w `wallpaper.json` klucz
  `"directory"`, np. `{"path": "", "directory": "~/Obrazy/Tapety"}`, albo zmień
  `defaultDir` w `services/Wallpaper.qml`.

Sterowanie z terminala (np. do skryptów albo `cron`/`systemd --user` timera zmieniającego
tapetę co godzinę):

```bash
qs -c luashell ipc call wallpaper set ~/Pictures/Wallpapers/las.png    # pełna ścieżka
qs -c luashell ipc call wallpaper set las.png                          # nazwa w katalogu tapet
qs -c luashell ipc call wallpaper next         # następna (alfabetycznie)
qs -c luashell ipc call wallpaper previous     # poprzednia
qs -c luashell ipc call wallpaper random       # losowa
qs -c luashell ipc call wallpaper get          # wypisuje ścieżkę bieżącej tapety
qs -c luashell ipc call wallpaper rescan       # ponowne skanowanie katalogu
qs -c luashell ipc call wallpaper togglePicker
qs -c luashell ipc call wallpaper toggleSlideshow             # pokaz slajdów wł./wył.
qs -c luashell ipc call wallpaper slideshow true              # włącz (false – wyłącz)
qs -c luashell ipc call wallpaper setSlideshowInterval 30     # co 30 min
qs -c luashell ipc call wallpaper setSlideshowFilter blue     # tylko niebieskie ("" – wszystkie)
qs -c luashell ipc call wallpaper recent                      # ostatnio używane
qs -c luashell ipc call wallpaper colorOf las.png             # dominujący kolor tapety
```

## Motywy

Motyw to paleta kolorów **razem z dobraną do niej tapetą**. Wybór motywu w panelu
„Wygląd” zmienia kolory całej powłoki (z płynnym przejściem ~0,4 s), ustawia jego tapetę
i kolory ramek okien Hyprlanda.

**Wbudowane motywy** (każdy z własną, oryginalną tapetą):

| id | Nazwa | Typ | Tapeta |
|---|---|---|---|
| `catppuccin-mocha` | Catppuccin Mocha (domyślny) | ciemny | `luashell-aurora.jpg` |
| `catppuccin-latte` | Catppuccin Latte | jasny | `luashell-latte.jpg` |
| `tokyo-night` | Tokyo Night | ciemny | `luashell-tokyo-night.jpg` |
| `gruvbox-dark` | Gruvbox Dark | ciemny | `luashell-gruvbox.jpg` |
| `nord` | Nord | ciemny | `luashell-nord.jpg` |
| `rose-pine` | Rosé Pine | ciemny | `luashell-rose-pine.jpg` |
| `everforest` | Everforest | ciemny | `luashell-everforest.jpg` |
| `dracula` | Dracula | ciemny | `luashell-dracula.jpg` |
| `kanagawa` | Kanagawa | ciemny | `luashell-kanagawa.jpg` |
| `catppuccin-macchiato` | Catppuccin Macchiato | ciemny | `luashell-macchiato.jpg` |
| `one-dark` | One Dark | ciemny | `luashell-one-dark.jpg` |
| `solarized-dark` | Solarized Dark | ciemny | `luashell-solarized.jpg` |
| `gruvbox-light` | Gruvbox Light | jasny | `luashell-gruvbox-light.jpg` |
| `ayu-mirage` | Ayu Mirage | ciemny | `luashell-ayu-mirage.jpg` |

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

**Własny motyw** – utwórz plik JSON w `~/.config/luashell/themes/` (katalog nie jest
nadpisywany przy reinstalacji). Motyw pojawi się w panelu przy następnym otwarciu
(albo po `qs -c luashell ipc call theme reload`); zmiany w zapisanym pliku aktywnego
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

**Ramki okien**: przy każdej zmianie motywu luashell wykonuje
`hyprctl keyword general:col.active_border "rgba(<accent>ff) rgba(<accentAlt>ff) 45deg"` oraz
`general:col.inactive_border "rgba(<surfaceHi>aa)"` (także po `hyprctl reload`). W Hyprlandzie
0.55+ z konfiguracją **Lua** synchronizacja jest pomijana – ustaw kolory ramek w
`hyprland.lua`. Wyłączenie: `syncHyprBorders: false` w `services/ThemeService.qml`.

**Stan** (motyw, tryb i ostatnia paleta) zapisywany jest w
`~/.local/state/luashell/theme.json`, więc po restarcie powłoka od razu startuje we
właściwych kolorach.

```bash
qs -c luashell ipc call theme set tokyo-night    # motyw + jego tapeta
qs -c luashell ipc call theme next               # następny / poprzedni motyw
qs -c luashell ipc call theme previous
qs -c luashell ipc call theme fromWallpaper      # tryb „Z tapety” (także: theme set wallpaper)
qs -c luashell ipc call theme list               # id dostępnych motywów
qs -c luashell ipc call theme get                # id aktywnego motywu albo "wallpaper"
qs -c luashell ipc call theme reload             # ponowne wczytanie plików motywów
qs -c luashell ipc call theme togglePicker       # panel „Wygląd” – karta Motywy
```

## IPC

Każdy skrót wywołuje funkcję IPC – te same można wołać z terminala i skryptów
(`qs -c luashell ipc show` wypisuje wszystkie cele i funkcje).

```bash
# shell – panele powłoki
qs -c luashell ipc call shell toggleLauncher
qs -c luashell ipc call shell togglePowerMenu
qs -c luashell ipc call shell toggleCheatsheet    # ściąga ze skrótami
qs -c luashell ipc call shell toggleThemePicker
qs -c luashell ipc call shell toggleWallpaperPicker
qs -c luashell ipc call shell toggleSidebar
qs -c luashell ipc call shell openSidebarTab notes    # timer | stopwatch | pomodoro | notes | calendar | system
qs -c luashell ipc call shell toggleMediaPanel
qs -c luashell ipc call shell toggleSettings      # panel ustawień
qs -c luashell ipc call shell openSettings bar    # appearance | bar | desktop | services
qs -c luashell ipc call shell toggleDnd
qs -c luashell ipc call shell closeAll
qs -c luashell ipc call shell reload              # pełne przeładowanie konfiguracji

# island – pasek i wyspa
qs -c luashell ipc call island toggle             # rozwiń/zwiń odtwarzacz (monitor z fokusem)
qs -c luashell ipc call island toggleBar          # ukryj/pokaż pasek
qs -c luashell ipc call island showBar
qs -c luashell ipc call island hideBar

# media – dźwięk, jasność, odtwarzacz MPRIS
qs -c luashell ipc call media volumeUp
qs -c luashell ipc call media volumeDown
qs -c luashell ipc call media toggleMute
qs -c luashell ipc call media toggleMicMute
qs -c luashell ipc call media brightnessUp
qs -c luashell ipc call media brightnessDown
qs -c luashell ipc call media playPause           # aktywny odtwarzacz MPRIS
qs -c luashell ipc call media next
qs -c luashell ipc call media previous
qs -c luashell ipc call media stop

# mediaPanel – panel multimediów
qs -c luashell ipc call mediaPanel toggle
qs -c luashell ipc call mediaPanel open
qs -c luashell ipc call mediaPanel close
qs -c luashell ipc call mediaPanel showLyrics
qs -c luashell ipc call mediaPanel showEqualizer

# lyrics – teksty piosenek
qs -c luashell ipc call lyrics reload
qs -c luashell ipc call lyrics load ~/Music/Lyrics/utwor.lrc
qs -c luashell ipc call lyrics status
qs -c luashell ipc call lyrics current

# dock
qs -c luashell ipc call dock toggle
qs -c luashell ipc call dock toggleAutoHide
qs -c luashell ipc call dock pin firefox
qs -c luashell ipc call dock unpin firefox
qs -c luashell ipc call dock pinned

# notifications
qs -c luashell ipc call notifications dismissLatest
qs -c luashell ipc call notifications invokeLatest    # akcja „default” (lub jedyna akcja)
qs -c luashell ipc call notifications clearAll
qs -c luashell ipc call notifications hidePopups      # chowa dymki, historia zostaje
qs -c luashell ipc call notifications toggleDnd
qs -c luashell ipc call notifications count

# power
qs -c luashell ipc call power toggleMenu
qs -c luashell ipc call power lock
qs -c luashell ipc call power suspend
qs -c luashell ipc call power logout
qs -c luashell ipc call power reboot
qs -c luashell ipc call power shutdown

# theme
qs -c luashell ipc call theme togglePicker
qs -c luashell ipc call theme set nord
qs -c luashell ipc call theme next
qs -c luashell ipc call theme previous
qs -c luashell ipc call theme fromWallpaper
qs -c luashell ipc call theme reload
qs -c luashell ipc call theme list
qs -c luashell ipc call theme get

# wallpaper
qs -c luashell ipc call wallpaper togglePicker
qs -c luashell ipc call wallpaper set ~/Pictures/Wallpapers/góry.jpg
qs -c luashell ipc call wallpaper next
qs -c luashell ipc call wallpaper previous
qs -c luashell ipc call wallpaper random
qs -c luashell ipc call wallpaper rescan
qs -c luashell ipc call wallpaper get
qs -c luashell ipc call wallpaper recent
qs -c luashell ipc call wallpaper colorOf góry.jpg
qs -c luashell ipc call wallpaper toggleSlideshow
qs -c luashell ipc call wallpaper slideshow true
qs -c luashell ipc call wallpaper setSlideshowInterval 30
qs -c luashell ipc call wallpaper setSlideshowFilter green

# weather
qs -c luashell ipc call weather toggle
qs -c luashell ipc call weather refresh
qs -c luashell ipc call weather status

# timers – minutnik, stoper, Pomodoro
qs -c luashell ipc call timers startTimer 25      # minuty
qs -c luashell ipc call timers toggleTimer
qs -c luashell ipc call timers resetTimer
qs -c luashell ipc call timers toggleStopwatch
qs -c luashell ipc call timers lap
qs -c luashell ipc call timers resetStopwatch
qs -c luashell ipc call timers togglePomodoro
qs -c luashell ipc call timers skipPomodoro
qs -c luashell ipc call timers resetPomodoro
qs -c luashell ipc call timers stopAll
qs -c luashell ipc call timers status

# notes
qs -c luashell ipc call notes add "Kupić mleko"
qs -c luashell ipc call notes list
qs -c luashell ipc call notes clearDone

# github
qs -c luashell ipc call github setUser octocat
qs -c luashell ipc call github setYear 2025
qs -c luashell ipc call github refresh

# settings – settings.json
qs -c luashell ipc call settings get barStyle
qs -c luashell ipc call settings set barStyle '"flat"'
qs -c luashell ipc call settings path
qs -c luashell ipc call settings open terminal     # panel ustawień na sekcji (windows, terminal, bar …)

# windows – okna Hyprlanda
qs -c luashell ipc call windows toggleOpaque       # bieżące okno nieprzezroczyste / z powrotem
qs -c luashell ipc call windows ruleSyntax         # składnia reguł w luashell-settings: v3 / v2 / lua

qs -c luashell ipc show       # lista dostępnych celów i funkcji
```

## Odinstalowanie

```bash
./uninstall.sh                      # usuwa konfigurację (pyta), dołączenie z hyprland.conf/.lua,
                                    # ~/.config/hypr/luashell{.conf,.lua,-settings.conf,-settings.lua}
                                    # oraz zmiany z Ustawienia → Terminal (bloki w kitty.conf,
                                    # foot.ini, ~/.bashrc, ~/.zshrc + wygenerowane pliki)
./uninstall.sh --purge-quickshell   # dodatkowo usuwa Quickshell zbudowany przez install.sh
```

| Opcja | Opis |
|---|---|
| `--purge-quickshell` | Usuwa pliki Quickshell wg manifestu CMake (`~/.local/state/luashell/`) lub pakiet apt `quickshell` |
| `--keep-hypr` | Nie zmienia `~/.config/hypr` |
| `--yes`, `-y` | Bez pytań |
| `--dry-run` | Pokazuje, co zostałoby usunięte, niczego nie zmienia |

Bloki `# >>> luashell >>>` … `# <<< luashell <<<` są usuwane z kopią zapasową
(`plik.bak-DATA`); `~/.config/luashell/settings.json` i własne motywy zostają.
Usuwane są też pliki i dołączenia spod starej nazwy *hyprshell* (sprzed 0.5.0), jeśli zostały.
Zależności apt nie są usuwane. Odinstalować można też z TUI (`./install.sh` → **Odinstaluj**).

## Rozwiązywanie problemów

- **Logi**: `qs log -c luashell` (lub uruchom `qs -c luashell` w terminalu).
- **Restart powłoki**: `SUPER` + `SHIFT` + `R` albo `qs kill -c luashell; qs -c luashell -n -d`.
- **Brak ikon w launcherze** (same kafelki z literami): brak motywu ikon. Sprawdź
  `ls /usr/share/icons`; doinstaluj `adwaita-icon-theme hicolor-icon-theme` (np.
  `sudo apt install …`, `sudo pacman -S …`, `sudo dnf install …`)
  albo zmień `//@ pragma IconTheme …` w `~/.config/quickshell/luashell/shell.qml` na
  motyw, który masz (pragma musi być przed pierwszym `import`), i uruchom powłokę od nowa
  (`qs kill -c luashell; qs -c luashell -n -d`).
  Pojedyncza aplikacja bez ikony zwykle po prostu nie ma jej w żadnym motywie – zostaje kafelek.
- **Skrót nie działa**: sprawdź `hyprctl binds | grep luashell` (czy plik jest dołączony)
  i czy inny bind nie zajmuje tej samej kombinacji; ręcznie:
  `qs -c luashell ipc call shell toggleCheatsheet`. Po aktualizacji repo uruchom ponownie
  `./install.sh`, żeby wgrać nowe `luashell.conf`/`.lua`.
- **Brak ikon / kwadraciki w pasku**: sprawdź `fc-list | grep -i "JetBrainsMono Nerd"`;
  w razie potrzeby `fc-cache -f` lub ponów instalację bez `--no-fonts`. Tekst nie jest
  krojem Inter: `fc-list | grep -i inter`, ewentualnie `sudo apt install fonts-inter`.
- **Kwadraty zamiast ikon po zmianie czcionki**: w panelu ustawień wybrano czcionkę
  o stałej szerokości, która nie jest Nerd Font – wybierz pozycję „Domyślna” albo inną
  czcionkę z „Nerd Font” w nazwie (albo `qs -c luashell ipc call settings set monoFont '""'`).
- **Rogi okien wracają do starej wartości**: jeśli w `hyprland.conf` masz własne
  `decoration:rounding`, a w panelu wybrano wartość, wygrywa panel (ponawia ją po każdym
  przeładowaniu). Kliknij „Z konfiguracji” w panelu, żeby oddać to Hyprlandowi.
- **Panele bez rozmycia**: sprawdź `hyprctl layers` (przestrzenie nazw `luashell-*`),
  czy `luashell.conf`/`.lua` jest dołączony i czy w `decoration` jest włączony `blur`.
  Błąd konfiguracji przy `layerrule` oznacza starszego Hyprlanda – uruchom ponownie
  `./install.sh` (dobierze składnię) albo odkomentuj w `luashell.conf` linie dla ≤ 0.52.
- **Powiadomienia nie pojawiają się**: inny demon zajął D-Bus. Sprawdź
  `pgrep -a 'mako|dunst|swaync'`, zatrzymaj go i usuń z autostartu
  (`sudo apt remove mako-notifier dunst`, jeśli są aktywowane przez D-Bus).
- **Jasność nie działa**: `brightnessctl` musi mieć dostęp do podświetlenia – sprawdź
  `brightnessctl set 5%+`; ewentualnie `sudo usermod -aG video $USER` i zaloguj się ponownie.
- **Dwie tapety / tapeta nie zmienia się**: działa `hyprpaper`, `swww-daemon` lub `swaybg`
  (`pgrep -a 'hyprpaper|swww|swaybg'`) – zatrzymaj go i usuń z autostartu Hyprlanda.
- **Sieć**: moduł korzysta z NetworkManagera (`nmcli monitor` + `nmcli device`). Na systemach z samym
  `systemd-networkd` (np. serwerowe Ubuntu) wskaźnik nie pokaże danych.
- **Wszystko nagle bez animacji i cieni**: na baterii działa tryb oszczędny (`performanceMode`
  = `"auto"`). Ustawienia → Pulpit → Wydajność → **Pełny**, jeśli wolisz pełny wygląd zawsze.
- **Blokada ekranu**: menu wywołuje `loginctl lock-session`, a gdy to nie zadziała –
  `hyprlock`. Na Ubuntu 25.x `hyprlock` nie jest w repo – skonfiguruj `hypridle`/inny locker.
- **Błąd budowy „Qt … version 6.x”**: Twoja dystrybucja ma za stare Qt – patrz tabela wymagań.
- **„Ten instalator… nieznana dystrybucja” / „nie jest obsługiwane”**: sprawdź
  [Obsługiwane dystrybucje](#obsługiwane-dystrybucje). Zainstaluj Hyprlanda i Quickshell
  samodzielnie i uruchom `./install.sh --no-deps`, albo spróbuj `--force`.
- **„Brak wymaganych pakietów w repozytoriach”** (inna dystrybucja niż Ubuntu): nazwa pakietu
  w [`scripts/distros.sh`](scripts/distros.sh) może być nieaktualna – zgłoś to (z wyjściem
  `./install.sh --dry-run --yes`); do tego czasu zainstaluj odpowiednik ręcznie i użyj `--no-deps`.
- **Arch: `pacman` pyta o konflikt (np. `pipewire-pulse` ↔ `pulseaudio`)**: instalator używa
  `--noconfirm`, które przy konflikcie odpowiada „nie”. Rozwiąż konflikt ręcznie
  (`sudo pacman -S pipewire-pulse`) i uruchom instalator ponownie.
- **Fedora: Hyprlanda nie ma w repozytoriach**: `./install.sh --with-hyprland` (COPR
  `lionheartp/Hyprland`, po pytaniu). Bez COPR: `--no-copr` – Quickshell zostanie zbudowany.
- **Debian 13: „Repozytorium trixie-backports nie jest włączone”**: dodaj backports (polecenie
  w [Uwagach dla dystrybucji](#uwagi-dla-poszczególnych-dystrybucji)) i `sudo apt update`.
- **Crash po aktualizacji Qt** (`apt upgrade`, `pacman -Syu`, `dnf upgrade`): Quickshell
  używa prywatnego API Qt i – gdy był budowany ze źródeł (albo z AUR) – musi być przebudowany
  po każdej zmianie wersji Qt: `./install.sh --rebuild` (z AUR: `yay -S quickshell` ponownie).
- **Mało RAM podczas kompilacji**: `LUASHELL_JOBS=2 ./install.sh --rebuild`.

## Licencja

[MIT](LICENSE) © Maciej
