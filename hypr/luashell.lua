-- ---------------------------------------------------------------------------
--  luashell – integracja z Hyprlandem 0.55+ (konfiguracja w Lua)
--  Instalowany do: ~/.config/hypr/luashell.lua
--  Dołącz w ~/.config/hypr/hyprland.lua linią:
--      require("luashell")
--  (robi to `./install.sh --hypr-config`). Plik jest nadpisywany przy
--  ponownej instalacji – własne zmiany trzymaj w hyprland.lua.
--
--  Dla starszego Hyprlanda (hyprland.conf / hyprlang) użyj luashell.conf.
-- ---------------------------------------------------------------------------

-- Quickshell, którym startuje luashell. Instalator wpisuje tu pełną ścieżkę zainstalowanego
-- binarium, żeby inne `qs` w PATH (np. z Nixa) nie zostało użyte.
local qs = "qs"
local ipc = qs .. " -c luashell ipc call "

-- Start powłoki. luashell jest demonem powiadomień i sam rysuje tapetę –
-- nie uruchamiaj równolegle mako / dunst / swaync ani hyprpaper / swww / swaybg.
hl.on("hyprland.start", function()
    hl.exec_cmd(qs .. " -c luashell")
end)

-- Pełna lista skrótów: SUPER + / (albo SUPER + F1) pokazuje ściągę w powłoce.
-- Utrzymuj ten plik zgodny z luashell.conf i ze ściągą (modules/cheatsheet/Cheatsheet.qml).
local rep = { repeating = true }
local locked = { locked = true }
local reploc = { repeating = true, locked = true }

-- ── Szkło: rozmycie pod panelami powłoki ──
-- Launcher, panel „Wygląd”, menu zasilania, ściąga, powiadomienia, OSD, panel boczny,
-- panel multimediów, panel ustawień i dock są półprzezroczyste. blur = rozmycie tła warstwy (wymaga włączonego blur w decoration),
-- ignore_alpha = 0.5 – rozmywa tylko piksele o alfie > 0.5 (same panele, nie
-- przezroczystą resztę okna, przyciemnienie ani cień), no_anim – powłoka animuje się
-- sama (wyrasta z wyspy). Wyspa (luashell-island) jest nieprzezroczysta.
hl.layer_rule({
    name = "luashell-glass",
    match = { namespace = "^luashell-(launcher|appearance|power|cheatsheet|notifications|osd|sidebar|media|dock|settings|desktop-edit|welcome)$" },
    blur = true,
    ignore_alpha = 0.5,
    no_anim = true,
})
-- Widżety pulpitu (zegar, GitHub) – bez animacji Hyprlanda, bez rozmycia.
hl.layer_rule({
    name = "luashell-widgets",
    match = { namespace = "^luashell-widgets$" },
    no_anim = true,
})

-- ── Aplikacje ──
hl.bind("SUPER + D", hl.dsp.exec_cmd(ipc .. "shell toggleLauncher"))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd(ipc .. "shell toggleLauncher"))

-- ── Wygląd: motywy (paleta + tapeta) i tapety ──
-- Uwaga: w trybie Lua luashell nie zmienia kolorów ramek okien (`hyprctl keyword`
-- ma tam inną składnię lub nie działa) – ustaw je ręcznie w hyprland.lua.
hl.bind("SUPER + T", hl.dsp.exec_cmd(ipc .. "theme togglePicker"))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(ipc .. "theme next"))
hl.bind("SUPER + CTRL + T", hl.dsp.exec_cmd(ipc .. "theme previous"))
hl.bind("SUPER + ALT + T", hl.dsp.exec_cmd(ipc .. "theme fromWallpaper"))
hl.bind("SUPER + W", hl.dsp.exec_cmd(ipc .. "wallpaper togglePicker"))
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd(ipc .. "wallpaper random"))
hl.bind("SUPER + CTRL + W", hl.dsp.exec_cmd(ipc .. "wallpaper next"))
hl.bind("SUPER + CTRL + SHIFT + W", hl.dsp.exec_cmd(ipc .. "wallpaper previous"))
hl.bind("SUPER + CTRL + ALT + W", hl.dsp.exec_cmd(ipc .. "wallpaper toggleSlideshow"))

-- ── Powiadomienia ──
hl.bind("SUPER + N", hl.dsp.exec_cmd(ipc .. "notifications dismissLatest"))
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd(ipc .. "shell toggleDnd"))
hl.bind("SUPER + CTRL + N", hl.dsp.exec_cmd(ipc .. "notifications clearAll"))
hl.bind("SUPER + ALT + N", hl.dsp.exec_cmd(ipc .. "notifications invokeLatest"))

