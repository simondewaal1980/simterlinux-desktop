// Netwerkstatus voor de balk.
//
// Primair via Quickshell.Networking (NetworkManager): het eerste verbonden
// apparaat levert type, interfacenaam, adres en — bij wifi — de SSID van het
// verbonden netwerk. Als die module geen apparaten ziet, valt de widget terug
// op `nmcli` en `ip -brief addr`, elke 5 seconden. Dat laatste is belangrijk op
// deze machine: de bekabelde interface wordt door NetworkManager als
// "unmanaged" gezien terwijl er wel een DHCP-adres is.
//
// De balk toont alleen een icoon; klikken opent een popup met de details.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null

    property var fallback: ({
        connected: false,
        kind: "offline",
        label: "",
        iface: "",
        address: "",
        signal: 0
    })
    property bool polling: false
    property string pollError: ""

    // Quickshell.Networking: ObjectModel met .values.
    readonly property var devices: {
        const model = Networking.devices;
        return model && model.values ? model.values : [];
    }

    readonly property var activeDevice: {
        for (let i = 0; i < root.devices.length; ++i) {
            const device = root.devices[i];
            if (device && device.connected)
                return device;
        }
        return null;
    }

    readonly property var activeWifi: {
        const device = root.activeDevice;
        if (!device || device.type !== DeviceType.Wifi)
            return null;
        const networks = device.networks && device.networks.values
            ? device.networks.values : [];
        for (let i = 0; i < networks.length; ++i) {
            if (networks[i] && networks[i].connected)
                return networks[i];
        }
        return null;
    }

    readonly property bool usingQuickshell: root.activeDevice !== null

    readonly property bool connected: root.usingQuickshell
        ? true
        : Boolean(root.fallback.connected)
    readonly property string kind: root.usingQuickshell
        ? (root.activeDevice.type === DeviceType.Wifi ? "wifi" : "ethernet")
        : String(root.fallback.kind || "offline")
    readonly property string label: root.usingQuickshell
        ? (root.kind === "wifi"
            ? (root.activeWifi ? root.activeWifi.name : root.activeDevice.name)
            : root.activeDevice.name)
        : String(root.fallback.label || "")
    readonly property string interfaceName: root.usingQuickshell
        ? root.activeDevice.name
        : String(root.fallback.iface || "")
    readonly property string address: root.usingQuickshell
        ? String(root.activeDevice.address || "")
        : String(root.fallback.address || "")
    readonly property int signal: root.usingQuickshell
        ? 0
        : Number(root.fallback.signal || 0)

    readonly property string iconName: {
        if (!root.connected)
            return "network-disconnect";
        return root.kind === "wifi" ? "network-wireless" : "network-wired";
    }

    readonly property string statusText: {
        if (!root.connected)
            return "Niet verbonden";
        if (root.kind === "wifi")
            return "Wifi · " + (root.label.length > 0 ? root.label : "verbonden");
        return "Bekabeld · " + (root.label.length > 0 ? root.label : root.interfaceName);
    }

    readonly property string sourceText: root.usingQuickshell
        ? "NetworkManager · Quickshell"
        : "nmcli/ip · terugval"

    readonly property var details: {
        const typeText = !root.connected
            ? "geen"
            : (root.kind === "wifi" ? "wifi" : "ethernet");
        const rows = [
            { label: "Status", value: root.connected ? "verbonden" : "niet verbonden" },
            { label: "Type", value: typeText },
            { label: "Interface", value: root.interfaceName },
            { label: "Netwerk", value: root.label },
            { label: "IP-adres", value: root.address }
        ];
        if (root.kind === "wifi" && root.signal > 0)
            rows.push({ label: "Signaal", value: root.signal + "%" });
        return rows;
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onVisibleChanged: {
        if (!visible) {
            popup.close();
        } else if (!root.usingQuickshell) {
            root.refresh();
        }
    }

    function refresh() {
        if (root.usingQuickshell || pollProc.running)
            return;
        root.polling = true;
        pollProc.running = true;
    }

    function unescapeNm(value) {
        return String(value || "").replace(/\\:/g, ":").replace(/\\\\/g, "\\");
    }

    function parse(text) {
        const nm = [];
        const wifi = [];
        const ips = [];
        let section = "nm";

        const lines = String(text || "").split("\n");
        for (let i = 0; i < lines.length; ++i) {
            const line = lines[i].replace(/\r$/, "");
            if (line === "@WIFI") {
                section = "wifi";
                continue;
            }
            if (line === "@IP") {
                section = "ip";
                continue;
            }
            if (line.length === 0)
                continue;
            if (section === "nm")
                nm.push(line);
            else if (section === "wifi")
                wifi.push(line);
            else
                ips.push(line);
        }

        let result = {
            connected: false,
            kind: "offline",
            label: "",
            iface: "",
            address: "",
            signal: 0
        };

        // Eerst een door NetworkManager beheerde, verbonden verbinding.
        for (let i = 0; i < nm.length; ++i) {
            const match = nm[i].match(/^([^:]*):([^:]*):([^:]*):(.*)$/);
            if (!match)
                continue;
            const iface = match[1];
            const type = match[2];
            const state = match[3];
            const connection = root.unescapeNm(match[4]);
            if (state !== "connected" || (type !== "wifi" && type !== "ethernet"))
                continue;

            result.connected = true;
            result.kind = type === "wifi" ? "wifi" : "ethernet";
            result.iface = iface;
            result.label = connection.length > 0 ? connection : iface;
            break;
        }

        // Actieve wifi-AP voor SSID en signaalsterkte.
        for (let i = 0; i < wifi.length; ++i) {
            const match = wifi[i].match(/^\*:(.*):([0-9]+)$/);
            if (!match)
                continue;
            const ssid = root.unescapeNm(match[1]);
            if (result.kind === "wifi" && ssid.length > 0)
                result.label = ssid;
            result.signal = Number(match[2]) || 0;
            break;
        }

        // IP-adressen uit `ip -brief -4 addr`.
        const addresses = ({});
        for (let i = 0; i < ips.length; ++i) {
            const parts = ips[i].trim().split(/\s+/);
            if (parts.length < 3 || parts[0] === "lo")
                continue;
            const iface = parts[0];
            const state = parts[1];
            const address = parts[2].split("/")[0];
            if (state === "DOWN" || address.length === 0)
                continue;
            addresses[iface] = address;

            if (!result.connected) {
                result.connected = true;
                result.kind = iface.indexOf("wl") === 0 ? "wifi" : "ethernet";
                result.iface = iface;
                result.label = result.kind === "wifi" ? "Wifi" : "Bekabeld";
            }
        }

        if (result.iface.length === 0) {
            for (const iface in addresses) {
                result.iface = iface;
                break;
            }
        }
        if (result.iface.length > 0 && addresses[result.iface])
            result.address = addresses[result.iface];

        return result;
    }

    function handleOutput(text) {
        root.polling = false;
        const parsed = root.parse(text);
        root.fallback = parsed;
        root.pollError = "";

        if (parsed.connected) {
            console.info("Simterlinux netwerk: " + parsed.kind + " · "
                + (parsed.label.length > 0 ? parsed.label : parsed.iface)
                + (parsed.address.length > 0 ? " · " + parsed.address : ""));
        } else {
            console.info("Simterlinux netwerk: niet verbonden");
        }
    }

    function togglePopup() {
        if (!popup.visible && !root.usingQuickshell)
            root.refresh();
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    // ------------------------------------------------------------ terugval

    Process {
        id: pollProc
        command: [
            "sh", "-c",
            'LC_ALL=C nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device status 2>/dev/null; '
                + 'echo "@WIFI"; '
                + 'LC_ALL=C nmcli -t -f IN-USE,SSID,SIGNAL dev wifi 2>/dev/null; '
                + 'echo "@IP"; '
                + 'LC_ALL=C ip -brief -4 addr 2>/dev/null'
        ]

        stdout: StdioCollector {
            id: pollOut
            waitForEnd: true
            onStreamFinished: root.handleOutput(pollOut.text)
        }

        onExited: function(code) {
            root.polling = false;
            if (code !== 0)
                root.pollError = "Netwerkstatus kon niet gelezen worden";
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: !root.usingQuickshell
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // -------------------------------------------------------------- balkknop

    Module {
        id: button
        anchors.fill: parent
        padding: Lib.Theme.spacingSmall
        active: popup.visible
        onClicked: root.togglePopup()

        Image {
            anchors.verticalCenter: parent.verticalCenter
            width: Lib.Theme.iconSize
            height: Lib.Theme.iconSize
            sourceSize: Qt.size(Lib.Theme.iconSize, Lib.Theme.iconSize)
            fillMode: Image.PreserveAspectFit
            source: Quickshell.iconPath(root.iconName, "network-wireless")
            opacity: root.connected ? 1 : 0.6
        }
    }

    // ------------------------------------------------------------------ popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 360
        implicitHeight: 300
        padding: 0

        Item {
            anchors.fill: parent

            Rectangle {
                id: header
                width: parent.width
                height: 58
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
                        width: 21
                        height: 21
                        fillMode: Image.PreserveAspectFit
                        source: Quickshell.iconPath(root.iconName, "network-wireless")
                        opacity: root.connected ? 1 : 0.7
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    text: "Netwerk"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 31
                    text: root.statusText
                    color: root.connected ? Lib.Theme.success : Lib.Theme.textMuted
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

            Column {
                id: detailColumn
                x: 18
                y: 74
                width: parent.width - 36
                spacing: 0

                Repeater {
                    model: root.details

                    delegate: Item {
                        required property var modelData

                        width: detailColumn.width
                        height: 32
                        visible: modelData.value !== undefined
                            && String(modelData.value).length > 0

                        Text {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: Lib.Theme.textMuted
                            font.pixelSize: 11
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.left: parent.left
                            anchors.leftMargin: 110
                            anchors.verticalCenter: parent.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                            text: String(modelData.value)
                            color: Lib.Theme.text
                            font.pixelSize: 11
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: Lib.Theme.alpha(Lib.Theme.border, 0.55)
                        }
                    }
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                elide: Text.ElideRight
                text: root.pollError.length > 0
                    ? root.pollError
                    : root.sourceText
                color: root.pollError.length > 0
                    ? Lib.Theme.warning : Lib.Theme.alpha(Lib.Theme.textMuted, 0.75)
                font.pixelSize: 9
            }

            Rectangle {
                id: refreshBtn
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 34
                width: 92
                height: 26
                radius: 6
                visible: !root.usingQuickshell
                color: refreshArea.containsMouse
                    ? Lib.Theme.alpha(Lib.Theme.text, 0.10)
                    : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85)

                Text {
                    anchors.centerIn: parent
                    text: root.polling ? "Bezig…" : "Vernieuwen"
                    color: Lib.Theme.textMuted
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
