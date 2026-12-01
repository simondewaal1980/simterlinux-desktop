// Gedeelde Bluetooth-popup.
//
// Wordt op twee plekken gebruikt:
//   - in de Simterlinux-balk, geopend vanaf de Bluetooth-knop;
//   - in de losse LXQt-widget (~/.config/quickshell/bluetooth/shell.qml),
//     geopend met de bestaande paneelknop en IPC.
//
// De bediening (adapter aan/uit, zoeken, koppelen, verbinden, verbreken) is
// overgenomen uit de bestaande widget. Kleuren komen nu uit Theme.

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io

PopupBase {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var deviceList: buildDevices()

    // Status voor het balkicoon.
    readonly property bool adapterEnabled: root.adapter !== null
        && root.adapter !== undefined
        && root.adapter.enabled
    readonly property int connectedCount: {
        if (!root.adapter)
            return 0;
        const devices = root.adapter.devices.values;
        let count = 0;
        for (let i = 0; i < devices.length; ++i) {
            if (devices[i].connected)
                count += 1;
        }
        return count;
    }
    readonly property string barIcon: !root.adapterEnabled
        ? "bluetooth-disabled"
        : (root.connectedCount > 0 ? "bluetooth-paired" : "bluetooth-active")
    readonly property string barTooltip: !root.adapterEnabled
        ? "Bluetooth uit"
        : (root.connectedCount > 0
            ? "Bluetooth: " + root.connectedCount + " apparaat/apparaten verbonden"
            : "Bluetooth aan")

    property string pendingPair: ""
    property string reconnectMac: ""
    property int reconnectAttempts: 0

    implicitWidth: 360
    implicitHeight: Math.max(300, Math.min(470, 190 + (root.deviceList.length > 0
        ? root.deviceList.length * 64 - 6
        : 120)))
    padding: 0
    fallbackMarginBottom: 40

    // BlueZ staat standaard niet altijd op "bondable"; zonder dat wordt een
    // nieuwe koppeling na het verbinden weer weggegooid.
    Component.onCompleted: Quickshell.execDetached(["bluetoothctl", "pairable", "on"])

    // ---------------------------------------------------------------- acties

    function open(item) {
        if (item !== undefined && item !== null)
            root.anchorItem = item;
        Quickshell.execDetached(["bluetoothctl", "pairable", "on"]);
        root.visible = true;
    }

    function close() {
        root.stopScan();
        root.visible = false;
    }

    function stopScan() {
        if (root.adapter && root.adapter.discovering)
            root.adapter.discovering = false;
    }

    function toggleScan() {
        if (root.adapter && root.adapter.enabled)
            root.adapter.discovering = !root.adapter.discovering;
    }

    function setPowered(on) {
        if (!root.adapter)
            return;
        if (!on)
            root.stopScan();
        root.adapter.enabled = on;
    }

    function deviceAction(dev) {
        if (!dev)
            return;
        if (dev.pairing) {
            dev.cancelPair();
        } else if (dev.connected) {
            dev.disconnect();
        } else if (!dev.paired) {
            root.pairWithAgent(dev);
        } else {
            dev.connect();
        }
    }

    // Quickshell heeft zelf geen BlueZ-agent. Daarom koppelen we via
    // bluetoothctl, dat wel een agent heeft en Just Works automatisch afhandelt.
    function pairWithAgent(dev) {
        if (!dev || root.pendingPair.length > 0)
            return;
        root.pendingPair = dev.address;
        pairProc.command = ["bluetoothctl", "pair", dev.address];
        pairProc.running = true;
    }

    function pairDevice(address) {
        const a = root.adapter;
        if (!a)
            return;
        const devices = a.devices.values;
        for (let i = 0; i < devices.length; ++i) {
            if (devices[i].address === address) {
                root.pairWithAgent(devices[i]);
                return;
            }
        }
    }

    function deviceLabel(dev) {
        if (root.pendingPair === dev.address)
            return "Koppelen…";
        if (dev.pairing)
            return "Annuleren";
        if (dev.connected)
            return "Verbreken";
        if (dev.paired)
            return "Verbinden";
        return "Koppelen";
    }

    function deviceStatus(dev) {
        if (root.pendingPair === dev.address)
            return "Koppelen…";
        if (dev.pairing)
            return "Koppelen…";
        if (dev.connected) {
            if (dev.batteryAvailable)
                return "Verbonden · " + Math.round(dev.battery * 100) + "%";
            return "Verbonden";
        }
        if (dev.paired)
            return "Gekoppeld";
        return "Gevonden";
    }

    function deviceName(dev) {
        return dev.name && dev.name.length > 0 ? dev.name : dev.address;
    }

    function iconFor(dev) {
        const name = dev.icon && dev.icon.length > 0 ? dev.icon : "bluetooth";
        return Quickshell.iconPath(name, "bluetooth");
    }

    // Lijst met bekende/gekoppelde apparaten, en tijdens het zoeken ook
    // gevonden apparaten. Verbonden apparaten staan bovenaan.
    function buildDevices() {
        const a = root.adapter;
        if (!a)
            return [];

        const found = a.devices.values;
        const mac = /^([0-9A-F]{2}-){5}[0-9A-F]{2}$/i;
        const out = [];
        for (let i = 0; i < found.length; ++i) {
            const d = found[i];
            const name = d.name ? d.name : "";
            const anonymous = name.length === 0 || mac.test(name) || name === d.address;
            if (!d.paired && anonymous)
                continue;
            if (!a.discovering && !d.paired && !d.connected)
                continue;
            out.push(d);
        }

        out.sort(function(x, y) {
            if (x.connected !== y.connected)
                return x.connected ? -1 : 1;
            if (x.paired !== y.paired)
                return x.paired ? -1 : 1;
            return deviceName(x).localeCompare(deviceName(y));
        });
        return out;
    }

    // ---------------------------------------------------------------- inhoud

    Item {
        id: content
        anchors.fill: parent
        focus: true

        // ---- kop

        Rectangle {
            id: header
            width: parent.width
            height: 64
            color: "transparent"

            Rectangle {
                id: iconBox
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                radius: 9
                color: root.adapterEnabled
                    ? Theme.surfaceAlt
                    : Theme.background

                Image {
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    fillMode: Image.PreserveAspectFit
                    source: root.adapterEnabled
                        ? Quickshell.iconPath("bluetooth-active", "bluetooth")
                        : Quickshell.iconPath("bluetooth-disabled", "bluetooth")
                }
            }

            Text {
                anchors.left: iconBox.right
                anchors.leftMargin: 12
                anchors.top: parent.top
                anchors.topMargin: 13
                text: "Bluetooth"
                color: Theme.text
                font.family: "DejaVu Sans"
                font.pixelSize: 15
                font.bold: true
            }

            Text {
                anchors.left: iconBox.right
                anchors.leftMargin: 12
                anchors.top: parent.top
                anchors.topMargin: 34
                width: 170
                elide: Text.ElideRight
                text: root.adapter
                    ? (root.adapter.enabled ? root.adapter.name : "Uitgeschakeld")
                    : "Geen adapter"
                color: Theme.textMuted
                font.family: "DejaVu Sans"
                font.pixelSize: 11
            }

            // aan/uit-schakelaar

            Rectangle {
                id: powerSwitch
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 42
                height: 24
                radius: 12
                color: root.adapterEnabled ? Theme.accent : Theme.surfaceAlt

                Rectangle {
                    width: 18
                    height: 18
                    radius: 9
                    y: 3
                    x: root.adapterEnabled ? 21 : 3
                    color: Theme.onAccent

                    Behavior on x {
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: root.adapter !== null
                    onClicked: root.setPowered(!root.adapterEnabled)
                }
            }

            // sluiten

            Rectangle {
                id: closeBtn
                anchors.right: powerSwitch.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                radius: 6
                color: closeArea.containsMouse
                    ? Theme.alpha(Theme.text, 0.08)
                    : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    color: Theme.textMuted
                    font.pixelSize: 12
                }

                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.close()
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: Theme.border
            }
        }

        // ---- zoekknop

        Rectangle {
            id: scanBtn
            x: 16
            y: 76
            width: parent.width - 32
            height: 38
            radius: 8
            color: scanArea.containsMouse
                ? Theme.alpha(Theme.accent, 0.18)
                : Theme.surfaceAlt
            border.width: 1
            border.color: Theme.border
            opacity: root.adapterEnabled ? 1 : 0.45

            Image {
                id: scanIcon
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 15
                height: 15
                fillMode: Image.PreserveAspectFit
                source: Quickshell.iconPath("view-refresh", "view-refresh")

                RotationAnimator on rotation {
                    running: root.adapter ? root.adapter.discovering : false
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                }
            }

            Text {
                anchors.left: scanIcon.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: !root.adapter
                    ? "Geen adapter beschikbaar"
                    : (!root.adapter.enabled
                        ? "Zet Bluetooth eerst aan"
                        : (root.adapter.discovering ? "Zoeken stoppen" : "Apparaten zoeken"))
                color: Theme.text
                font.family: "DejaVu Sans"
                font.pixelSize: 12
            }

            MouseArea {
                id: scanArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: root.adapterEnabled
                onClicked: root.toggleScan()
            }
        }

        // ---- lijst

        Text {
            id: listTitle
            x: 16
            y: 128
            text: "APPARATEN"
            color: Theme.textMuted
            font.family: "DejaVu Sans"
            font.pixelSize: 10
            font.letterSpacing: 1.2
        }

        Text {
            anchors.right: parent.right
            anchors.rightMargin: 16
            y: 127
            text: root.adapter ? root.deviceList.length : 0
            color: Theme.textMuted
            font.family: "DejaVu Sans"
            font.pixelSize: 10
        }

        Item {
            id: listArea
            x: 16
            y: 148
            width: parent.width - 32
            height: parent.height - 148 - 42
            clip: true

            Flickable {
                anchors.fill: parent
                clip: true
                contentHeight: deviceColumn.height
                boundsBehavior: Flickable.StopAtBounds
                visible: root.adapterEnabled

                Column {
                    id: deviceColumn
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: root.deviceList

                        delegate: Rectangle {
                            property var dev: modelData

                            width: deviceColumn.width
                            height: 58
                            radius: 8
                            color: rowArea.containsMouse
                                ? Theme.surfaceAlt
                                : Theme.alpha(Theme.surfaceAlt, 0.55)

                            Image {
                                id: devIcon
                                x: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 26
                                height: 26
                                fillMode: Image.PreserveAspectFit
                                source: root.iconFor(dev)
                            }

                            Text {
                                id: devName
                                anchors.left: devIcon.right
                                anchors.leftMargin: 10
                                anchors.right: actionBtn.left
                                anchors.rightMargin: 10
                                anchors.top: parent.top
                                anchors.topMargin: 11
                                elide: Text.ElideRight
                                text: root.deviceName(dev)
                                color: Theme.text
                                font.family: "DejaVu Sans"
                                font.pixelSize: 12
                                font.bold: dev.connected
                            }

                            Text {
                                anchors.left: devName.left
                                anchors.right: devName.right
                                anchors.top: devName.bottom
                                anchors.topMargin: 3
                                elide: Text.ElideRight
                                text: root.deviceStatus(dev)
                                color: dev.connected
                                    ? Theme.success
                                    : (dev.pairing ? Theme.warning : Theme.textMuted)
                                font.family: "DejaVu Sans"
                                font.pixelSize: 10
                            }

                            Rectangle {
                                id: actionBtn
                                anchors.right: parent.right
                                anchors.rightMargin: 10
                                anchors.verticalCenter: parent.verticalCenter
                                width: 84
                                height: 28
                                radius: 6
                                color: dev.connected
                                    ? (actionArea.containsMouse
                                        ? Theme.alpha(Theme.danger, 0.30)
                                        : Theme.alpha(Theme.danger, 0.18))
                                    : (actionArea.containsMouse
                                        ? Theme.alpha(Theme.accent, 0.35)
                                        : Theme.alpha(Theme.accent, 0.22))
                                border.width: 1
                                border.color: dev.connected
                                    ? Theme.alpha(Theme.danger, 0.65)
                                    : Theme.alpha(Theme.accent, 0.65)

                                Text {
                                    anchors.centerIn: parent
                                    text: root.deviceLabel(dev)
                                    color: dev.connected
                                        ? Theme.lighten(Theme.danger, 0.25)
                                        : Theme.lighten(Theme.accent, 0.35)
                                    font.family: "DejaVu Sans"
                                    font.pixelSize: 10
                                }

                                MouseArea {
                                    id: actionArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (root.pendingPair.length === 0)
                                            root.deviceAction(dev);
                                    }
                                }
                            }

                            MouseArea {
                                id: rowArea
                                anchors.fill: parent
                                anchors.rightMargin: 96
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                onClicked: {
                                    if (root.pendingPair.length === 0)
                                        root.deviceAction(dev);
                                }
                            }
                        }
                    }
                }
            }

            // lege toestand / adapter uit

            Text {
                anchors.centerIn: parent
                width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                visible: !root.adapter || !root.adapter.enabled || root.deviceList.length === 0
                text: {
                    if (!root.adapter)
                        return "Geen Bluetooth-adapter gevonden.";
                    if (!root.adapter.enabled)
                        return "Bluetooth staat uit.\nZet de schakelaar rechtsboven aan.";
                    if (root.adapter.discovering)
                        return "Bezig met zoeken…\nZet je apparaat in koppelmodus.";
                    return "Nog geen apparaten.\nKlik op “Apparaten zoeken”.";
                }
                color: Theme.textMuted
                font.family: "DejaVu Sans"
                font.pixelSize: 11
                lineHeight: 1.3
            }
        }

        // ---- voettekst

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: footer.top
            height: 1
            color: Theme.border
        }

        Rectangle {
            id: footer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 40
            color: "transparent"

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: "Sluit met ✕, Escape of de balkknop"
                color: Theme.alpha(Theme.textMuted, 0.7)
                font.family: "DejaVu Sans"
                font.pixelSize: 9
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: root.adapter && root.adapter.adapterId ? root.adapter.adapterId : ""
                color: Theme.alpha(Theme.textMuted, 0.7)
                font.family: "DejaVu Sans"
                font.pixelSize: 9
            }
        }
    }

    // ---------------------------------------------------------------- processen

    Process {
        id: pairProc

        onExited: function(exitCode, exitStatus) {
            const mac = root.pendingPair;
            root.pendingPair = "";
            if (mac.length > 0) {
                Quickshell.execDetached(["bluetoothctl", "trust", mac]);
                // Veel speakers verbreken de link direct na het koppelen.
                // Daarom een paar keer opnieuw verbinden, gespreid in de tijd.
                root.reconnectMac = mac;
                root.reconnectAttempts = 0;
                reconnectTimer.restart();
            }
        }
    }

    Timer {
        id: reconnectTimer
        interval: 5000
        repeat: true

        onTriggered: {
            if (root.reconnectMac.length === 0) {
                stop();
                return;
            }
            Quickshell.execDetached(["bluetoothctl", "connect", root.reconnectMac]);
            root.reconnectAttempts += 1;
            if (root.reconnectAttempts >= 3) {
                root.reconnectMac = "";
                root.reconnectAttempts = 0;
                stop();
            }
        }
    }
}
