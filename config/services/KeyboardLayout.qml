pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

// Active keyboard layout of Hyprland's main keyboard.
// Initial state from `hyprctl devices -j` (keyboards[].main / active_keymap / layout),
// then kept up to date by Hyprland's `activelayout>>KEYBOARD,LAYOUT` event (Hyprland.rawEvent).
// `multiple` is false with a single layout – the bar hides the indicator then.
Singleton {
    id: root

    property string keyboard: ""          // main keyboard's device name
    property string keymap: ""            // e.g. "Polish", "English (US)"
    property var layouts: []              // xkb layout codes from the config, e.g. ["pl", "us"]
    readonly property bool multiple: root.layouts.length > 1
    readonly property string code: root.codeFor(root.keymap)

    // Next layout on every keyboard (keeps external keyboards in sync).
    function next(): void { switcher.running = true }
    function refresh(): void { devices.running = true }

    // xkb layout description → 2-letter code shown in the bar.
    readonly property var names: ({
        "english": "EN", "polish": "PL", "german": "DE", "french": "FR", "spanish": "ES",
        "italian": "IT", "portuguese": "PT", "dutch": "NL", "czech": "CZ", "slovak": "SK",
        "ukrainian": "UA", "russian": "RU", "belarusian": "BY", "lithuanian": "LT", "latvian": "LV",
        "estonian": "ET", "hungarian": "HU", "romanian": "RO", "bulgarian": "BG", "croatian": "HR",
        "serbian": "SR", "slovenian": "SL", "swedish": "SE", "norwegian": "NO", "danish": "DK",
        "finnish": "FI", "icelandic": "IS", "greek": "GR", "turkish": "TR", "japanese": "JA",
        "korean": "KO", "chinese": "ZH", "arabic": "AR", "hebrew": "HE", "georgian": "KA",
        "armenian": "HY", "kazakh": "KZ", "vietnamese": "VI", "thai": "TH", "hindi": "HI"
    })
    function codeFor(name: string): string {
        if (!name) return "";
        const base = name.split(" (")[0].trim().toLowerCase();
        if (root.names[base]) return root.names[base];
        const first = base.split(/\s+/)[0];
        if (root.names[first]) return root.names[first];
        return base.slice(0, 2).toUpperCase();
    }

    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector {
            id: out
            onStreamFinished: {
                let json;
                try { json = JSON.parse(out.text); } catch (e) { return; }
                const kbs = json?.keyboards ?? [];
                const kb = kbs.find(k => k.main) ?? kbs[0];
                if (!kb) return;
                root.keyboard = kb.name ?? "";
                root.keymap = kb.active_keymap ?? "";
                root.layouts = (kb.layout ?? "").split(",").map(s => s.trim()).filter(s => s !== "");
            }
        }
    }

    Process {
        id: switcher
        command: ["hyprctl", "switchxkblayout", "all", "next"]
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const args = event.parse(2);
                // Every keyboard reports its own change; follow the main one.
                if (root.keyboard === "" || args[0] === root.keyboard) root.keymap = args[1];
            } else if (event.name === "configreloaded") {
                root.refresh();
            }
        }
    }
}
