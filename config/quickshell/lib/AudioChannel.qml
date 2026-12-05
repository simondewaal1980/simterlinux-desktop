// Volume- en mutestatus voor één audiorichting (afspelen of opnemen).
//
// Volume.qml geeft de standaard-sink of -source mee. Quickshell 0.3.2 meldt op
// deze machine voor alle PipeWire-nodes volume 0 (de nodes zijn "unbound"), dus
// in de praktijk leest en schrijft deze component via wpctl. Als een node wél
// een bruikbaar volume meldt, gaat de voorkeur naar de directe PipeWire-route.
//
// De wpctl-opdrachten lopen via een wachtrij, zodat een snelle sleepbeweging
// niet door elkaar heen loopt. Een uitlezing die vóór een wijziging begon mag
// die wijziging niet overschrijven.

import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    // De node die Volume.qml koppelt aan de actieve standaard-sink/source.
    property var node: null

    // Opnemen gebruikt @DEFAULT_AUDIO_SOURCE@; afspelen de sink.
    property bool isSource: false

    // Een verborgen widget hoeft niet te pollen; Volume.qml koppelt dit aan
    // de zichtbaarheid van de widget. Beide richtingen blijven bijgewerkt
    // zolang de widget zichtbaar is, zodat de popup direct goede waarden toont.
    property bool active: true

    readonly property string target: root.isSource
        ? "@DEFAULT_AUDIO_SOURCE@" : "@DEFAULT_AUDIO_SINK@"
    readonly property string description: root.isSource ? "opnemen" : "afspelen"

    readonly property bool pipewireUsable: root.node !== null
        && root.node !== undefined
        && root.node.audio !== null && root.node.audio !== undefined
        && (root.node.audio.muted || Number(root.node.audio.volume) > 0.001)

    property bool fallbackSeen: false
    property real fallbackVolume: 0.5
    property bool fallbackMuted: false
    property string fallbackError: ""
    property string lastLogged: ""
    property var wpctlQueue: []
    property real pollStartedAt: 0
    property real lastSetAt: 0

    readonly property real volume: root.pipewireUsable
        ? root.clamp(root.node.audio.volume)
        : root.clamp(root.fallbackVolume)
    readonly property bool muted: root.pipewireUsable
        ? root.node.audio.muted
        : (root.fallbackSeen && root.fallbackMuted)
    readonly property int percent: Math.round(root.volume * 100)
    readonly property string error: root.fallbackError

    visible: false
    implicitWidth: 0
    implicitHeight: 0

    onNodeChanged: root.refreshSoon(0)
    onActiveChanged: {
        if (root.active)
            root.refreshSoon(0);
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
            root.node.audio.volume = target;
            if (root.node.audio.muted)
                root.node.audio.muted = false;
            return;
        }

        root.fallbackVolume = target;
        root.fallbackMuted = false;
        root.fallbackSeen = true;
        root.lastSetAt = Date.now();
        root.runWpctl(["set-volume", root.target, target.toFixed(2)]);
        root.runWpctl(["set-mute", root.target, "0"]);
    }

    function toggleMute() {
        if (root.pipewireUsable) {
            root.node.audio.muted = !root.node.audio.muted;
            return;
        }

        const nextMuted = !(root.fallbackSeen && root.fallbackMuted);
        root.fallbackMuted = nextMuted;
        root.fallbackSeen = true;
        root.lastSetAt = Date.now();
        root.runWpctl(["set-mute", root.target, nextMuted ? "1" : "0"]);
    }

    function refresh() {
        if (!root.active || root.pipewireUsable || volumeProc.running
                || actionProc.running || root.wpctlQueue.length > 0)
            return;
        root.pollStartedAt = Date.now();
        volumeProc.running = true;
    }

    function refreshSoon(delay) {
        refreshTimer.interval = (delay === undefined) ? 180 : delay;
        refreshTimer.restart();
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

    function handleVolume(text) {
        const match = String(text).trim().match(/^Volume:\s*([0-9]*\.?[0-9]+)(\s*\[MUTED\])?/);
        if (!match) {
            root.fallbackError = text.trim().length > 0
                ? "Onbekende wpctl-uitvoer" : "Geen standaardapparaat";
            return;
        }

        // Een uitlezing die vóór een volume-/mute-wijziging begon mag die
        // wijziging niet overschrijven.
        if (root.pollStartedAt < root.lastSetAt)
            return;

        root.fallbackError = "";
        root.fallbackSeen = true;
        root.fallbackVolume = root.clamp(Number(match[1]));
        root.fallbackMuted = Boolean(match[2]);

        const summary = root.fallbackMuted ? "gedempt" : root.percent + "%";
        if (summary !== root.lastLogged) {
            root.lastLogged = summary;
            console.info("Simterlinux volume: " + summary + " · wpctl ("
                + root.description + ")");
        }
    }

    // ---------------------------------------------------------------- wpctl

    Process {
        id: volumeProc
        command: ["wpctl", "get-volume", root.target]

        stdout: StdioCollector {
            id: volumeOut
            waitForEnd: true
            onStreamFinished: root.handleVolume(volumeOut.text)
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
            root.refreshSoon();
        }
    }

    Timer {
        id: refreshTimer
        interval: 180
        onTriggered: root.refresh()
    }

    Timer {
        interval: 2000
        repeat: true
        running: root.active && !root.pipewireUsable
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
