// Simterlinux — centrale instellingen (settings.json).
//
// Config is de enige schrijver van ~/.config/simterlinux/settings.json.
// Ontbrekende sleutels vallen terug op de defaults hieronder. De
// instellingenwidget (stap 7) gebruikt set()/save(); alle andere widgets
// lezen alleen de read-only groepen.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var defaults: ({
        version: 1,
        wallpaper: "",
        wallpaperRotation: {
            enabled: false,
            minutes: 30
        },
        appearance: {
            theme: "dark",
            accentFromWallpaper: true,
            fallbackAccent: "#3c8ce6",
            scaling: 1.5
        },
        bar: {
            position: "top",
            floating: true,
            height: 34,
            margin: 8,
            opacity: 0.92,
            widgets: {
                clock: true,
                workspaces: true,
                tray: true,
                bluetooth: true,
                weather: true,
                updates: true,
                volume: true,
                network: true,
                power: true,
                settings: true
            }
        },
        wm: {
            gapsIn: 5,
            gapsOut: 12,
            borderWidth: 2,
            rounding: 8,
            hyprland: {
                output: "",
                mode: "preferred",
                position: "auto",
                scale: 1.5
            }
        },
        weather: {
            latitude: 51.4416,
            longitude: 5.4697,
            timezone: "Europe/Amsterdam",
            refreshMinutes: 15
        },
        updates: {
            refreshMinutes: 30
        }
    })

    readonly property string configDir: {
        const base = Quickshell.env("XDG_CONFIG_HOME")
            || (Quickshell.env("HOME") + "/.config");
        return base + "/simterlinux";
    }

    readonly property string settingsPath: configDir + "/settings.json"

    property var data: defaults
    property bool loaded: false
    property bool pendingWrite: false

    signal changed()

    Component.onCompleted: root.reload()

    readonly property var wallpaper: data.wallpaper
    readonly property var wallpaperRotation: data.wallpaperRotation
    readonly property var appearance: data.appearance
    readonly property var bar: data.bar
    readonly property var wm: data.wm
    readonly property var weather: data.weather
    readonly property var updates: data.updates

    FileView {
        id: settingsFile
        path: root.settingsPath
        watchChanges: true
        atomicWrites: true
        printErrors: false
        blockLoading: true
        onLoaded: root.reload()
        onFileChanged: root.reload()
        onSaved: {
            root.loaded = true;
            root.reload();
            root.changed();
        }
        onSaveFailed: root.pendingWrite = false
    }

    Process {
        id: ensureDir
        command: ["mkdir", "-p", root.configDir]
        onExited: {
            if (root.pendingWrite) {
                root.pendingWrite = false;
                settingsFile.setText(JSON.stringify(root.data, null, 2) + "\n");
            }
        }
    }

    function clone(value) {
        return JSON.parse(JSON.stringify(value));
    }

    function merge(base, override) {
        if (base === null || typeof base !== "object")
            return override === undefined ? base : override;
        if (Array.isArray(base))
            return Array.isArray(override) ? override : base;

        const out = {};
        for (const key in base)
            out[key] = merge(base[key], override ? override[key] : undefined);

        if (override !== null && typeof override === "object") {
            for (const key in override) {
                if (!(key in out))
                    out[key] = override[key];
            }
        }
        return out;
    }

    function number(value, fallback, minimum, maximum) {
        const parsed = Number(value);
        if (!isFinite(parsed))
            return fallback;
        return Math.max(minimum, Math.min(maximum, parsed));
    }

    function sanitise(values) {
        const merged = merge(defaults, values);
        merged.version = 1;
        merged.wallpaper = typeof merged.wallpaper === "string" ? merged.wallpaper : "";
        merged.wallpaperRotation.enabled = merged.wallpaperRotation.enabled === true;
        merged.wallpaperRotation.minutes = Math.round(
            number(merged.wallpaperRotation.minutes, 30, 1, 1440));
        merged.appearance.scaling = number(merged.appearance.scaling, 1.5, 0.5, 3);
        merged.bar.height = Math.round(number(merged.bar.height, 34, 20, 80));
        merged.bar.margin = Math.round(number(merged.bar.margin, 8, 0, 40));
        merged.bar.opacity = number(merged.bar.opacity, 0.92, 0, 1);
        merged.wm.gapsIn = Math.round(number(merged.wm.gapsIn, 5, 0, 64));
        merged.wm.gapsOut = Math.round(number(merged.wm.gapsOut, 12, 0, 64));
        merged.wm.borderWidth = Math.round(number(merged.wm.borderWidth, 2, 0, 16));
        merged.wm.rounding = Math.round(number(merged.wm.rounding, 8, 0, 32));
        if (merged.wm.hyprland === null || typeof merged.wm.hyprland !== "object")
            merged.wm.hyprland = {};
        const output = typeof merged.wm.hyprland.output === "string"
            ? merged.wm.hyprland.output.trim()
            : "";
        merged.wm.hyprland.output = /^[A-Za-z0-9._-]*$/.test(output) ? output : "";
        merged.wm.hyprland.mode = typeof merged.wm.hyprland.mode === "string"
            && /^(preferred|highres|highrr|maxwidth|\d+x\d+(@[\d.]+)?)$/.test(
                merged.wm.hyprland.mode.trim())
            ? merged.wm.hyprland.mode.trim() : "preferred";
        merged.wm.hyprland.position = typeof merged.wm.hyprland.position === "string"
            && /^(auto|-?\d+x-?\d+)$/.test(merged.wm.hyprland.position.trim())
            ? merged.wm.hyprland.position.trim() : "auto";
        merged.wm.hyprland.scale = number(merged.wm.hyprland.scale, 1.5, 0.5, 3);
        merged.weather.refreshMinutes = Math.round(number(merged.weather.refreshMinutes, 15, 1, 1440));
        merged.updates.refreshMinutes = Math.round(number(merged.updates.refreshMinutes, 30, 1, 1440));
        return merged;
    }

    function reload() {
        try {
            const parsed = JSON.parse(settingsFile.text());
            root.data = sanitise(parsed);
            root.loaded = true;
            root.changed();
        } catch (e) {
            // Ontbrekend of ongeldig bestand: de defaults blijven gelden.
            root.data = clone(defaults);
            root.loaded = false;
        }
    }

    function save() {
        root.pendingWrite = true;
        if (ensureDir.running)
            return;
        ensureDir.running = true;
    }

    // set("bar.height", 40) past één geneste sleutel aan en schrijft het bestand.
    function set(path, value) {
        const parts = String(path).split(".");
        if (parts.length === 0 || parts[0].length === 0)
            return;

        const copy = clone(root.data);
        let node = copy;
        for (let i = 0; i < parts.length - 1; ++i) {
            const key = parts[i];
            if (node[key] === null || typeof node[key] !== "object")
                node[key] = {};
            node = node[key];
        }
        node[parts[parts.length - 1]] = value;

        root.data = sanitise(copy);
        root.save();
        root.changed();
    }
}
