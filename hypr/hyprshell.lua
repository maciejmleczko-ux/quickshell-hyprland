-- ---------------------------------------------------------------------------
--  hyprshell – integracja z Hyprlandem 0.55+ (konfiguracja w Lua)
--  Instalowany do: ~/.config/hypr/hyprshell.lua
--  Dołącz w ~/.config/hypr/hyprland.lua linią:
--      require("hyprshell")
--  (robi to `./install.sh --hypr-config`). Plik jest nadpisywany przy
--  ponownej instalacji – własne zmiany trzymaj w hyprland.lua.
--
--  Dla starszego Hyprlanda (hyprland.conf / hyprlang) użyj hyprshell.conf.
-- ---------------------------------------------------------------------------

local ipc = "qs -c hyprshell ipc call "

-- Start powłoki. hyprshell jest demonem powiadomień i sam rysuje tapetę –
-- nie uruchamiaj równolegle mako / dunst / swaync ani hyprpaper / swww / swaybg.
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c hyprshell")
end)

-- Launcher aplikacji
hl.bind("SUPER + D", hl.dsp.exec_cmd(ipc .. "shell toggleLauncher"))
hl.bind("SUPER + SPACE", hl.dsp.exec_cmd(ipc .. "shell toggleLauncher"))

-- Menu zasilania
hl.bind("SUPER + Escape", hl.dsp.exec_cmd(ipc .. "shell togglePowerMenu"))

-- Tryb „nie przeszkadzać” (DND)
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd(ipc .. "shell toggleDnd"))

-- Tapety: wybór tapety / losowa tapeta
hl.bind("SUPER + W", hl.dsp.exec_cmd(ipc .. "wallpaper togglePicker"))
hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd(ipc .. "wallpaper random"))

-- Motywy kolorystyczne (paleta + tapeta): panel „Wygląd” / następny motyw
-- Uwaga: w trybie Lua hyprshell nie zmienia kolorów ramek okien (`hyprctl keyword`
-- ma tam inną składnię lub nie działa) – ustaw je ręcznie w hyprland.lua.
hl.bind("SUPER + T", hl.dsp.exec_cmd(ipc .. "theme togglePicker"))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(ipc .. "theme next"))

-- Klawisze multimedialne (locked = działa też na ekranie blokady)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(ipc .. "media volumeUp"),       { repeating = true, locked = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(ipc .. "media volumeDown"),     { repeating = true, locked = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(ipc .. "media toggleMute"),     { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(ipc .. "media brightnessUp"),   { repeating = true, locked = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(ipc .. "media brightnessDown"), { repeating = true, locked = true })
