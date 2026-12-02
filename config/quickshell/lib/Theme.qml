// Simterlinux — kleuren, afstanden en typografie.
//
// Alle widgets halen hun kleuren hier vandaan. Zolang er geen bruikbaar
// palette.json is, geldt het statische donkere palet uit docs/architecture.md.
// Zodra Palette.qml (stap 7) een palet schrijft, herleest deze singleton het
// bestand en kleuren alle widgets automatisch mee.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string palettePath: {
        const base = Quickshell.env("XDG_CONFIG_HOME")
            || (Quickshell.env("HOME") + "/.config");
        return base + "/simterlinux/palette.json";
    }

    property var palette: ({})
    readonly property bool hasPalette: palette !== null
        && typeof palette === "object"
        && Object.keys(palette).length > 0

    FileView {
        id: paletteFile
        path: root.palettePath
        watchChanges: true
        printErrors: false
        blockLoading: true
        onLoaded: root.reload()
        onFileChanged: root.reload()
    }

    Component.onCompleted: root.reload()

    function reload() {
        try {
            const parsed = JSON.parse(paletteFile.text());
            root.applyPalette(parsed);
        } catch (e) {
            root.palette = ({});
        }
    }

    // Palette.qml schrijft palette.json en geeft het resultaat meteen door.
    // Zo hoeft de balk niet te wachten op een bestandswatcher (die na een
    // atomische vervanging soms niet afgaat).
    function applyPalette(value) {
        root.palette = (value !== null && typeof value === "object") ? value : ({});
    }

    function pick(key, fallback) {
        if (root.palette === null || typeof root.palette !== "object")
            return fallback;
        const value = root.palette[key];
        return (typeof value === "string" && value.length > 0) ? value : fallback;
    }

    // ------------------------------------------------------------- kleurrollen

    readonly property color background: pick("background", "#08141a")
    readonly property color surface: pick("surface", "#0e1d26")
    readonly property color surfaceAlt: pick("surfaceAlt", "#142833")
    readonly property color overlay: alpha(background, 0.92)
    readonly property color border: pick("border", "#1e3440")
    readonly property color text: pick("text", "#e6eef2")
    readonly property color textMuted: pick("textMuted", "#8fa3ad")
    readonly property color accent: pick("accent", "#3c8ce6")
    readonly property color accentMuted: pick("accentMuted", "#2b6db3")
    readonly property color onAccent: pick("onAccent", "#ffffff")
    readonly property color danger: pick("danger", "#e05a5a")
    readonly property color warning: pick("warning", "#e0a83c")
    readonly property color success: pick("success", "#4caf7d")
    readonly property color shadow: alpha("#000000", 0.35)

    // -------------------------------------------------------------- afmetingen

    readonly property int barHeight: 34
    readonly property int barMargin: 8
    readonly property int radius: 8
    readonly property int spacing: 8
    readonly property int spacingSmall: 4
    readonly property int iconSize: 18
    readonly property int fontSize: 12
    readonly property int fontSizeSmall: 10

    // ------------------------------------------------------------------ helpers

    function alpha(color, factor) {
        const a = Math.max(0, Math.min(1, factor));
        return Qt.rgba(color.r, color.g, color.b, a);
    }

    function darken(color, factor) {
        return Qt.darker(color, 1 + Math.max(0, factor));
    }

    function lighten(color, factor) {
        return Qt.lighter(color, 1 + Math.max(0, factor));
    }
}