-- ── Multimedia (locked = działa też na ekranie blokady) ──
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd(ipc .. "media playPause"), locked)
hl.bind("XF86AudioPause", hl.dsp.exec_cmd(ipc .. "media playPause"), locked)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd(ipc .. "media next"), locked)
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd(ipc .. "media previous"), locked)
hl.bind("XF86AudioStop", hl.dsp.exec_cmd(ipc .. "media stop"), locked)
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(ipc .. "media volumeUp"), reploc)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(ipc .. "media volumeDown"), reploc)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(ipc .. "media toggleMute"), locked)
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd(ipc .. "media toggleMicMute"), locked)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd(ipc .. "media brightnessUp"), reploc)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(ipc .. "media brightnessDown"), reploc)
-- To samo bez klawiszy multimedialnych
hl.bind("SUPER + ALT + SPACE", hl.dsp.exec_cmd(ipc .. "media playPause"))
hl.bind("SUPER + ALT + Right", hl.dsp.exec_cmd(ipc .. "media next"))
hl.bind("SUPER + ALT + Left", hl.dsp.exec_cmd(ipc .. "media previous"))
hl.bind("SUPER + ALT + Up", hl.dsp.exec_cmd(ipc .. "media volumeUp"), rep)
hl.bind("SUPER + ALT + Down", hl.dsp.exec_cmd(ipc .. "media volumeDown"), rep)
hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd(ipc .. "media toggleMute"))
hl.bind("SUPER + ALT + SHIFT + M", hl.dsp.exec_cmd(ipc .. "media toggleMicMute"))
hl.bind("SUPER + ALT + SHIFT + Up", hl.dsp.exec_cmd(ipc .. "media brightnessUp"), rep)
hl.bind("SUPER + ALT + SHIFT + Down", hl.dsp.exec_cmd(ipc .. "media brightnessDown"), rep)
-- Panel multimediów (winyl, korektor, teksty). Nie SUPER + M – domyślna konfiguracja ma tam exit.
hl.bind("SUPER + O", hl.dsp.exec_cmd(ipc .. "shell toggleMediaPanel"))
hl.bind("SUPER + SHIFT + O", hl.dsp.exec_cmd(ipc .. "mediaPanel showLyrics"))

-- ── Wyspa (górny pasek) ──
hl.bind("SUPER + I", hl.dsp.exec_cmd(ipc .. "island toggle"))
hl.bind("SUPER + SHIFT + B", hl.dsp.exec_cmd(ipc .. "island toggleBar"))
hl.bind("SUPER + ALT + W", hl.dsp.exec_cmd(ipc .. "weather toggle"))

-- ── Panel boczny i narzędzia ──
hl.bind("SUPER + A", hl.dsp.exec_cmd(ipc .. "shell toggleSidebar"))
hl.bind("SUPER + SHIFT + A", hl.dsp.exec_cmd(ipc .. "shell openSidebarTab notes"))
hl.bind("SUPER + CTRL + A", hl.dsp.exec_cmd(ipc .. "shell openSidebarTab calendar"))
hl.bind("SUPER + ALT + P", hl.dsp.exec_cmd(ipc .. "timers togglePomodoro"))
hl.bind("SUPER + ALT + S", hl.dsp.exec_cmd(ipc .. "timers toggleStopwatch"))
hl.bind("SUPER + CTRL + P", hl.dsp.exec_cmd(ipc .. "timers startTimer 25"))
-- Edycja pulpitu: widżety (zegary, statystyki, wizualizer …) na pustym pulpicie.
hl.bind("SUPER + CTRL + E", hl.dsp.exec_cmd(ipc .. "desktop toggleEdit"))
-- Bieżące okno w pełni nieprzezroczyste / z powrotem (w trybie Lua niedostępne – brak `hyprctl dispatch setprop`).
hl.bind("SUPER + CTRL + O", hl.dsp.exec_cmd(ipc .. "windows toggleOpaque"))

-- ── Dock ──
hl.bind("SUPER + SHIFT + D", hl.dsp.exec_cmd(ipc .. "dock toggle"))

-- ── Powłoka ──
-- Przeładowanie; gdy powłoka nie działa (ipc zwraca błąd) – uruchamia ją.
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd(ipc .. "shell reload || " .. qs .. " -c luashell -n -d"))
hl.bind("SUPER + slash", hl.dsp.exec_cmd(ipc .. "shell toggleCheatsheet"))
hl.bind("SUPER + F1", hl.dsp.exec_cmd(ipc .. "shell toggleCheatsheet"))
-- Panel ustawień (skala, czcionki, motyw, pasek, dock, okna: rogi i przezroczystość, terminal …).
hl.bind("SUPER + comma", hl.dsp.exec_cmd(ipc .. "shell toggleSettings"))

-- ── Zasilanie ──
-- Wylogowanie, restart i wyłączenie celowo tylko przez menu (SUPER + Escape, potem E / R / P).
hl.bind("SUPER + Escape", hl.dsp.exec_cmd(ipc .. "shell togglePowerMenu"))
hl.bind("SUPER + CTRL + L", hl.dsp.exec_cmd(ipc .. "power lock"))
hl.bind("SUPER + CTRL + S", hl.dsp.exec_cmd(ipc .. "power suspend"))

-- ── Ustawienia z panelu powłoki ──
-- Panel ustawień (SUPER + , → Okna) zapisuje tu zaokrąglenie rogów, przezroczystość
-- i przyciemnianie okien (hl.config({ decoration = { … } })) oraz reguły przezroczystości
-- aplikacji (hl.window_rule) i przeładowuje Hyprlanda – w trybie Lua `hyprctl keyword` nie
-- działa. Plik jest generowany; gdy go nie ma (albo nie da się go wczytać), nic się nie
-- dzieje. Wolisz ustawiać to sam? Usuń ten blok i ustaw decoration.* w hyprland.lua.
pcall(function()
    local base = os.getenv("XDG_CONFIG_HOME")
    if base == nil or base == "" then base = os.getenv("HOME") .. "/.config" end
    dofile(base .. "/hypr/luashell-settings.lua")
end)
