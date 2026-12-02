// Volume voor de balk.
//
// Primair via Quickshell.Services.Pipewire: de standaardaudiosink levert
// volume en mute-status rechtstreeks uit PipeWire. Als die module niet
// beschikbaar of niet klaar is, valt de widget terug op `wpctl` (WirePlumber):
// elke 2 seconden `wpctl get-volume`, en wijzigingen via `wpctl set-volume` /
// `wpctl set-mute`. Zo werkt de widget ook als de Quickshell-binding met
// PipeWire (nog) geen nodes ziet.
//
// Klik op het icoon opent de popup met een schuifregelaar en een mute-knop;
// scrollen op het balkicoon past het volume met 5% aan.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null

    // PipeWire rechtstreeks. Op sommige routes (bijvoorbeeld bluetooth) levert
    // de node geen eigen volume en meldt Quickshell 0 terwijl WirePlumber via
    // de route wel een volume kent. In dat geval is wpctl de bron.
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool usingPipewire: Pipewire.ready
        && root.sink !== null && root.sink !== undefined
        && root.sink.audio !== null && root.sink.audio !== undefined
    readonly property bool pipewireUsable: root.usingPipewire
        && (root.sink.audio.muted || Number(root.sink.audio.volume) > 0.001)

    // Terugval via wpctl.
    property bool fallbackSeen: false
    property real fallbackVolume: 0.5
    property bool fallbackMuted: false
    property string fallbackError: ""
    property string lastLogged: ""
    property var wpctlQueue: []
    property real pollStartedAt: 0
    property real lastSetAt: 0

    readonly property real volume: root.pipewireUsable
        ? root.clamp(root.sink.audio.volume)
        : root.clamp(root.fallbackVolume)
    readonly property bool muted: root.pipewireUsable
        ? root.sink.audio.muted
        : (root.fallbackSeen && root.fallbackMuted)
    readonly property int percent: Math.round(root.volume * 100)

    readonly property string deviceName: root.usingPipewire
        ? (root.sink.description || root.sink.nickname || root.sink.name
            || "Standaarduitvoer")
        : "Standaarduitvoer"

    readonly property string iconName: {
        if (root.muted || root.percent === 0)
            return "audio-volume-muted";
        if (root.percent < 34)
            return "audio-volume-low";
        if (root.percent < 67)
            return "audio-volume-medium";
        return "audio-volume-high";
    }

    readonly property string statusText: {
        if (root.muted)
            return "Gedempt · " + root.deviceName;
        return root.percent + "% · " + root.deviceName;
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onVisibleChanged: {
        if (!visible)
            popup.close();
    }

    function clamp(value) {
        const number = Number(value);
        if (!isFinite(number))
            return 0;
        return Math.max(0, Math.min(1, number));
    }

    function setVolume(value) {
        const target = root.clamp(value);

        if (root.pipewireUsable) {
            root.sink.audio.volume = target;
            if (root.sink.audio.muted)
                root.sink.audio.muted = false;
            return;
        }

        root.fallbackVolume = target;
        root.fallbackMuted = false;
        root.fallbackSeen = true;
        root.lastSetAt = Date.now();
        root.runWpctl(["set-volume", "@DEFAULT_AUDIO_SINK@", target.toFixed(2)]);
        root.runWpctl(["set-mute", "@DEFAULT_AUDIO_SINK@", "0"]);
    }

    function nudge(delta) {
        root.setVolume(root.volume + delta);
    }

    function toggleMute() {
        if (root.pipewireUsable) {
            root.sink.audio.muted = !root.sink.audio.muted;
            return;
        }

        const nextMuted = !(root.fallbackSeen && root.fallbackMuted);
        root.fallbackMuted = nextMuted;
        root.fallbackSeen = true;
        root.lastSetAt = Date.now();
        root.runWpctl(["set-mute", "@DEFAULT_AUDIO_SINK@", nextMuted ? "1" : "0"]);
    }

    function refreshFallback() {
        if (root.pipewireUsable || volumeProc.running
                || actionProc.running || root.wpctlQueue.length > 0)
            return;
        root.pollStartedAt = Date.now();
        volumeProc.running = true;
    }

    function runWpctl(args) {
        root.wpctlQueue = root.wpctlQueue.concat([args]);
        root.pumpWpctl();
    }

    function pumpWpctl() {
        if (actionProc.running || root.wpctlQueue.length === 0)
            return;
        const next = root.wpctlQueue[0];
        root.wpctlQueue = root.wpctlQueue.slice(1);
        actionProc.command = ["wpctl"].concat(next);
        actionProc.running = true;
    }

    function togglePopup() {
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    // ---------------------------------------------------------------- wpctl

    Process {
        id: volumeProc
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

        stdout: StdioCollector {
            id: volumeOut
            waitForEnd: true
            onStreamFinished: {
                const text = volumeOut.text.trim();
                const match = text.match(/^Volume:\s*([0-9]*\.?[0-9]+)(\s*\[MUTED\])?/);
                if (!match) {
                    root.fallbackError = text.length > 0
                        ? "Onbekende wpctl-uitvoer" : "Geen standaarduitvoer";
                    return;
                }

                // Een uitlezing die vóór een volume-/mute-wijziging begon mag
                // die wijziging niet overschrijven.
                if (root.pollStartedAt < root.lastSetAt)
                    return;

                root.fallbackError = "";
                root.fallbackSeen = true;
                root.fallbackVolume = root.clamp(Number(match[1]));
                root.fallbackMuted = Boolean(match[2]);

                const summary = (root.fallbackMuted ? "gedempt" : root.percent + "%");
                if (summary !== root.lastLogged) {
                    root.lastLogged = summary;
                    console.info("Simterlinux volume: " + summary + " · wpctl");
                }
            }
        }

        onExited: function(code) {
            if (code !== 0)
                root.fallbackError = "wpctl is niet beschikbaar";
        }
    }

    Process {
        id: actionProc
        onExited: pumpTimer.start()
    }

    Timer {
        id: pumpTimer
        interval: 0
        onTriggered: {
            root.pumpWpctl();
            refreshSoon.restart();
        }
    }

    Timer {
        id: refreshSoon
        interval: 180
        onTriggered: root.refreshFallback()
    }

    Timer {
        interval: 2000
        repeat: true
        running: !root.pipewireUsable
        triggeredOnStart: true
        onTriggered: root.refreshFallback()
    }

    // -------------------------------------------------------------- balkknop

    Module {
        id: button
        anchors.fill: parent
        padding: Lib.Theme.spacingSmall
        active: popup.visible
        onClicked: root.togglePopup()

        Row {
            spacing: 3

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: Lib.Theme.iconSize
                height: Lib.Theme.iconSize
                sourceSize: Qt.size(Lib.Theme.iconSize, Lib.Theme.iconSize)
                fillMode: Image.PreserveAspectFit
                source: Quickshell.iconPath(root.iconName, root.iconName)
                opacity: root.muted ? 0.6 : 1
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.percent + "%"
                color: root.muted ? Lib.Theme.textMuted : Lib.Theme.text
                font.pixelSize: Lib.Theme.fontSizeSmall
            }
        }

        WheelHandler {
            onWheel: function(wheel) {
                const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                root.nudge(delta);
            }
        }
    }

    // ------------------------------------------------------------------ popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 340
        implicitHeight: 224
        padding: 0

        Item {
            anchors.fill: parent

            Rectangle {
                id: header
                width: parent.width
                height: 54
                color: "transparent"

                Rectangle {
                    id: headerIcon
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 8
                    color: Lib.Theme.surfaceAlt

                    Image {
                        anchors.centerIn: parent
                        width: 19
                        height: 19
                        fillMode: Image.PreserveAspectFit
                        source: Quickshell.iconPath(root.iconName, root.iconName)
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 9
                    text: "Volume"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 29
                    width: parent.width - headerIcon.width - 80
                    elide: Text.ElideRight
                    text: root.deviceName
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

            Text {
                id: percentText
                x: 18
                y: 68
                text: root.muted ? "Gedempt" : root.percent + "%"
                color: root.muted ? Lib.Theme.textMuted : Lib.Theme.text
                font.pixelSize: 32
                font.bold: true
            }

            Rectangle {
                id: muteBtn
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.top: parent.top
                anchors.topMargin: 70
                width: 92
                height: 32
                radius: 7
                color: muteArea.containsMouse
                    ? Lib.Theme.alpha(Lib.Theme.text, 0.10)
                    : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85)
                border.width: 1
                border.color: root.muted
                    ? Lib.Theme.alpha(Lib.Theme.warning, 0.65)
                    : Lib.Theme.border

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 15
                        height: 15
                        fillMode: Image.PreserveAspectFit
                        source: Quickshell.iconPath(
                            root.muted ? "audio-volume-muted" : "audio-volume-high",
                            root.muted ? "audio-volume-muted" : "audio-volume-high")
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.muted ? "Aan" : "Dempen"
                        color: root.muted ? Lib.Theme.warning : Lib.Theme.text
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    id: muteArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggleMute()
                }
            }

            Item {
                id: slider
                x: 18
                y: 122
                width: parent.width - 36
                height: 28

                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Lib.Theme.surfaceAlt
                }

                Rectangle {
                    anchors.left: track.left
                    anchors.verticalCenter: track.verticalCenter
                    width: track.width * root.volume
                    height: track.height
                    radius: track.radius
                    color: root.muted
                        ? Lib.Theme.textMuted
                        : Lib.Theme.accent
                }

                Rectangle {
                    id: knob
                    x: Math.max(0, Math.min(track.width - width,
                        track.width * root.volume - width / 2))
                    anchors.verticalCenter: track.verticalCenter
                    width: 14
                    height: 14
                    radius: 7
                    color: root.muted ? Lib.Theme.textMuted : Lib.Theme.lighten(Lib.Theme.accent, 0.3)
                    border.width: 2
                    border.color: Lib.Theme.background
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: function(mouse) {
                        root.setVolume(mouse.x / width);
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed)
                            root.setVolume(mouse.x / width);
                    }
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.top: slider.bottom
                anchors.topMargin: 2
                elide: Text.ElideRight
                text: root.pipewireUsable
                    ? root.statusText
                    : (root.fallbackError.length > 0
                        ? root.fallbackError + " · wpctl"
                        : root.statusText + " · wpctl")
                color: root.fallbackError.length > 0
                    ? Lib.Theme.warning : Lib.Theme.textMuted
                font.pixelSize: 9
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                text: "Scrollen op het icoon past het volume aan"
                color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.75)
                font.pixelSize: 9
            }
        }
    }
}
