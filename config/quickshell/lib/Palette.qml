// Simterlinux — palet uit de wallpaper.
//
// Palette leest de gekozen wallpaper (Config.wallpaper), laat ColorQuantizer
// de dominante kleuren bepalen en schrijft ~/.config/simterlinux/palette.json.
// Theme.qml leest dat bestand en kleurt daarmee de balk en alle popups.
//
// Zonder wallpaper gebruikt Palette de standaard Debian-wallpaper. Als het
// inlezen mislukt, blijft er een donker palet met het ingestelde fallbackaccent
// over; de balk blijft dus altijd leesbaar.

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configuredWallpaper: {
        const value = Config.wallpaper;
        return typeof value === "string" ? value : "";
    }

    // Wordt één keer via find bepaald; ColorQuantizer kan geen "bestaat niet"
    // melden, dus zo weten we zeker dat het standaardpad echt bestaat.
    property string defaultWallpaper: ""
    readonly property string effectiveWallpaper: root.configuredWallpaper.length > 0
        ? root.configuredWallpaper
        : root.defaultWallpaper

    readonly property string palettePath: Config.configDir + "/palette.json"

    property bool busy: false
    property string error: ""
    property string lastSource: ""
    property bool lastAccentFromWallpaper: true
    property string lastFallbackAccent: "#3c8ce6"

    property string pendingText: ""
    property bool pendingWrite: false
    property bool themePending: false

    // ------------------------------------------------------------ standaard

    Process {
        id: defaultProc
        command: [
            "sh", "-c",
            "p=$(find -L /usr/share/wallpapers/ceratopsian /usr/share/wallpapers/ceratopsian_wallpaper "
            + "-maxdepth 5 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' "
            + "-o -iname '*.webp' -o -iname '*.svg' \\) -printf '%s %p\\n' 2>/dev/null "
            + "| sort -rn | head -n 1 | cut -d' ' -f2-); "
            + "[ -n \"$p\" ] && realpath -e -- \"$p\""
        ]

        stdout: StdioCollector {
            id: defaultOut
            waitForEnd: true
            onStreamFinished: {
                const path = defaultOut.text.trim();
                if (path.length > 0 && path !== root.defaultWallpaper) {
                    root.defaultWallpaper = path;
                    root.schedule(40);
                }
            }
        }
    }

    // -------------------------------------------------------------- quantizer

    ColorQuantizer {
        id: quantizer
        depth: 4
        rescaleSize: 96

        onColorsChanged: {
            if (!root.busy || colors.length === 0)
                return;
            root.finish(colors);
        }
    }

    // --------------------------------------------------------------- bestand

    FileView {
        id: paletteFile
        path: root.palettePath
        atomicWrites: true
        blockLoading: true
        printErrors: false

        onSaved: {
            console.info("Simterlinux palette: geschreven naar " + root.palettePath);
            root.updateSystemTheme();
        }
        onSaveFailed: {
            root.error = "Kon palette.json niet schrijven";
            root.busy = false;
        }
    }

    // GTK3/GTK4 en via de GTK3-platformthema-brug ook Qt gebruiken hetzelfde
    // palette.json. Het script staat naast de andere simter-scripts; tijdens
    // de ontwikkeling valt het terug op de repo.
    Process {
        id: themeProc
        command: [
            "sh", "-c",
            'for p in "${SIMTER_THEME_SCRIPT:-}" "$HOME/.local/bin/simter-theme" '
            + '"$HOME/projecten/Simterlinux/scripts/simter-theme" '
            + '"$HOME/.config/simterlinux/scripts/simter-theme"; do '
            + 'if [ -n "$p" ] && [ -x "$p" ]; then exec "$p" --quiet; fi; done; exit 0'
        ]

        onExited: {
            if (root.themePending) {
                root.themePending = false;
                root.updateSystemTheme();
            }
            if (exitCode !== 0)
                console.warn("Simterlinux thema: simter-theme stopte met code " + exitCode);
        }
    }

    Process {
        id: ensureDir
        command: ["mkdir", "-p", Config.configDir]

        onExited: {
            if (!root.pendingWrite)
                return;
            root.pendingWrite = false;
            paletteFile.setText(root.pendingText);
        }
    }

    // --------------------------------------------------------------- timers

    Timer {
        id: scheduleTimer
        interval: 180
        onTriggered: root.regenerate()
    }

    Timer {
        id: timeoutTimer
        interval: 5000
        onTriggered: {
            if (!root.busy)
                return;
            root.error = "Wallpaper kon niet worden gelezen";
            root.writeFallback();
        }
    }

    Connections {
        target: Config
        function onChanged() {
            root.schedule();
        }
    }

    Component.onCompleted: {
        // De default-wallpaper ontdekken en meteen een eerste palet maken.
        defaultProc.running = true;
        root.schedule(40);
    }

    // --------------------------------------------------------------- functies

    function schedule(delay) {
        scheduleTimer.interval = (delay === undefined) ? 180 : delay;
        scheduleTimer.restart();
    }

    // Wallpaper kiezen: Config schrijft settings.json, daarna volgt het palet.
    function applyWallpaper(path) {
        const clean = String(path || "").trim();
        if (clean.length === 0)
            return;
        Config.set("wallpaper", clean);
        root.schedule(0);
    }

    function regenerate() {
        const path = root.effectiveWallpaper;
        const accentFromWallpaper = Config.appearance.accentFromWallpaper !== false;
        const fallbackAccent = String(Config.appearance.fallbackAccent || "#3c8ce6");

        root.lastSource = path;
        root.lastAccentFromWallpaper = accentFromWallpaper;
        root.lastFallbackAccent = fallbackAccent;

        if (path.length === 0) {
            root.error = "Geen wallpaper gevonden";
            root.writeFallback();
            return;
        }

        root.busy = true;
        root.error = "";
        timeoutTimer.restart();

        // Eerst leegmaken: ColorQuantizer pakt een nieuwe bron alleen op als de
        // waarde echt verandert. callLater voorkomt dat beide wijzigingen in
        // dezelfde bindingsronde verdwijnen.
        quantizer.source = "";
        Qt.callLater(function() {
            quantizer.source = root.toUrl(path);
        });
    }

    function toUrl(path) {
        return "file://" + encodeURI(String(path))
            .replace(/#/g, "%23")
            .replace(/\?/g, "%3F");
    }

    function finish(colors) {
        if (!root.busy)
            return;

        root.busy = false;
        timeoutTimer.stop();

        const palette = root.buildPalette(colors);
        root.writePalette(palette);
        console.info("Simterlinux palette: bron=" + palette.source
            + " accent=" + palette.accent
            + " kleuren=" + colors.length);
    }

    function writeFallback() {
        root.busy = false;
        timeoutTimer.stop();
        const palette = root.buildPalette([]);
        root.writePalette(palette);
        console.warn("Simterlinux palette: fallback gebruikt · " + root.error);
    }

    function writePalette(palette) {
        // De balk meteen bijwerken; het bestand is voor persistentie en voor
        // een volgende start.
        Theme.applyPalette(palette);

        root.pendingText = JSON.stringify(palette, null, 2) + "\n";
        root.pendingWrite = true;
        if (ensureDir.running)
            return;
        ensureDir.running = true;
    }

    // Wordt pas gestart nadat palette.json echt is geschreven. Tijdens een
    // lopende run wordt één vervolgronde onthouden, zodat een snelle
    // wallpaperwissel niet met een oud palet blijft staan.
    function updateSystemTheme() {
        if (themeProc.running) {
            root.themePending = true;
            return;
        }
        themeProc.running = true;
    }

    // --------------------------------------------------------------- kleuren

    function clamp(value, minimum, maximum) {
        const number = Number(value);
        if (!isFinite(number))
            return minimum;
        return Math.max(minimum, Math.min(maximum, number));
    }

    function hsl(hue, saturation, lightness) {
        return Qt.hsla(
            root.clamp(hue, 0, 1),
            root.clamp(saturation, 0, 1),
            root.clamp(lightness, 0, 1),
            1).toString();
    }

    function chooseAccent(colors) {
        let best = null;
        let bestScore = 0;

        for (let i = 0; i < colors.length; ++i) {
            const color = colors[i];
            if (!color || color.hslSaturation === undefined)
                continue;

            const saturation = Number(color.hslSaturation);
            const lightness = Number(color.hslLightness);
            if (!isFinite(saturation) || !isFinite(lightness))
                continue;

            let score = saturation * (1 - Math.abs(lightness - 0.5));
            // Bijna zwarte vlakken zijn meestal achtergrond, geen accent.
            if (lightness < 0.10)
                score *= 0.35;

            if (score > bestScore) {
                bestScore = score;
                best = color;
            }
        }

        return bestScore > 0.04 ? best : null;
    }

    function contrastOn(color) {
        const value = 0.299 * Number(color.r)
            + 0.587 * Number(color.g)
            + 0.114 * Number(color.b);
        return value > 0.60 ? "#08141a" : "#ffffff";
    }

    function buildPalette(colors) {
        const tint = root.chooseAccent(colors);
        const fallback = Qt.color(root.lastFallbackAccent);

        let accent;
        if (root.lastAccentFromWallpaper && tint !== null) {
            // Normaliseer tot een leesbaar accent op een donkere achtergrond.
            accent = Qt.hsla(
                root.clamp(Number(tint.hslHue), 0, 1),
                root.clamp(Number(tint.hslSaturation), 0.45, 0.90),
                0.56,
                1);
        } else {
            accent = fallback;
        }

        const hue = tint !== null
            ? Number(tint.hslHue)
            : Number(accent.hslHue);
        const tintSaturation = tint !== null
            ? Number(tint.hslSaturation)
            : Number(accent.hslSaturation);
        const baseSaturation = root.clamp(tintSaturation * 0.38, 0.12, 0.42);

        return {
            source: root.lastSource,
            background: root.hsl(hue, baseSaturation * 0.75, 0.075),
            surface: root.hsl(hue, baseSaturation * 0.90, 0.115),
            surfaceAlt: root.hsl(hue, baseSaturation, 0.165),
            border: root.hsl(hue, baseSaturation * 0.65, 0.235),
            text: root.hsl(hue, 0.08, 0.93),
            textMuted: root.hsl(hue, 0.10, 0.66),
            accent: accent.toString(),
            accentMuted: root.hsl(
                Number(accent.hslHue),
                root.clamp(Number(accent.hslSaturation) * 0.78, 0.30, 0.78),
                0.38),
            onAccent: root.contrastOn(accent),
            danger: "#e05a5a",
            warning: "#e0a83c",
            success: "#4caf7d"
        };
    }
}
