.pragma library

// Terminal customisation (services/Terminal.qml, settings panel → Terminal).
// Pure functions, so they can be tested outside Qt: node --test tests/terminal.test.mjs
//
//   ansiPalette(colors)      shell palette (themes/*.json "colors") → 16 ANSI colours + extras
//   kittyConf(opts)          ~/.config/kitty/<name>.conf (included from kitty.conf)
//   footColors(opts)         ~/.config/foot/<name>-colors.ini (included from foot.ini)
//   promptItems(opts)        abstract prompt description, rendered by:
//   promptBash / promptZsh / promptFish / starshipToml / promptPreview
//   rcBlock(name, shell)     marker block appended to ~/.bashrc / ~/.zshrc

// ─────────────────────────────────────────────────────────────── colours ──

function hexToRgb(h) {
    const m = /^#?([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$/i.exec(String(h || "").trim());
    if (!m) return null;
    let s = m[1].toLowerCase();
    if (s.length === 3) s = s.split("").map(x => x + x).join("");
    if (s.length === 8) s = s.slice(2); // Qt's #AARRGGBB
    return [0, 2, 4].map(i => parseInt(s.slice(i, i + 2), 16) / 255);
}

function rgbToHex(rgb) {
    return "#" + rgb.map(v => Math.round(Math.max(0, Math.min(1, v)) * 255).toString(16).padStart(2, "0")).join("");
}

function norm(h, fallback) {
    const rgb = hexToRgb(h);
    return rgb ? rgbToHex(rgb) : fallback;
}

function rgbToHsl(rgb) {
    const [r, g, b] = rgb;
    const mx = Math.max(r, g, b), mn = Math.min(r, g, b);
    const l = (mx + mn) / 2;
    if (mx === mn) return [0, 0, l];
    const d = mx - mn;
    const s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
    let h;
    if (mx === r) h = (g - b) / d + (g < b ? 6 : 0);
    else if (mx === g) h = (b - r) / d + 2;
    else h = (r - g) / d + 4;
    return [h * 60, s, l];
}

function hslToRgb(hsl) {
    let [h, s, l] = hsl;
    h = ((h % 360) + 360) % 360 / 360;
    if (s <= 0) return [l, l, l];
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    const p = 2 * l - q;
    const f = t => {
        t = (t + 1) % 1;
        if (t < 1 / 6) return p + (q - p) * 6 * t;
        if (t < 1 / 2) return q;
        if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
        return p;
    };
    return [f(h + 1 / 3), f(h), f(h - 1 / 3)];
}

