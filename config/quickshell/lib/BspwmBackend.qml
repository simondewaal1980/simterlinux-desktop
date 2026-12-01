// BSPWM-werkbladen via bspc (stap 3).
//
// Wordt alleen geladen als shell.qml de sessie als BSPWM herkent. Alle
// queries zijn losse Process-objecten; de abonnementsregel
// `bspc subscribe report` levert alleen het signaal om opnieuw te lezen.
// Zo hoeft de report-syntax niet geparsed te worden en blijft dit bestand
// ook buiten BSPWM onschadelijk (het degradeert naar tien lege werkbladen).

import QtQuick
import Quickshell.Io

WorkspaceBackend {
    id: root

    name: "bspwm"
    count: 10

    property var names: root.defaultNames()
    property string focusedName: ""
    property var occupiedNames: []
    property var nameBuffer: []

    function defaultNames() {
        const out = [];
        for (let i = 0; i < root.count; ++i)
            out.push(String(i + 1));
        return out;
    }

    function update() {
        const next = [];
        for (let i = 0; i < root.count; ++i) {
            const desktopName = root.names[i] || String(i + 1);
            next.push({
                occupied: root.occupiedNames.indexOf(desktopName) !== -1,
                urgent: false
            });
        }

        const index = root.names.indexOf(root.focusedName);
        root.states = next;
        root.active = index >= 0 ? index : 0;
        root.changed();
    }

    function refresh() {
        if (!namesProc.running) {
            root.nameBuffer = [];
            namesProc.running = true;
        }
        if (!focusProc.running)
            focusProc.running = true;
        if (!occupiedProc.running)
            occupiedProc.running = true;
    }

    function activate(index) {
        const desktopName = root.names[index] || String(index + 1);
        root.active = index;
        focusCommand.command = ["bspc", "desktop", "-f", desktopName];
        focusCommand.running = true;
    }

    Process {
        id: namesProc
        command: ["bspc", "query", "-D", "--names"]

        stdout: SplitParser {
            onRead: line => {
                const trimmed = line.trim();
                if (trimmed.length > 0)
                    root.nameBuffer.push(trimmed);
            }
        }

        onExited: exitCode => {
            if (exitCode === 0 && root.nameBuffer.length > 0) {
                const next = root.nameBuffer.slice(0, root.count);
                while (next.length < root.count)
                    next.push(String(next.length + 1));
                root.names = next;
            }
            root.update();
        }
    }

    Process {
        id: focusProc
        command: ["bspc", "query", "-D", "-d", ".focused", "--names"]

        stdout: StdioCollector {
            id: focusOutput
            waitForEnd: true
        }

        onExited: exitCode => {
            if (exitCode === 0)
                root.focusedName = focusOutput.text.trim();
            root.update();
        }
    }

    Process {
        id: occupiedProc
        command: ["bspc", "query", "-D", "-d", ".occupied", "--names"]

        property var collected: []

        stdout: SplitParser {
            onRead: line => {
                const trimmed = line.trim();
                if (trimmed.length > 0)
                    occupiedProc.collected.push(trimmed);
            }
        }

        onStarted: collected = []

        onExited: exitCode => {
            if (exitCode === 0)
                root.occupiedNames = occupiedProc.collected.slice();
            root.update();
        }
    }

    Process {
        id: focusCommand
        command: ["bspc", "desktop", "-f", "1"]
    }

    Process {
        id: subscribeProc
        command: ["bspc", "subscribe", "report"]
        running: true

        stdout: SplitParser {
            onRead: line => root.refresh()
        }

        onExited: exitCode => {
            if (exitCode !== 0)
                retryTimer.running = true;
        }
    }

    Timer {
        id: retryTimer
        interval: 5000
        onTriggered: {
            if (!subscribeProc.running)
                subscribeProc.running = true;
        }
    }

    Component.onCompleted: root.refresh()
}
