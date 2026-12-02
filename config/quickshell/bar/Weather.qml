// Weer voor Eindhoven via Open-Meteo.
//
// Compact in de balk (icoon + temperatuur) met een popup voor de details.
// De API wordt elke Config.weather.refreshMinutes (standaard 15) ververst.
// De laatste goede respons wordt gecachet in
// ~/.cache/simterlinux/weather.json. Lukt een verversing niet, dan blijven
// de gecachete waarden staan met de melding "Offline"; zonder cache toont de
// widget "--°" en een nette melding. Er is dus nooit een crash of leeg scherm
// nodig bij een ontbrekende netwerkverbinding.
//
// Voor tests kan SIMTER_WEATHER_URL naar een andere URL wijzen (bijvoorbeeld
// een onbereikbaar adres om de offline-fallback te controleren).

import QtQuick
import Quickshell
import Quickshell.Io
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null

    // Laatst opgehaalde Open-Meteo-respons (het "data"-deel uit de cache).
    property var report: null
    property bool stale: false
    property bool loading: false
    property string error: ""
    property var lastUpdated: null

    property string pendingCache: ""

    readonly property var current: report && report.current ? report.current : null
    readonly property var daily: report && report.daily ? report.daily : null
    readonly property bool hasData: current !== null

    readonly property string cacheDir: {
        const base = Quickshell.env("XDG_CACHE_HOME")
            || (Quickshell.env("HOME") + "/.cache");
        return base + "/simterlinux";
    }
    readonly property string cachePath: cacheDir + "/weather.json"

    readonly property string apiUrl: {
        const override = String(Quickshell.env("SIMTER_WEATHER_URL") || "");
        if (override.length > 0)
            return override;
        const c = Lib.Config.weather;
        const params = [
            "latitude=" + encodeURIComponent(c.latitude),
            "longitude=" + encodeURIComponent(c.longitude),
            "current=temperature_2m,relative_humidity_2m,apparent_temperature,is_day,precipitation,weather_code,wind_speed_10m",
            "daily=temperature_2m_max,temperature_2m_min",
            "timezone=" + encodeURIComponent(c.timezone),
            "forecast_days=1"
        ];
        return "https://api.open-meteo.com/v1/forecast?" + params.join("&");
    }

    readonly property int refreshMinutes: Math.max(1, Number(Lib.Config.weather.refreshMinutes) || 15)

    readonly property int temperature: current ? Math.round(Number(current.temperature_2m) || 0) : 0
    readonly property int feelsLike: current ? Math.round(Number(current.apparent_temperature) || 0) : 0
    readonly property int weatherCode: current ? Number(current.weather_code) : -1
    readonly property int humidity: current ? Math.round(Number(current.relative_humidity_2m) || 0) : 0
    readonly property int wind: current ? Math.round(Number(current.wind_speed_10m) || 0) : 0
    readonly property var precipitation: current ? Number(current.precipitation) || 0 : 0
    readonly property bool isDay: current ? Number(current.is_day) !== 0 : true
    readonly property int minimum: daily && daily.temperature_2m_min
        && daily.temperature_2m_min.length > 0
        ? Math.round(Number(daily.temperature_2m_min[0])) : 0
    readonly property int maximum: daily && daily.temperature_2m_max
        && daily.temperature_2m_max.length > 0
        ? Math.round(Number(daily.temperature_2m_max[0])) : 0

    readonly property string condition: root.conditionText(root.weatherCode)
    readonly property string weatherIcon: root.iconFor(root.weatherCode, root.isDay)
    readonly property string barText: root.hasData
        ? root.temperature + "°"
        : (root.loading ? "…" : "--°")

    readonly property string statusText: {
        if (root.hasData && root.stale) {
            const when = root.lastUpdated
                ? Qt.formatDateTime(root.lastUpdated, "HH:mm") : "?";
            return "Offline · cache van " + when;
        }
        if (root.hasData) {
            const when = root.lastUpdated
                ? Qt.formatDateTime(root.lastUpdated, "HH:mm") : "?";
            return root.error.length > 0
                ? "Vernieuwen mislukt · " + when
                : "Bijgewerkt " + when + " · Open-Meteo";
        }
        if (root.loading)
            return "Weer ophalen…";
        return root.error.length > 0 ? root.error : "Geen weergegevens";
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onVisibleChanged: {
        if (!visible)
            popup.close();
    }

    function conditionText(code) {
        switch (code) {
        case 0: return "Onbewolkt";
        case 1: return "Overwegend helder";
        case 2: return "Half bewolkt";
        case 3: return "Bewolkt";
        case 45:
        case 48: return "Mist";
        case 51:
        case 53:
        case 55: return "Motregen";
        case 56:
        case 57: return "Bevriezende motregen";
        case 61:
        case 63:
        case 65: return "Regen";
        case 66:
        case 67: return "Bevriezende regen";
        case 71:
        case 73:
        case 75:
        case 77: return "Sneeuw";
        case 80:
        case 81:
        case 82: return "Regenbuien";
        case 85:
        case 86: return "Sneeuwbuien";
        case 95: return "Onweer";
        case 96:
        case 99: return "Onweer met hagel";
        default: return "Onbekend";
        }
    }

    function iconFor(code, day) {
        if (code === 0)
            return day ? "weather-clear" : "weather-clear-night";
        if (code === 1)
            return day ? "weather-few-clouds" : "weather-few-clouds-night";
        if (code === 2)
            return day ? "weather-clouds" : "weather-clouds-night";
        if (code === 3)
            return "weather-overcast";
        if (code === 45 || code === 48)
            return "weather-fog";
        if (code >= 51 && code <= 57)
            return "weather-freezing-rain";
        if (code >= 61 && code <= 67)
            return "weather-showers";
        if (code >= 71 && code <= 77)
            return "weather-snow";
        if (code >= 80 && code <= 82)
            return day ? "weather-showers-day" : "weather-showers-night";
        if (code >= 85 && code <= 86)
            return "weather-snow-scattered";
        if (code >= 95)
            return "weather-storm";
        return "weather-none-available";
    }

    function refresh() {
        if (fetchProc.running)
            return;
        root.loading = true;
        fetchProc.running = true;
    }

    function handlePayload(text) {
        root.loading = false;

        let parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (e) {
            parsed = null;
        }

        if (parsed && parsed.current
                && parsed.current.temperature_2m !== undefined
                && parsed.current.temperature_2m !== null) {
            root.report = parsed;
            root.stale = false;
            root.error = "";
            root.lastUpdated = new Date();
            root.saveCache(parsed);
            console.info("Simterlinux weer: " + root.temperature + "°, "
                + root.condition);
            return;
        }

        root.error = "Geen weerdata ontvangen";
        root.applyFallback();
    }

    function applyFallback() {
        // Houd bestaande (al gecachete) waarden; lees de cache als die er nog
        // niet was. Zonder cache blijft report null en toont de balk "--°".
        if (root.report === null)
            root.readCache();
        if (root.report !== null)
            root.stale = true;
        root.loading = false;
        console.warn("Simterlinux weer: offline"
            + (root.report !== null ? ", cache gebruikt" : ", geen cache"));
    }

    function readCache() {
        if (root.report !== null)
            return;
        try {
            const wrapper = JSON.parse(cacheFile.text());
            const data = wrapper && wrapper.data ? wrapper.data : wrapper;
            if (!data || !data.current)
                return;
            root.report = data;
            root.lastUpdated = wrapper && wrapper.fetchedAt
                ? new Date(Number(wrapper.fetchedAt))
                : new Date();
            root.stale = true;
        } catch (e) {
            // Geen of ongeldige cache: niets doen.
        }
    }

    function saveCache(payload) {
        root.pendingCache = JSON.stringify({
            fetchedAt: Date.now(),
            data: payload
        });
        if (cacheDirProc.running)
            return;
        cacheDirProc.running = true;
    }

    function togglePopup() {
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    // ------------------------------------------------------------------ data

    Process {
        id: fetchProc
        command: ["curl", "-fsS", "--max-time", "20", root.apiUrl]
        running: false

        stdout: StdioCollector {
            id: fetchOut
            waitForEnd: true
            onStreamFinished: root.handlePayload(fetchOut.text)
        }
    }

    Process {
        id: cacheDirProc
        command: ["mkdir", "-p", root.cacheDir]
        onExited: {
            if (root.pendingCache.length > 0) {
                cacheFile.setText(root.pendingCache);
                root.pendingCache = "";
            }
        }
    }

    FileView {
        id: cacheFile
        path: root.cachePath
        watchChanges: false
        blockLoading: true
        printErrors: false
        atomicWrites: true
        onLoaded: root.readCache()
    }

    Timer {
        interval: root.refreshMinutes * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: cacheDirProc.running = true

    // ---------------------------------------------------------------- balkknop

    Module {
        id: button
        anchors.fill: parent
        padding: Lib.Theme.spacingSmall
        onClicked: root.togglePopup()

        Row {
            spacing: Lib.Theme.spacingSmall

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: Lib.Theme.iconSize
                height: Lib.Theme.iconSize
                sourceSize: Qt.size(Lib.Theme.iconSize, Lib.Theme.iconSize)
                fillMode: Image.PreserveAspectFit
                source: Quickshell.iconPath(root.weatherIcon, "weather-none-available")
                opacity: root.hasData ? 1 : 0.55
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.barText
                color: root.stale ? Lib.Theme.textMuted : Lib.Theme.text
                font.pixelSize: Lib.Theme.fontSize
                font.bold: true
            }
        }
    }

    // ------------------------------------------------------------------ popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 336
        implicitHeight: 324
        padding: 0

        Item {
            anchors.fill: parent

            // ---- kop

            Rectangle {
                id: header
                width: parent.width
                height: 56
                color: "transparent"

                Rectangle {
                    id: headerIcon
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 9
                    color: Lib.Theme.surfaceAlt

                    Image {
                        anchors.centerIn: parent
                        width: 22
                        height: 22
                        fillMode: Image.PreserveAspectFit
                        source: Quickshell.iconPath(root.weatherIcon, "weather-none-available")
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    text: "Eindhoven"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 30
                    text: "Open-Meteo · Europa/Amsterdam"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 10
                }

                Rectangle {
                    id: closeBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 6
                    color: closeArea.containsMouse
                        ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Lib.Theme.textMuted
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.close()
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Lib.Theme.border
                }
            }

            // ---- huidige temperatuur

            Item {
                id: currentBlock
                y: header.height
                width: parent.width
                height: 116

                Text {
                    x: 16
                    y: 12
                    text: root.hasData ? root.temperature + "°" : "--°"
                    color: Lib.Theme.text
                    font.pixelSize: 40
                    font.bold: true
                }

                Text {
                    x: 18
                    y: 65
                    width: parent.width - 140
                    elide: Text.ElideRight
                    text: root.hasData ? root.condition : "Geen gegevens"
                    color: Lib.Theme.text
                    font.pixelSize: 13
                    font.bold: true
                }

                Text {
                    x: 18
                    y: 86
                    width: parent.width - 140
                    elide: Text.ElideRight
                    text: root.hasData
                        ? "Gevoel " + root.feelsLike + "° · " + root.humidity + "% vochtig"
                        : root.statusText
                    color: Lib.Theme.textMuted
                    font.pixelSize: 10
                }

                Image {
                    anchors.right: parent.right
                    anchors.rightMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    width: 72
                    height: 72
                    sourceSize: Qt.size(72, 72)
                    fillMode: Image.PreserveAspectFit
                    visible: root.hasData
                    source: Quickshell.iconPath(root.weatherIcon, "weather-none-available")
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Lib.Theme.border
                }
            }

            // ---- statistieken

            Item {
                id: statsBlock
                y: currentBlock.y + currentBlock.height
                width: parent.width
                height: 96

                Text {
                    x: 18
                    y: 12
                    text: "MIN / MAX"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 9
                    font.letterSpacing: 1.0
                }
                Text {
                    x: 18
                    y: 28
                    text: root.hasData
                        ? root.minimum + "° / " + root.maximum + "°" : "—"
                    color: Lib.Theme.text
                    font.pixelSize: 14
                }

                Text {
                    x: parent.width / 2
                    y: 12
                    text: "WIND"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 9
                    font.letterSpacing: 1.0
                }
                Text {
                    x: parent.width / 2
                    y: 28
                    text: root.hasData ? root.wind + " km/h" : "—"
                    color: Lib.Theme.text
                    font.pixelSize: 14
                }

                Text {
                    x: 18
                    y: 58
                    text: "NEERSLAG"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 9
                    font.letterSpacing: 1.0
                }
                Text {
                    x: 18
                    y: 74
                    text: root.hasData
                        ? (Number(root.precipitation).toFixed(1) + " mm") : "—"
                    color: Lib.Theme.text
                    font.pixelSize: 14
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Lib.Theme.border
                }
            }

            // ---- voettekst

            Rectangle {
                id: footer
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 55
                color: "transparent"

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: refreshBtn.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: root.statusText
                    color: root.stale || root.error.length > 0
                        ? Lib.Theme.warning
                        : Lib.Theme.textMuted
                    font.pixelSize: 9
                }

                Rectangle {
                    id: refreshBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 88
                    height: 28
                    radius: 6
                    opacity: root.loading ? 0.55 : 1
                    color: refreshArea.containsMouse
                        ? Lib.Theme.alpha(Lib.Theme.accent, 0.32)
                        : Lib.Theme.alpha(Lib.Theme.accent, 0.20)
                    border.width: 1
                    border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.6)

                    Text {
                        anchors.centerIn: parent
                        text: root.loading ? "Bezig…" : "Vernieuwen"
                        color: Lib.Theme.lighten(Lib.Theme.accent, 0.35)
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: refreshArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refresh()
                    }
                }
            }
        }
    }
}
