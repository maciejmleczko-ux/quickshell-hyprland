import QtQuick
import QtTest
import Quickshell
import "../../common"
import "../../services"

// "Okna" and "Terminal" pages with the real HyprSettings / Terminal services: what they
// write (generated Hyprland include, kitty include, rc block) and when.
Item {
    id: top
    width: 900
    height: 2200
    Rectangle { anchors.fill: parent; color: "#24273a" }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: col.implicitHeight
        Column {
            id: col
            width: 860
            x: 20
            WindowsPage { id: winPage; width: 860; visible: ShellState.settingsSection === "windows" }
            TerminalPage { id: termPage; width: 860; visible: ShellState.settingsSection === "terminal" }
        }
    }

    function callsMatching(re) { return Quickshell.calls.filter(c => re.test(c.join(" "))) }
    function lastWrite(file) {
        const w = Quickshell.calls.filter(c => c[0] === "bash" && c[2] === "write" && c[3] === file);
        return w.length ? w[w.length - 1][4] : "";
    }
    // HyprSettings writes both includes in one `sh -c` call: [sh, -c, script, sh, helper, conf, confBody, lua, luaBody, reload]
    function lastHyprWrite() {
        const w = Quickshell.calls.filter(c => c[0] === "sh" && c[1] === "-c" && String(c[5]).endsWith("-settings.conf"));
        return w.length ? w[w.length - 1] : [];
    }

    TestCase {
        name: "SettingsPages"
        when: windowShown

        function initTestCase() {
            Quickshell.fakeOut = { "^hyprctl version": "{\"tag\": \"v0.53.1\"}", "command -v": "t kitty\nt foot\n" };
        }

        function test_1_windows_include() {
            tryVerify(() => HyprSettings.ready, 2000);
            compare(HyprSettings.newRuleSyntax, true);
            const first = lastHyprWrite();
            verify(first.length > 0, "include written at startup (also creates it)");
            compare(first[5], "/home/jan/.config/hypr/hyprshell-settings.conf");
            verify(!/decoration|windowrule/.test(first[6]), "nothing managed yet: " + first[6]);
            Settings.windowOpacityManaged = true;
            Settings.windowInactiveOpacity = 0.85;
            HyprSettings.setAppRule({ class: "kitty", active: 0.9, inactive: 0.8 });
            tryVerify(() => /windowrule = match:class \^\(kitty\)\$, opacity 0.9 override 0.8 override 1 override/.test(lastHyprWrite()[6]), 2000);
            const w = lastHyprWrite();
            verify(/inactive_opacity = 0.85/.test(w[6]), w[6]);
            verify(/hl\.window_rule\(\{ name = "hyprshell-opacity-1"/.test(w[8]), w[8]);
            compare(w[9], "1");
            // Live preview on open kitty windows only.
            Quickshell.calls = [];
            HyprSettings.previewApp("kitty", 0.7, 0.6);
            const p = callsMatching(/^hyprctl --batch/);
            compare(p.length, 1);
            verify(/address:0x55aa01 alpha 0.7/.test(p[0][2]) && !/55aa02/.test(p[0][2]), p[0][2]);
            // Open-window classes for the picker, without the ones that have a rule.
            compare(HyprSettings.openClasses().filter(c => !HyprSettings.hasAppRule(c)), ["firefox", "org.gnome.Nautilus"]);
            HyprSettings.toggleOpaque();
            verify(callsMatching(/^hyprctl dispatch setprop active opaque toggle$/).length === 1);
        }

        function test_2_windows_old_syntax_and_unmanage() {
            HyprSettings.versionTag = "v0.52.2";
            tryVerify(() => /windowrulev2 = opacity 0.9 override 0.8 override 1 override, class:\^\(kitty\)\$/.test(lastHyprWrite()[6]), 2000);
            HyprSettings.versionTag = "v0.53.1";
            Settings.windowOpacityManaged = false;
            HyprSettings.removeAppRule("kitty");
            tryVerify(() => !/decoration|windowrule/.test(lastHyprWrite()[6]), 2000);
            wait(100);
            if ("@SHOTS@" !== "") {
                Settings.windowRoundingManaged = true; Settings.windowRounding = 12;
                Settings.windowOpacityManaged = true; Settings.windowActiveOpacity = 0.96; Settings.windowInactiveOpacity = 0.86;
                Settings.windowDimManaged = true; Settings.windowDimInactive = true; Settings.windowDimStrength = 0.25;
                Settings.windowAppOpacity = [{ class: "kitty", active: 0.92, inactive: 0.82 }, { class: "firefox", active: 1, inactive: 0.95, opaqueFullscreen: true }];
                wait(600);
                grabImage(top).save("@SHOTS@/okna.png");
            }
        }

        function test_2b_eco_effects() {
            // Opt-in only: the low mode alone leaves Hyprland's effects alone.
            Performance.low = true;
            wait(600);
            verify(!/blur|shadow/.test(lastHyprWrite()[6]), lastHyprWrite()[6]);
            Settings.hyprEcoManaged = true;
            tryVerify(() => /^decoration:blur:passes = 1$/m.test(lastHyprWrite()[6]), 2000);
            const w = lastHyprWrite();
            verify(/^decoration:shadow:enabled = false$/m.test(w[6]), w[6]);
            verify(/^hl\.config\(\{ decoration = \{ blur = \{ passes = 1 \}, shadow = \{ enabled = false \} \} \}\)$/m.test(w[8]), w[8]);
            compare(w[9], "1");
            // Back to the balanced profile: the user's own values return (file without them + reload).
            Performance.low = false;
            tryVerify(() => !/blur|shadow/.test(lastHyprWrite()[6]), 2000);
            Settings.hyprEcoManaged = false;
        }

        function test_3_terminal_apply() {
            ShellState.settingsSection = "terminal";
            // The first detection ran before initTestCase set the fake output.
            Terminal.refresh();
            tryVerify(() => Terminal.installed.length === 2, 2000);
            compare(Terminal.installed, ["kitty", "foot"]);
            compare(Terminal.defaultTerminal, "kitty");
            compare(Terminal.loginShell, "zsh");
            compare(Terminal.rcFile, "/home/jan/.zshrc");
            wait(700);
            compare(callsMatching(/^bash \/shell\/scripts\/userfiles\.sh/).length, 0, "nothing written before Zastosuj");
            Terminal.applyTerminal();
            tryVerify(() => callsMatching(/kitty-reload/).length === 1, 2000);
            const inc = lastWrite("/home/jan/.config/kitty/hyprshell.conf");
            verify(/^background #1e1e2e$/m.test(inc), inc);
            verify(callsMatching(/block-add \/home\/jan\/.config\/kitty\/kitty.conf # >>> hyprshell >>> # <<< hyprshell <<< [\s\S]*include hyprshell.conf/).length === 1);
            verify(callsMatching(/block-add \/home\/jan\/.config\/foot\/foot.ini [\s\S]* top$/).length === 1);
            // Live while managed: opacity, then a theme switch (follow the shell theme).
            Settings.terminalOpacity = 0.9;
            tryVerify(() => /^background_opacity 0.9$/m.test(lastWrite("/home/jan/.config/kitty/hyprshell.conf")), 2000);
            Theme.colors = Object.assign({ dark: true }, ThemeService.find("tokyo-night").colors);
            tryVerify(() => /^background #1a1b26$/m.test(lastWrite("/home/jan/.config/kitty/hyprshell.conf")), 2000);
            // Independent theme.
            Settings.terminalTheme = "gruvbox-dark";
            tryVerify(() => /^background #282828$/m.test(lastWrite("/home/jan/.config/kitty/hyprshell.conf")), 2000);
            Settings.terminalTheme = "";
            Theme.colors = Object.assign({ dark: true }, ThemeService.find("catppuccin-mocha").colors);
        }

        function test_4_prompt_apply_restore() {
            Quickshell.calls = [];
            Settings.promptPreset = "powerline";
            Settings.promptUserHost = true;
            wait(800);
            compare(callsMatching(/prompt\.zsh/).length, 0, "prompt not managed yet");
            Terminal.applyPrompt();
            tryVerify(() => callsMatching(/block-add \/home\/jan\/.zshrc/).length === 1, 2000);
            const zsh = lastWrite("/home/jan/.config/hyprshell/prompt/prompt.zsh");
            verify(/add-zsh-hook precmd __hs_prompt/.test(zsh), zsh);
            verify(/%n/.test(zsh));
            const rc = callsMatching(/block-add \/home\/jan\/.zshrc/)[0];
            verify(/\[ -f '\/home\/jan\/.config\/hyprshell\/prompt\/prompt.zsh' \]/.test(rc[6]), rc[6]);
            compare(callsMatching(/\.bashrc/).length, 0, "only the login shell's rc file");
            if ("@SHOTS@" !== "") {
                Settings.terminalOpacity = 0.92; Settings.promptTime = true; Settings.terminalFontSize = 12;
                wait(700);
                grabImage(top).save("@SHOTS@/terminal.png");
            }
            Quickshell.calls = [];
            Terminal.restorePrompt();
            Terminal.restoreTerminal();
            tryVerify(() => callsMatching(/kitty-reload/).length === 1, 2000);
            verify(callsMatching(/block-remove \/home\/jan\/.zshrc/).length === 1);
            verify(callsMatching(/block-remove \/home\/jan\/.config\/kitty\/kitty.conf/).length === 1);
            verify(callsMatching(/remove .*kitty\/hyprshell.conf/).length === 1);
            compare(Settings.terminalManaged, false);
            compare(Settings.promptManaged, false);
        }
    }
}
