.pragma library

// Window decoration / opacity settings → Hyprland config text (services/HyprSettings.qml).
// Pure functions, so they can be tested outside Qt: node --test tests/windows.test.mjs
//
// The shell writes one generated include per config flavour:
//   hyprlang: ~/.config/hypr/<name>-settings.conf  (sourced at the end of hypr/<name>.conf)
//   Lua:      ~/.config/hypr/<name>-settings.lua   (dofile()d at the end of hypr/<name>.lua)
// Window rule syntax differs between Hyprland versions:
//   0.53+ (rules "v3"):  windowrule = match:class ^(kitty)$, opacity 0.95 override 0.85 override
//   ≤ 0.52:              windowrulev2 = opacity 0.95 override 0.85 override, class:^(kitty)$
//   0.55+ Lua:           hl.window_rule({ name = "…", match = { class = "^(kitty)$" }, opacity = "0.95 override 0.85 override" })
// `override` makes the value absolute instead of multiplying it with decoration:*_opacity.

function clamp(v, lo, hi, dflt) {
    const n = Number(v);
    return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : dflt;
}

// 0.9 → "0.9", 1 → "1", 0.333333 → "0.33"
function num(v) {
    return String(Math.round(Number(v) * 100) / 100);
}

// Hyprland version tag ("v0.53.2", "0.52.1-12-gabc") → true when it uses the 0.53+ rule
// syntax. Unknown / unparsable → true (current releases).
function newRuleSyntax(tag) {
    const m = /(\d+)\.(\d+)/.exec(String(tag || ""));
    if (!m) return true;
    const major = Number(m[1]), minor = Number(m[2]);
    return major > 0 || minor >= 53;
}

// Hyprland version tag at least major.minor? Unknown / unparsable → true (current releases).
function versionAtLeast(tag, major, minor) {
    const m = /(\d+)\.(\d+)/.exec(String(tag || ""));
    if (!m) return true;
    const a = Number(m[1]), b = Number(m[2]);
    return a > major || (a === major && b >= minor);
}

// Low performance mode with "Oszczędzaj efekty Hyprlanda" (Settings.hyprEcoManaged):
// one blur pass and no window shadows. Keys are relative to `decoration:`.
// Shadows moved to decoration:shadow:enabled in Hyprland 0.45 (before: drop_shadow).
function ecoEntries(versionTag) {
    return [["blur:passes", "1"],
            versionAtLeast(versionTag, 0, 45) ? ["shadow:enabled", "false"] : ["drop_shadow", "false"]];
}

