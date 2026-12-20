pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../common"
import "terminal.js" as Term

// Default terminal + shell prompt customisation (settings panel → Terminal).
//
// Terminal (Settings.terminal*): fully supported for kitty, colours also for foot.
//   kitty: ~/.config/kitty/<shell>.conf, included from kitty.conf by a marker block at its
//          end (kitty.conf is created if missing, backed up once to kitty.conf.bak-…);
//          applied live with SIGUSR1 (kitty reloads its config; background_opacity changes
//          need `dynamic_background_opacity yes`, which the include sets – effective after
//          the first kitty restart).
//   foot:  ~/.config/foot/<shell>-colors.ini, included from the top of foot.ini (new
//          windows only – foot has no config reload).
// Prompt (Settings.prompt*): the generated snippets live in ~/.config/<shell>/prompt/
//   prompt.bash / prompt.zsh / prompt.fish / starship.toml. The login shell's rc file
//   (~/.bashrc, ~/.zshrc) gets one marker block that sources the snippet; fish gets
//   ~/.config/fish/conf.d/<shell>-prompt.fish instead. With starship installed (engine
//   "auto" or "starship") the snippet runs `starship init` with STARSHIP_CONFIG pointing at
//   the generated starship.toml – the user's own ~/.config/starship.toml is not touched.
//
// Nothing is written before the user presses "Zastosuj" (sets the *Managed flag); while a
// flag is set, changes and – with "follow the shell theme" – theme switches apply live.
// "Przywróć" removes the blocks and the generated files. uninstall.sh does the same.
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME") ?? ""
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (root.home + "/.config")
    readonly property string name: Theme.shellName
    readonly property var markers: Term.markers(root.name)
    readonly property string helper: Quickshell.shellPath("scripts/userfiles.sh")

    readonly property string kittyConf: root.configHome + "/kitty/kitty.conf"
    readonly property string kittyInclude: root.configHome + "/kitty/" + root.name + ".conf"
    readonly property string footIni: root.configHome + "/foot/foot.ini"
    readonly property string footInclude: root.configHome + "/foot/" + root.name + "-colors.ini"
    readonly property string promptDir: root.configHome + "/" + root.name + "/prompt"

    // ── Detection (refresh() – run at startup and whenever the panel opens)
    readonly property var known: ["kitty", "foot", "alacritty", "wezterm", "ghostty"]
    property var installed: []           // subset of `known`
    property bool hasStarship: false
    property bool detected: false
    readonly property string envTerminal: (Quickshell.env("TERMINAL") ?? "").split("/").pop().split(" ")[0]
    // $TERMINAL when it is a known, installed terminal; else the first installed one (kitty first).
    readonly property string defaultTerminal: {
        if (root.installed.indexOf(root.envTerminal) >= 0) return root.envTerminal;
        return root.installed.length > 0 ? root.installed[0] : "";
    }
    readonly property bool hasKitty: root.installed.indexOf("kitty") >= 0
    readonly property bool hasFoot: root.installed.indexOf("foot") >= 0

    readonly property string loginShell: Term.shellKind(Quickshell.env("SHELL"))
    readonly property string zdotdir: Quickshell.env("ZDOTDIR") || root.home
    // The user file the prompt touches (shown in the panel before "Zastosuj").
    readonly property string rcFile: root.loginShell === "zsh" ? root.zdotdir + "/.zshrc"
        : root.loginShell === "fish" ? root.configHome + "/fish/conf.d/" + root.name + "-prompt.fish"
        : root.home + "/.bashrc"
    readonly property string engine: Settings.promptEngine === "shell" ? "shell"
        : Settings.promptEngine === "starship" || root.hasStarship ? "starship" : "shell"

    // ── Palette for the terminal: the shell theme, or another theme picked independently.
    readonly property var themeColors: {
        const id = String(Settings.terminalTheme ?? "");
        const t = id !== "" ? ThemeService.find(id) : null;
        return t ? Object.assign({ dark: t.dark }, t.colors) : Theme.colors;
    }
    readonly property string themeName: {
        const id = String(Settings.terminalTheme ?? "");
        const t = ThemeService.find(id !== "" ? id : ThemeService.current);
        return id === "" && ThemeService.mode === "wallpaper" ? "z tapety" : (t ? t.name : id);
    }
    readonly property var palette: Term.ansiPalette(root.themeColors)
    readonly property var options: Term.termOptions({
        font: Settings.terminalFont, fontSize: Settings.terminalFontSize, opacity: Settings.terminalOpacity,
        padding: Settings.terminalPadding, cursor: Settings.terminalCursor, cursorBlink: Settings.terminalCursorBlink,
        tabBar: Settings.terminalTabBar
    })
    readonly property var promptOpts: Term.promptOptions({
        preset: Settings.promptPreset, userHost: Settings.promptUserHost, git: Settings.promptGit,
        status: Settings.promptStatus, time: Settings.promptTime, path: Settings.promptPath
    })
    readonly property var promptItems: Term.promptItems(root.promptOpts, root.themeColors)
    readonly property var presets: Term.PRESETS

    // Preview lines for the panel (rich text).
    function previewHtml(failed: bool, inRepo: bool): string {
        return Term.previewHtml(Term.promptPreview(root.promptItems, root.promptOpts, failed, inRepo), root.palette.fg);
    }
    function previewFor(preset: string): string {
        const o = Object.assign({}, root.promptOpts, { preset: preset });
        return Term.previewHtml(Term.promptPreview(Term.promptItems(o, root.themeColors), o, false, true), root.palette.fg);
    }
    function monoFamilies(): var { return Term.monoFirst(Qt.fontFamilies()) }

    property string lastError: ""
    property bool busy: q.length > 0 || runner.running

    function refresh(): void { if (!detector.running) detector.running = true }

    // ── Apply / restore
    function applyTerminal(): void {
        Settings.terminalManaged = true;
        root._writeTerminal();
    }
    function restoreTerminal(): void {
        Settings.terminalManaged = false;
        root._run(["block-remove", root.kittyConf, root.markers.begin, root.markers.end]);
        root._run(["block-remove", root.footIni, root.markers.begin, root.markers.end]);
        root._run(["remove", root.kittyInclude, root.footInclude]);
        root._run(["kitty-reload"]);
    }
    function applyPrompt(): void {
        Settings.promptManaged = true;
        root._writePrompt(true);
    }
    function restorePrompt(): void {
        Settings.promptManaged = false;
        for (const f of [root.home + "/.bashrc", root.zdotdir + "/.zshrc"])
            root._run(["block-remove", f, root.markers.begin, root.markers.end]);
        root._run(["remove", root.configHome + "/fish/conf.d/" + root.name + "-prompt.fish",
                   root.promptDir + "/prompt.bash", root.promptDir + "/prompt.zsh",
                   root.promptDir + "/prompt.fish", root.promptDir + "/starship.toml"]);
    }

    function _writeTerminal(): void {
        if (Settings.terminalManaged !== true) return;
        const opts = { name: root.name, palette: root.palette, options: root.options, themeName: root.themeName };
        root._run(["write", root.kittyInclude, Term.kittyConf(opts)]);
        root._run(["block-add", root.kittyConf, root.markers.begin, root.markers.end,
                   root.markers.begin + " (terminal, settings panel → Terminal)\ninclude " + root.name + ".conf\n" + root.markers.end + "\n",
                   "bottom"]);
        if (root.hasFoot) {
            root._run(["write", root.footInclude, Term.footColors(opts)]);
            root._run(["block-add", root.footIni, root.markers.begin, root.markers.end,
                       root.markers.begin + " (colours, settings panel → Terminal)\ninclude=" + root.footInclude + "\n" + root.markers.end + "\n",
                       "top"]);
        }
        root._run(["kitty-reload"]);
    }

    // touchRc: add the rc block (first "Zastosuj"); later rewrites only refresh the snippets.
    function _writePrompt(touchRc: bool): void {
        if (Settings.promptManaged !== true) return;
        const items = root.promptItems, o = root.promptOpts, d = root.promptDir;
        const star = d + "/starship.toml";
        root._run(["write", star, Term.starshipToml(items, o, root.name)]);
        root._run(["write", d + "/prompt.bash", Term.promptSnippet("bash", root.engine, Term.promptBash(items, o), star, root.name)]);
        root._run(["write", d + "/prompt.zsh", Term.promptSnippet("zsh", root.engine, Term.promptZsh(items, o), star, root.name)]);
        root._run(["write", d + "/prompt.fish", Term.promptSnippet("fish", root.engine, Term.promptFish(items, o), star, root.name)]);
        if (!touchRc) return;
        if (root.loginShell === "fish") {
            root._run(["write", root.rcFile, "# " + root.name + " prompt (settings panel → Terminal) – removed by „Przywróć”\n"
                       + "test -f '" + d + "/prompt.fish'; and source '" + d + "/prompt.fish'\n"]);
        } else {
            root._run(["block-add", root.rcFile, root.markers.begin, root.markers.end,
                       Term.rcBlock(root.name, root.loginShell, d + "/prompt." + root.loginShell), "bottom"]);
        }
    }

    // Serial queue of helper calls (they touch the same files).
    property var q: []
    function _run(args: var): void {
        root.q = root.q.concat([args]);
        if (!runner.running) root._next();
    }
    function _next(): void {
        if (root.q.length === 0) return;
        const a = root.q[0];
        root.q = root.q.slice(1);
        runner.command = ["bash", root.helper].concat(a);
        runner.running = true;
    }
    Process {
        id: runner
        stderr: StdioCollector {
            onStreamFinished: if (this.text.trim() !== "") root.lastError = this.text.trim()
        }
        onExited: (code, status) => Qt.callLater(root._next)
    }

    // ── Live updates while managed (debounced: sliders, theme crossfades).
    readonly property string terminalKey: JSON.stringify([root.palette, root.options, root.themeName, root.hasFoot])
    readonly property string promptKey: JSON.stringify([root.promptItems, root.promptOpts, root.engine])
    onTerminalKeyChanged: if (root.detected) termDebounce.restart()
    onPromptKeyChanged: if (root.detected) promptDebounce.restart()
    Timer { id: termDebounce; interval: 450; onTriggered: root._writeTerminal() }
    Timer { id: promptDebounce; interval: 600; onTriggered: root._writePrompt(false) }

    Process {
        id: detector
        command: ["sh", "-c", 'for t in "$@"; do command -v "$t" >/dev/null 2>&1 && echo "t $t"; done; '
            + 'command -v starship >/dev/null 2>&1 && echo s; true', "sh"].concat(root.known)
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.split("\n");
                root.installed = lines.filter(l => l.startsWith("t ")).map(l => l.slice(2).trim());
                root.hasStarship = lines.indexOf("s") >= 0;
                const first = !root.detected;
                root.detected = true;
                // Bring managed files up to date at startup (theme changed while the shell was off).
                if (first && Settings.ready) { root._writeTerminal(); root._writePrompt(false); }
            }
        }
    }
    Connections {
        target: Settings
        function onReadyChanged(): void { if (Settings.ready && root.detected) { root._writeTerminal(); root._writePrompt(false); } }
    }
    Component.onCompleted: root.refresh()
}