function lin(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
function luminance(hex) {
    const c = hexToRgb(hex) || [0, 0, 0];
    return 0.2126 * lin(c[0]) + 0.7152 * lin(c[1]) + 0.0722 * lin(c[2]);
}
function contrast(a, b) {
    const la = luminance(a), lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

// Lightness shifted by d (−1…1).
function shade(hex, d) {
    const hsl = rgbToHsl(hexToRgb(hex) || [0, 0, 0]);
    hsl[2] = Math.max(0, Math.min(1, hsl[2] + d));
    return rgbToHex(hslToRgb(hsl));
}

function mix(a, b, t) {
    const x = hexToRgb(a) || [0, 0, 0], y = hexToRgb(b) || [0, 0, 0];
    return rgbToHex(x.map((v, i) => v + (y[i] - v) * t));
}

// Move the lightness of `hex` away from `bg` until the contrast reaches `min`.
function readable(hex, bg, dark, min) {
    let c = hex;
    for (let i = 0; i < 30 && contrast(c, bg) < min; i++) c = shade(c, dark ? 0.03 : -0.03);
    return c;
}

const DEFAULT_COLORS = {
    dark: true, bg: "#1e1e2e", bgAlt: "#181825", surface: "#313244", surfaceHi: "#45475a",
    fg: "#cdd6f4", fgDim: "#a6adc8", accent: "#89b4fa", accentAlt: "#cba6f7",
    good: "#a6e3a1", warn: "#f9e2af", bad: "#f38ba8"
};

// Shell palette → terminal palette:
//   { dark, bg, fg, cursor, cursorText, selectionBg, selectionFg, url, tabActiveBg, tabActiveFg,
//     tabInactiveBg, tabInactiveFg, tabBarBg, borderActive, borderInactive, ansi: [16 × "#rrggbb"] }
// ANSI 1–6 come from bad / good / warn / accent / accentAlt and a cyan derived from accent
// (hue 185°); 0/7/8/15 from the surfaces and text colours. Every hue colour gets at least
// 3:1 contrast against the background so `ls` stays readable on both dark and light themes.
function ansiPalette(colors) {
    const c = {};
    const src = colors || {};
    for (const k of Object.keys(DEFAULT_COLORS)) c[k] = k === "dark" ? src.dark !== false : norm(src[k], DEFAULT_COLORS[k]);
    if (src.dark === undefined) c.dark = luminance(c.bg) < 0.25;
    const dark = c.dark;
    const bg = c.bg;

    const accHsl = rgbToHsl(hexToRgb(c.accent));
    const goodHsl = rgbToHsl(hexToRgb(c.good));
    const cyan = rgbToHex(hslToRgb([185, Math.max(0.35, (accHsl[1] + goodHsl[1]) / 2), (accHsl[2] + goodHsl[2]) / 2]));

    const hue = [c.bad, c.good, c.warn, c.accent, c.accentAlt, cyan].map(x => readable(x, bg, dark, 3));
    const brightStep = dark ? 0.07 : -0.07;
    const black = dark ? c.surfaceHi : readable(c.fgDim, bg, false, 4.5);
    const white = dark ? c.fgDim : c.surfaceHi;
    const ansi = [
        black, ...hue, white,
        dark ? shade(c.surfaceHi, 0.12) : mix(black, bg, 0.25),
        ...hue.map(x => readable(shade(x, brightStep), bg, dark, 3)),
        dark ? c.fg : c.surface
    ];
    return {
        dark: dark, bg: bg, fg: c.fg,
        cursor: c.accent, cursorText: bg,
        selectionBg: c.surfaceHi, selectionFg: c.fg,
        url: c.accent,
        tabActiveBg: c.accent, tabActiveFg: bg,
        tabInactiveBg: c.surface, tabInactiveFg: c.fgDim,
        tabBarBg: c.bgAlt,
        borderActive: c.accent, borderInactive: c.surfaceHi,
        ansi: ansi
    };
}

// ──────────────────────────────────────────────────────────────── kitty ──

const CURSORS = ["block", "beam", "underline"];
const TAB_STYLES = ["powerline", "slant", "separator", "hidden"];

function clamp(v, lo, hi, d) {
    const n = Number(v);
    return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : d;
}

// Clean terminal options (Settings.terminal* keys) with defaults.
function termOptions(o) {
    o = o || {};
    const font = String(o.font ?? "").replace(/[\r\n]/g, "").trim();
    return {
        font: font,
        fontSize: Math.round(clamp(o.fontSize, 6, 32, 11) * 2) / 2,
        opacity: Math.round(clamp(o.opacity, 0.3, 1, 1) * 100) / 100,
        padding: Math.round(clamp(o.padding, 0, 40, 8)),
        cursor: CURSORS.indexOf(o.cursor) >= 0 ? o.cursor : "beam",
        cursorBlink: o.cursorBlink !== false,
        tabBar: TAB_STYLES.indexOf(o.tabBar) >= 0 ? o.tabBar : "powerline"
    };
}

function headerLines(name, comment, what) {
    return comment + " Generated by " + name + " (settings panel → Terminal) – do not edit, it is overwritten.\n"
         + comment + " " + what + "\n";
}

// opts = { name, palette (ansiPalette result), options (termOptions input), themeName }
function kittyConf(opts) {
    const p = opts.palette || ansiPalette(null);
    const o = termOptions(opts.options);
    const name = opts.name || "hyprshell";
    let s = headerLines(name, "#", "Included at the end of kitty.conf; „Przywróć” in the panel removes the include.");
    s += "# Colours: " + (opts.themeName || "shell theme") + "\n\n";
    if (o.font !== "") s += "font_family " + o.font + "\n";
    s += "font_size " + o.fontSize + "\n";
    // Needed for background_opacity changes to apply on a config reload (SIGUSR1).
    s += "dynamic_background_opacity yes\n";
    s += "background_opacity " + o.opacity + "\n";
    s += "window_padding_width " + o.padding + "\n";
    s += "cursor_shape " + o.cursor + "\n";
    s += "cursor_blink_interval " + (o.cursorBlink ? "-1" : "0") + "\n";
    if (o.tabBar === "slant") s += "tab_bar_style powerline\ntab_powerline_style slanted\n";
    else if (o.tabBar === "powerline") s += "tab_bar_style powerline\ntab_powerline_style angled\n";
    else s += "tab_bar_style " + o.tabBar + "\n";
    s += "\nforeground " + p.fg + "\nbackground " + p.bg + "\n"
       + "selection_foreground " + p.selectionFg + "\nselection_background " + p.selectionBg + "\n"
       + "cursor " + p.cursor + "\ncursor_text_color " + p.cursorText + "\n"
       + "url_color " + p.url + "\n"
       + "active_border_color " + p.borderActive + "\ninactive_border_color " + p.borderInactive + "\n"
       + "active_tab_foreground " + p.tabActiveFg + "\nactive_tab_background " + p.tabActiveBg + "\n"
       + "inactive_tab_foreground " + p.tabInactiveFg + "\ninactive_tab_background " + p.tabInactiveBg + "\n"
       + "tab_bar_background " + p.tabBarBg + "\n\n";
    p.ansi.forEach((col, i) => { s += "color" + i + " " + col + "\n"; });
    return s;
}

// foot: [colors] section only (foot has no live reload – new windows pick it up).
function footColors(opts) {
    const p = opts.palette || ansiPalette(null);
    const o = termOptions(opts.options);
    const h = x => x.replace(/^#/, "");
    let s = headerLines(opts.name || "hyprshell", "#", "Included at the top of foot.ini; „Przywróć” in the panel removes the include.");
    s += "\n[colors]\nalpha=" + o.opacity + "\nforeground=" + h(p.fg) + "\nbackground=" + h(p.bg) + "\n"
       + "selection-foreground=" + h(p.selectionFg) + "\nselection-background=" + h(p.selectionBg) + "\n";
    for (let i = 0; i < 8; i++) s += "regular" + i + "=" + h(p.ansi[i]) + "\n";
    for (let i = 0; i < 8; i++) s += "bright" + i + "=" + h(p.ansi[i + 8]) + "\n";
    return s;
}

// Marker comments around everything the shell adds to a user's file.
function markers(name) {
    return { begin: "# >>> " + name + " >>>", end: "# <<< " + name + " <<<" };
}

// ─────────────────────────────────────────────────────────────── prompt ──

const PRESETS = [
    { id: "minimal", name: "Minimalny ❯" },
    { id: "arrow", name: "Strzałka →" },
    { id: "lambda", name: "Lambda λ" },
    { id: "powerline", name: "Powerline" },
    { id: "twoline", name: "Dwulinijkowy ╭─╰─" },
    { id: "classic", name: "Klasyczny user@host:~$" }
];
const PATH_STYLES = ["short", "full", "last"];

function promptOptions(o) {
    o = o || {};
    return {
        preset: PRESETS.some(p => p.id === o.preset) ? o.preset : "minimal",
        userHost: o.userHost === true,
        git: o.git !== false,
        status: o.status !== false,
        time: o.time === true,
        path: PATH_STYLES.indexOf(o.path) >= 0 ? o.path : "short"
    };
}

// Prompt as a list of items (renderer-independent):
//   { t: "text", s, fg?, bg?, bold? }        literal text
//   { t: "user" | "host" | "path" | "time", fg?, bg?, bold? }
//   { t: "sym", s, fg, err?, bg? }           status symbol: fg on success, `err` after a failure
//   { t: "git", fg?, bg?, pre?, post? }      " <branch>" only inside a git repo
//   { t: "if-git", yes: [items], no: [items] }
//   { t: "nl" }
// Colours are palette hex values; null = terminal default.
function promptItems(opts, colors) {
    const o = promptOptions(opts);
    const c = {};
    for (const k of Object.keys(DEFAULT_COLORS)) c[k] = k === "dark" ? (colors || {}).dark !== false : norm((colors || {})[k], DEFAULT_COLORS[k]);
    const symFg = o.status ? c.good : c.accent;
    const err = o.status ? c.bad : null;
    const items = [];
    const sp = () => items.push({ t: "text", s: " " });
    const userHost = (fg, bold) => {
        items.push({ t: "user", fg: fg, bold: bold }, { t: "text", s: "@", fg: c.fgDim }, { t: "host", fg: fg, bold: bold });
    };
    const gitItem = () => { if (o.git) items.push({ t: "git", fg: c.accentAlt, pre: " " + "\ue0a0 " }); };
    const timeItem = () => { if (o.time) items.push({ t: "text", s: " " }, { t: "time", fg: c.fgDim }); };

    switch (o.preset) {
    case "arrow":
        items.push({ t: "sym", s: "→", fg: symFg, err: err, bold: true }); sp();
        if (o.userHost) { userHost(c.good, false); sp(); }
        items.push({ t: "path", fg: c.accent, bold: true });
        gitItem(); timeItem(); sp();
        break;
    case "lambda":
        items.push({ t: "sym", s: "λ", fg: o.status ? c.accentAlt : c.accentAlt, err: err, bold: true }); sp();
        if (o.userHost) { userHost(c.good, false); sp(); }
        items.push({ t: "path", fg: c.accent });
        gitItem(); timeItem();
        items.push({ t: "text", s: " ›", fg: c.fgDim }); sp();
        break;
    case "powerline": {
        // Segments: [user@host] [path] [git] [time], each on its own background, joined by .
        const SEP = "\ue0b0";
        const segs = [];
        if (o.userHost) segs.push({ bg: c.accentAlt, fg: c.bg, kind: "uh" });
        segs.push({ bg: c.accent, fg: c.bg, kind: "path" });
        if (o.time) segs.push({ bg: c.surfaceHi, fg: c.fg, kind: "time" });
        const put = seg => {
            if (seg.kind === "uh") {
                items.push({ t: "text", s: " ", bg: seg.bg },
                           { t: "user", fg: seg.fg, bg: seg.bg, bold: true }, { t: "text", s: "@", fg: seg.fg, bg: seg.bg },
                           { t: "host", fg: seg.fg, bg: seg.bg, bold: true }, { t: "text", s: " ", bg: seg.bg });
            } else if (seg.kind === "path") {
                items.push({ t: "text", s: " ", bg: seg.bg }, { t: "path", fg: seg.fg, bg: seg.bg, bold: true }, { t: "text", s: " ", bg: seg.bg });
            } else {
                items.push({ t: "text", s: " ", bg: seg.bg }, { t: "time", fg: seg.fg, bg: seg.bg }, { t: "text", s: " ", bg: seg.bg });
            }
        };
        segs.forEach((seg, i) => {
            if (i > 0) items.push({ t: "text", s: SEP, fg: segs[i - 1].bg, bg: seg.bg });
            put(seg);
        });
        const last = segs[segs.length - 1].bg;
        if (o.git) {
            items.push({ t: "if-git",
                yes: [{ t: "text", s: SEP, fg: last, bg: c.surface },
                      { t: "git", fg: c.fg, bg: c.surface, pre: " \ue0a0 ", post: " " },
                      { t: "text", s: SEP, fg: c.surface }],
                no: [{ t: "text", s: SEP, fg: last }] });
        } else {
            items.push({ t: "text", s: SEP, fg: last });
        }
        if (o.status) { items.push({ t: "text", s: " " }, { t: "sym", s: "❯", fg: c.good, err: c.bad, bold: true }); }
        sp();
        break;
    }
    case "twoline":
        items.push({ t: "text", s: "╭─ ", fg: c.fgDim });
        if (o.userHost) { userHost(c.good, true); items.push({ t: "text", s: " in ", fg: c.fgDim }); }
        items.push({ t: "path", fg: c.accent, bold: true });
        gitItem(); timeItem();
        items.push({ t: "nl" }, { t: "text", s: "╰─", fg: c.fgDim }, { t: "sym", s: "❯", fg: symFg, err: err, bold: true });
        sp();
        break;
    case "classic":
        if (o.userHost) { userHost(c.good, true); items.push({ t: "text", s: ":", fg: c.fg }); }
        items.push({ t: "path", fg: c.accent, bold: true });
        gitItem(); timeItem();
        items.push({ t: "sym", s: "$", fg: o.status ? c.fg : c.fg, err: err });
        sp();
        break;
    default: // minimal
        if (o.userHost) { userHost(c.good, false); sp(); }
        items.push({ t: "path", fg: c.accent, bold: true });
        gitItem(); timeItem(); sp();
        items.push({ t: "sym", s: "❯", fg: symFg, err: err, bold: true });
        sp();
    }
    return items;
}

function rgbTriplet(hex) {
    return (hexToRgb(hex) || [0, 0, 0]).map(v => Math.round(v * 255)).join(";");
}

// ── bash: PS1 rebuilt by PROMPT_COMMAND (status + git branch). The branch is kept in a
// variable and referenced as ${__hs_git} so that its value is never expanded again.
function bashStyle(it) {
    let s = "\\e[0";
    if (it.bold) s += ";1";
    if (it.fg) s += ";38;2;" + rgbTriplet(it.fg);
    if (it.bg) s += ";48;2;" + rgbTriplet(it.bg);
    return "\\[" + s + "m\\]";
}

function bashEsc(s) { return s.replace(/\\/g, "\\\\").replace(/'/g, "'\\''").replace(/\$/g, "\\$").replace(/`/g, "\\`") }

function promptBash(items, opts) {
    const o = promptOptions(opts);
    const pathCode = o.path === "full" ? "${PWD}" : o.path === "last" ? "\\W" : "\\w";
    const lines = [];
    const add = (indent, str) => lines.push(indent + "PS1+='" + str + "'");
    const emit = (list, indent, inGit) => {
        for (const it of list) {
            const st = it.t === "nl" ? "" : bashStyle(it);
            switch (it.t) {
            case "text": add(indent, st + bashEsc(it.s)); break;
            case "user": add(indent, st + "\\u"); break;
            case "host": add(indent, st + "\\h"); break;
            case "path": add(indent, st + pathCode); break;
            case "time": add(indent, st + "\\A"); break;
            case "nl": add(indent, "\\[\\e[0m\\]\\n"); break;
            case "git":
                if (inGit) { add(indent, st + bashEsc(it.pre || " ") + "${__hs_git}" + bashEsc(it.post || "")); break; }
                lines.push(indent + "if [ -n \"$__hs_git\" ]; then");
                add(indent + "    ", st + bashEsc(it.pre || " ") + "${__hs_git}" + bashEsc(it.post || ""));
                lines.push(indent + "fi");
                break;
            case "if-git":
                lines.push(indent + "if [ -n \"$__hs_git\" ]; then");
                emit(it.yes, indent + "    ", true);
                if (it.no.length > 0) { lines.push(indent + "else"); emit(it.no, indent + "    "); }
                lines.push(indent + "fi");
                break;
            case "sym":
                if (it.err) {
                    lines.push(indent + "if [ \"$__hs_status\" -eq 0 ]; then");
                    add(indent + "    ", st + bashEsc(it.s));
                    lines.push(indent + "else");
                    add(indent + "    ", bashStyle(Object.assign({}, it, { fg: it.err })) + bashEsc(it.s));
                    lines.push(indent + "fi");
                } else {
                    add(indent, st + bashEsc(it.s));
                }
                break;
            }
        }
    };
    emit(items, "    ", false);
    return "__hs_prompt() {\n"
        + "    local __hs_status=$?\n"
        + "    __hs_git=\"\"\n"
        + (o.git ? "    __hs_git=\"$(git symbolic-ref --short HEAD 2>/dev/null)\"\n" : "")
        + "    PS1=''\n"
        + lines.join("\n") + "\n"
        + "    PS1+='\\[\\e[0m\\]'\n"
        + "}\n"
        + "case \";${PROMPT_COMMAND[*]:-};\" in\n"
        + "    *\";__hs_prompt;\"*) ;;\n"
        + "    *) PROMPT_COMMAND=\"__hs_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}\" ;;\n"
        + "esac\n";
}

// ── zsh: PROMPT rebuilt in precmd; % in the branch name is doubled (no PROMPT_SUBST).
function zshStyle(it) {
    let s = "%f%k%b";
    if (it.bold) s += "%B";
    if (it.fg) s += "%F{" + norm(it.fg, "#ffffff") + "}";
    if (it.bg) s += "%K{" + norm(it.bg, "#000000") + "}";
    return s;
}
function zshEsc(s) { return s.replace(/%/g, "%%").replace(/'/g, "'\\''") }

function promptZsh(items, opts) {
    const o = promptOptions(opts);
    const pathCode = o.path === "full" ? "%/" : o.path === "last" ? "%1~" : "%~";
    const lines = [];
    const add = (indent, str) => lines.push(indent + "PROMPT+='" + str + "'");
    const emit = (list, indent, inGit) => {
        for (const it of list) {
            const st = it.t === "nl" ? "" : zshStyle(it);
            switch (it.t) {
            case "text": add(indent, st + zshEsc(it.s)); break;
            case "user": add(indent, st + "%n"); break;
            case "host": add(indent, st + "%m"); break;
            case "path": add(indent, st + pathCode); break;
            case "time": add(indent, st + "%T"); break;
            case "nl": lines.push(indent + "PROMPT+='%f%k%b'$'\\n'"); break;
            case "git":
                if (inGit) { lines.push(indent + "PROMPT+='" + st + zshEsc(it.pre || " ") + "'\"${__hs_git//\\%/%%}\"'" + zshEsc(it.post || "") + "'"); break; }
                lines.push(indent + "if [[ -n $__hs_git ]]; then");
                lines.push(indent + "    PROMPT+='" + st + zshEsc(it.pre || " ") + "'\"${__hs_git//\\%/%%}\"'" + zshEsc(it.post || "") + "'");
                lines.push(indent + "fi");
                break;
            case "if-git":
                lines.push(indent + "if [[ -n $__hs_git ]]; then");
                emit(it.yes, indent + "    ", true);
                if (it.no.length > 0) { lines.push(indent + "else"); emit(it.no, indent + "    "); }
                lines.push(indent + "fi");
                break;
            case "sym":
                if (it.err) {
                    lines.push(indent + "if (( __hs_status == 0 )); then");
                    add(indent + "    ", st + zshEsc(it.s));
                    lines.push(indent + "else");
                    add(indent + "    ", zshStyle(Object.assign({}, it, { fg: it.err })) + zshEsc(it.s));
                    lines.push(indent + "fi");
                } else {
                    add(indent, st + zshEsc(it.s));
                }
                break;
            }
        }
    };
    emit(items, "    ", false);
    return "__hs_prompt() {\n"
        + "    local __hs_status=$?\n"
        + "    local __hs_git=\"\"\n"
        + (o.git ? "    __hs_git=\"$(git symbolic-ref --short HEAD 2>/dev/null)\"\n" : "")
        + "    PROMPT=''\n"
        + lines.join("\n") + "\n"
        + "    PROMPT+='%f%k%b'\n"
        + "}\n"
        + "autoload -Uz add-zsh-hook\n"
        + "add-zsh-hook precmd __hs_prompt\n";
}

// ── fish: fish_prompt function (conf.d file).
function fishEsc(s) { return s.replace(/\\/g, "\\\\").replace(/'/g, "\\'") }
function fishStyle(it) {
    let s = "set_color normal; ";
    const args = [];
    if (it.bold) args.push("--bold");
    if (it.bg) args.push("--background", norm(it.bg, "#000000").slice(1));
    args.push(it.fg ? norm(it.fg, "#ffffff").slice(1) : "normal");
    return s + "set_color " + args.join(" ") + "; ";
}

function promptFish(items, opts) {
    const o = promptOptions(opts);
    const pathCode = o.path === "full" ? "$PWD" : o.path === "last" ? "(basename -- $PWD)" : "(string replace -r -- \"^$HOME\" '~' $PWD)";
    const lines = [];
    const emit = (list, indent, inGit) => {
        for (const it of list) {
            const st = it.t === "nl" ? "" : fishStyle(it);
            switch (it.t) {
            case "text": lines.push(indent + st + "echo -n '" + fishEsc(it.s) + "'"); break;
            case "user": lines.push(indent + st + "echo -n $USER"); break;
            case "host": lines.push(indent + st + "echo -n (prompt_hostname)"); break;
            case "path": lines.push(indent + st + "echo -n " + pathCode); break;
            case "time": lines.push(indent + st + "echo -n (date +%H:%M)"); break;
            case "nl": lines.push(indent + "set_color normal; echo"); break;
            case "git":
                if (inGit) { lines.push(indent + st + "echo -n '" + fishEsc(it.pre || " ") + "'$__hs_git'" + fishEsc(it.post || "") + "'"); break; }
                lines.push(indent + "if test -n \"$__hs_git\"");
                lines.push(indent + "    " + st + "echo -n '" + fishEsc(it.pre || " ") + "'$__hs_git'" + fishEsc(it.post || "") + "'");
                lines.push(indent + "end");
                break;
            case "if-git":
                lines.push(indent + "if test -n \"$__hs_git\"");
                emit(it.yes, indent + "    ", true);
                if (it.no.length > 0) { lines.push(indent + "else"); emit(it.no, indent + "    "); }
                lines.push(indent + "end");
                break;
            case "sym":
                if (it.err) {
                    lines.push(indent + "if test $__hs_status -eq 0");
                    lines.push(indent + "    " + st + "echo -n '" + fishEsc(it.s) + "'");
                    lines.push(indent + "else");
                    lines.push(indent + "    " + fishStyle(Object.assign({}, it, { fg: it.err })) + "echo -n '" + fishEsc(it.s) + "'");
                    lines.push(indent + "end");
                } else {
                    lines.push(indent + st + "echo -n '" + fishEsc(it.s) + "'");
                }
                break;
            }
        }
    };
    emit(items, "    ", false);
    return "function fish_prompt\n"
        + "    set -l __hs_status $status\n"
        + "    set -l __hs_git \"\"\n"
        + (o.git ? "    set __hs_git (command git symbolic-ref --short HEAD 2>/dev/null)\n" : "")
        + lines.join("\n") + "\n"
        + "    set_color normal\n"
        + "end\n";
}

// ── starship: format string with the same items (git_branch only renders inside a repo).
function starshipStyle(it) {
    const parts = [];
    if (it.bold) parts.push("bold");
    if (it.fg) parts.push("fg:" + norm(it.fg, "#ffffff"));
    if (it.bg) parts.push("bg:" + norm(it.bg, "#000000"));
    return parts.join(" ") || "none";
}
function tomlStr(s) { return "\"" + String(s).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\n/g, "\\n") + "\"" }
function starshipText(s) { return s.replace(/\\/g, "\\\\").replace(/([\[\]()$])/g, "\\$1") }

function starshipToml(items, opts, name) {
    const o = promptOptions(opts);
    let fmt = "";
    const mods = {};
    let sym = null;
    const styled = it => "[" + starshipText(it.s) + "](" + starshipStyle(it) + ")";
    const emit = list => {
        for (const it of list) {
            switch (it.t) {
            case "text": fmt += styled(it); break;
            case "user": fmt += "$username"; mods.username = it; break;
            case "host": fmt += "$hostname"; mods.hostname = it; break;
            case "path": fmt += "$directory"; mods.directory = it; break;
            case "time": fmt += "$time"; mods.time = it; break;
            case "nl": fmt += "$line_break"; break;
            case "git":
                fmt += "$git_branch";
                mods.gitFormat = "[" + starshipText(it.pre || " ") + "$branch" + starshipText(it.post || "") + "](" + starshipStyle(it) + ")";
                break;
            case "if-git":
                // Starship has no "else": the git module renders the "yes" variant (with its
                // separators) inside repositories; outside them the segment is just left out.
                fmt += "$git_branch";
                mods.gitFormat = it.yes.map(y => y.t === "git"
                    ? "[" + starshipText(y.pre || " ") + "$branch" + starshipText(y.post || "") + "](" + starshipStyle(y) + ")"
                    : styled(y)).join("");
                break;
            case "sym": fmt += "$character"; sym = it; break;
            }
        }
    };
    emit(items);
    let s = headerLines(name || "hyprshell", "#", "Used through STARSHIP_CONFIG by the generated prompt snippet; your own starship.toml is not touched.");
    s += "add_newline = false\nformat = " + tomlStr(fmt) + "\n";
    if (mods.username) s += "\n[username]\nshow_always = true\nformat = " + tomlStr("[$user](" + starshipStyle(mods.username) + ")") + "\n";
    if (mods.hostname) s += "\n[hostname]\nssh_only = false\nformat = " + tomlStr("[$hostname](" + starshipStyle(mods.hostname) + ")") + "\n";
    if (mods.directory) {
        s += "\n[directory]\ntruncation_length = " + (o.path === "last" ? 1 : o.path === "full" ? 100 : 3) + "\n"
           + "truncate_to_repo = false\ntruncation_symbol = \"\"\n"
           + "format = " + tomlStr("[$path](" + starshipStyle(mods.directory) + ")") + "\n";
    }
    if (mods.gitFormat) s += "\n[git_branch]\nformat = " + tomlStr(mods.gitFormat) + "\n";
    if (mods.time) s += "\n[time]\ndisabled = false\ntime_format = \"%H:%M\"\nformat = " + tomlStr("[$time](" + starshipStyle(mods.time) + ")") + "\n";
    s += "\n[character]\n";
    if (sym) {
        s += "success_symbol = " + tomlStr(styled(sym)) + "\n"
           + "error_symbol = " + tomlStr(styled(Object.assign({}, sym, { fg: sym.err || sym.fg }))) + "\n";
    } else {
        s += "disabled = true\n";
    }
    return s;
}

// Snippet sourced from the rc file. engine "starship" → starship init with our config.
//   shell: "bash" | "zsh" | "fish"
function promptSnippet(shell, engine, body, starshipPath, name) {
    const c = "#";
    let s = headerLines(name || "hyprshell", c, "Sourced from your shell's rc file; „Przywróć” in the panel removes that line.");
    if (engine === "starship") {
        if (shell === "fish") {
            return s + "if command -q starship\n    set -gx STARSHIP_CONFIG '" + fishEsc(starshipPath) + "'\n"
                     + "    starship init fish | source\nend\n";
        }
        return s + "if command -v starship >/dev/null 2>&1; then\n"
                 + "    export STARSHIP_CONFIG='" + starshipPath.replace(/'/g, "'\\''") + "'\n"
                 + "    eval \"$(starship init " + shell + ")\"\nfi\n";
    }
    if (shell !== "fish") s += "# Interactive shells only.\ncase $- in *i*) ;; *) return ;; esac\n";
    return s + body;
}

// Line block appended to ~/.bashrc / ~/.zshrc (fish uses a conf.d file instead).
function rcBlock(name, shell, snippetPath) {
    const m = markers(name);
    const q = snippetPath.replace(/'/g, "'\\''");
    return m.begin + " (prompt, settings panel → Terminal)\n"
        + "[ -f '" + q + "' ] && . '" + q + "'\n"
        + m.end + "\n";
}

// ── preview: lines of { text, fg, bg, bold } with sample values (settings panel).
const SAMPLE = { user: "jan", host: "arch", full: "/home/jan/projekty/dotfiles", short: "~/projekty/dotfiles",
                 last: "dotfiles", git: "main", time: "12:45" };

function promptPreview(items, opts, failed, inRepo) {
    const o = promptOptions(opts);
    const lines = [[]];
    const push = (text, it) => lines[lines.length - 1].push({ text: text, fg: it.fg || null, bg: it.bg || null, bold: !!it.bold });
    const repo = inRepo !== false;
    const emit = list => {
        for (const it of list) {
            switch (it.t) {
            case "text": push(it.s, it); break;
            case "user": push(SAMPLE.user, it); break;
            case "host": push(SAMPLE.host, it); break;
            case "path": push(SAMPLE[o.path], it); break;
            case "time": push(SAMPLE.time, it); break;
            case "nl": lines.push([]); break;
            case "git": if (repo) push((it.pre || " ") + SAMPLE.git + (it.post || ""), it); break;
            case "if-git": emit(repo ? it.yes : it.no); break;
            case "sym": push(it.s, failed && it.err ? Object.assign({}, it, { fg: it.err }) : it); break;
            }
        }
    };
    emit(items);
    return lines;
}

// Same preview as rich text (one <br> per line) for a QML Text.
function previewHtml(lines, defaultFg) {
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/ /g, "&nbsp;");
    return lines.map(l => l.map(sp => {
        let style = "color:" + (sp.fg || defaultFg || "#ffffff") + ";";
        if (sp.bg) style += "background-color:" + sp.bg + ";";
        if (sp.bold) style += "font-weight:bold;";
        return "<span style=\"" + style + "\">" + esc(sp.text) + "</span>";
    }).join("")).join("<br>");
}

// Monospace-looking font families first (Qt.fontFamilies() has no pitch information).
function monoFirst(families) {
    const re = /mono|code|courier|consol|term|fixed|hack|iosevka|cascadia|menlo|inconsolata|source code|fira|meslo|nerd/i;
    const list = Array.from(families || []);
    return list.filter(f => re.test(f)).concat(list.filter(f => !re.test(f)));
}

// Login shell from $SHELL ("/usr/bin/zsh" → "zsh"); unsupported → "bash".
function shellKind(shellPath) {
    const b = String(shellPath || "").split("/").pop();
    return b === "zsh" || b === "fish" ? b : "bash";
}