// An app class usable in a rule: no characters that would break the config line.
function validClass(c) {
    const s = String(c ?? "").trim();
    return s !== "" && s.length <= 200 && !/[,#\n\r\t"'`\\{}]/.test(s);
}

// Anchored regex matching exactly this class (Hyprland matches classes as regexes).
function classRegex(c) {
    return "^(" + String(c).trim().replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")$";
}

// Clean list of per-app rules: [{ class, active, inactive, opaqueFullscreen }],
// invalid entries dropped, duplicates (case-insensitive) merged – the last one wins.
function normalizeRules(list) {
    const out = [];
    const seen = {};
    for (const r of Array.isArray(list) ? list : []) {
        if (!r || !validClass(r.class)) continue;
        const rule = {
            class: String(r.class).trim(),
            active: clamp(r.active, 0.1, 1, 1),
            inactive: clamp(r.inactive, 0.1, 1, clamp(r.active, 0.1, 1, 1)),
            opaqueFullscreen: r.opaqueFullscreen !== false
        };
        const k = rule.class.toLowerCase();
        if (k in seen) out[seen[k]] = rule;
        else { seen[k] = out.length; out.push(rule); }
    }
    return out;
}

// Add or replace one rule (by class, case-insensitive); returns a new list.
function setRule(list, rule) {
    const rules = normalizeRules(list);
    if (!rule || !validClass(rule.class)) return rules;
    const k = String(rule.class).trim().toLowerCase();
    const i = rules.findIndex(r => r.class.toLowerCase() === k);
    const merged = normalizeRules([Object.assign({}, i >= 0 ? rules[i] : {}, rule)])[0];
    if (i >= 0) rules[i] = merged;
    else rules.push(merged);
    return rules;
}

function removeRule(list, cls) {
    const k = String(cls ?? "").trim().toLowerCase();
    return normalizeRules(list).filter(r => r.class.toLowerCase() !== k);
}

// "a override i override [f override]" – the opacity rule's value.
function opacityValue(r) {
    let v = num(r.active) + " override " + num(r.inactive) + " override";
    if (r.opaqueFullscreen) v += " 1 override";
    return v;
}

// Generated include content.
//   s = { name, rounding: int|null, opacity: { active, inactive, fullscreen }|null,
//         dim: { enabled, strength }|null, rules: [...], newSyntax: bool,
//         eco: { versionTag }|null  (low performance mode effects, see ecoEntries) }
// null = not managed by the shell (the user's own config value stays).
function decorationEntries(s) {
    const e = [];
    if (s.rounding !== null && s.rounding !== undefined)
        e.push(["rounding", String(Math.round(clamp(s.rounding, 0, 30, 10)))]);
    if (s.opacity) {
        e.push(["active_opacity", num(clamp(s.opacity.active, 0.1, 1, 1))]);
        e.push(["inactive_opacity", num(clamp(s.opacity.inactive, 0.1, 1, 1))]);
        e.push(["fullscreen_opacity", num(clamp(s.opacity.fullscreen, 0.1, 1, 1))]);
    }
    if (s.dim) {
        e.push(["dim_inactive", s.dim.enabled ? "true" : "false"]);
        e.push(["dim_strength", num(clamp(s.dim.strength, 0, 1, 0.5))]);
    }
    return e;
}

function header(name, comment, file) {
    const c = comment;
    return c + " Generated by " + name + " (settings panel, SUPER + , → Okna) – do not edit, it is overwritten.\n"
         + c + " Loaded at the end of ~/.config/hypr/" + name + "." + file + ". Delete this file (or press\n"
         + c + " „Z konfiguracji” in the panel) to manage these options in your own config again.\n";
}

function confFile(s) {
    const name = s.name || "hyprshell";
    let out = header(name, "#", "conf");
    const e = decorationEntries(s);
    if (e.length > 0) {
        out += "\ndecoration {\n";
        for (const [k, v] of e) out += "    " + k + " = " + v + "\n";
        out += "}\n";
    }
    if (s.eco) {
        out += "\n# Low performance mode (" + name + " → Pulpit → Wydajność)\n";
        for (const [k, v] of ecoEntries(s.eco.versionTag)) out += "decoration:" + k + " = " + v + "\n";
    }
    const rules = normalizeRules(s.rules);
    if (rules.length > 0) {
        out += "\n# Per-app opacity\n";
        for (const r of rules) {
            out += s.newSyntax === false
                ? "windowrulev2 = opacity " + opacityValue(r) + ", class:" + classRegex(r.class) + "\n"
                : "windowrule = match:class " + classRegex(r.class) + ", opacity " + opacityValue(r) + "\n";
        }
    }
    return out;
}

// Lua string literal.
function luaStr(v) {
    return "\"" + String(v).replace(/\\/g, "\\\\").replace(/"/g, "\\\"").replace(/\n/g, "\\n") + "\"";
}

function luaFile(s) {
    const name = s.name || "hyprshell";
    let out = header(name, "--", "lua");
    const e = decorationEntries(s);
    if (e.length > 0) {
        out += "\nhl.config({ decoration = { "
             + e.map(([k, v]) => k + " = " + v).join(", ") + " } })\n";
    }
    if (s.eco) {
        // { "blur:passes": 1 } → blur = { passes = 1 }
        const groups = {}, flat = [];
        for (const [k, v] of ecoEntries(s.eco.versionTag)) {
            const i = k.indexOf(":");
            if (i < 0) { flat.push(k + " = " + v); continue; }
            const g = k.slice(0, i);
            (groups[g] = groups[g] || []).push(k.slice(i + 1) + " = " + v);
        }
        const parts = flat.concat(Object.keys(groups).map(g => g + " = { " + groups[g].join(", ") + " }"));
        out += "\n-- Low performance mode (" + name + " → Pulpit → Wydajność)\n"
             + "hl.config({ decoration = { " + parts.join(", ") + " } })\n";
    }
    const rules = normalizeRules(s.rules);
    if (rules.length > 0) {
        out += "\n-- Per-app opacity\n";
        rules.forEach((r, i) => {
            out += "hl.window_rule({ name = " + luaStr(name + "-opacity-" + (i + 1))
                 + ", match = { class = " + luaStr(classRegex(r.class)) + " }"
                 + ", opacity = " + luaStr(opacityValue(r)) + " })\n";
        });
    }
    return out;
}

// hyprctl --batch commands for a live preview of a per-app value on its open windows.
// Property names changed over time (≤ 0.52: alpha / alphainactive / alphaoverride,
// 0.53+: snake_case alpha_inactive / alpha_override), so both spellings are sent; the
// ones the running Hyprland does not know just fail. Best effort – the generated rule
// file (applied with `hyprctl reload` on release) is what counts.
function setpropBatch(addresses, active, inactive) {
    const a = num(clamp(active, 0.1, 1, 1)), i = num(clamp(inactive, 0.1, 1, 1));
    const cmds = [];
    for (const raw of addresses || []) {
        const addr = String(raw).replace(/^0x/, "");
        if (!/^[0-9a-f]+$/i.test(addr)) continue;
        const w = "dispatch setprop address:0x" + addr + " ";
        cmds.push(w + "alpha " + a, w + "alpha_override 1", w + "alphaoverride 1",
                  w + "alpha_inactive " + i, w + "alphainactive " + i,
                  w + "alpha_inactive_override 1", w + "alphainactiveoverride 1");
    }
    return cmds.join(" ; ");
}
