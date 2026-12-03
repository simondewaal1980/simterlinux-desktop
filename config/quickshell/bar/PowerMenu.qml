// Power-menu voor de balk.
//
// Popup met vergrendelen, slaapstand, afmelden, herstarten en afsluiten.
// Vergrendelen en slaapstand gaan direct; de laatste drie vragen eerst om
// bevestiging in de popup.
//
// Veiligheid:
// - in testmodus (SIMTER_TEST=1) worden power-acties geweigerd en alleen
//   gelogd, tenzij SIMTER_ALLOW_POWER=1 expliciet is gezet;
// - met SIMTER_POWER_DRYRUN=1 wordt de commando-regel wel opgebouwd en gelogd,
//   maar niets uitgevoerd. Daarmee zijn de bevestigingsflow en de commando's
//   per sessie te testen zonder de machine te herstarten.
//
// De commando's hangen van de sessie af: hyprlock/hyprctl onder Hyprland,
// i3lock/bspc onder BSPWM, en lxqt-leave als er geen WM-backend is.

import QtQuick
import Quickshell
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null
    property string sessionKind: "none"
    property bool testMode: false

    property string pendingAction: ""
    property string message: ""

    readonly property bool allowPower: String(
        Quickshell.env("SIMTER_ALLOW_POWER") || "") === "1"
    readonly property bool dryRun: String(
        Quickshell.env("SIMTER_POWER_DRYRUN") || "") === "1"

    readonly property bool hyprland: root.sessionKind === "hyprland"
        || String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "").length > 0
    readonly property bool bspwm: !root.hyprland && (root.sessionKind === "bspwm"
        || String(Quickshell.env("BSPWM_SOCKET") || "").length > 0)

    readonly property string sessionName: root.hyprland
        ? "Hyprland" : (root.bspwm ? "BSPWM" : "X11")

    readonly property var actions: [
        { id: "lock", label: "Vergrendelen", icon: "system-lock-screen",
            confirm: false, danger: false },
        { id: "suspend", label: "Slaapstand", icon: "system-suspend",
            confirm: false, danger: false },
        { id: "logout", label: "Afmelden", icon: "system-log-out",
            confirm: true, danger: false },
        { id: "reboot", label: "Herstarten", icon: "system-reboot",
            confirm: true, danger: true },
        { id: "shutdown", label: "Afsluiten", icon: "system-shutdown",
            confirm: true, danger: true }
    ]

    readonly property var pending: root.actionById(root.pendingAction)

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onVisibleChanged: {
        if (!visible)
            popup.close();
    }

    function actionById(id) {
        for (let i = 0; i < root.actions.length; ++i) {
            if (root.actions[i].id === id)
                return root.actions[i];
        }
        return null;
    }

    function commandFor(id) {
        switch (id) {
        case "lock":
            return root.hyprland ? ["hyprlock"] : ["i3lock", "-c", "000000"];
        case "suspend":
            return ["systemctl", "suspend"];
        case "logout":
            if (root.hyprland)
                return ["hyprctl", "dispatch", "hl.dsp.exit()"];
            if (root.bspwm)
                return ["bspc", "quit"];
            return ["lxqt-leave", "--logout"];
        case "reboot":
            return ["systemctl", "reboot"];
        case "shutdown":
            return ["systemctl", "poweroff"];
        }
        return [];
    }

    function request(id) {
        const action = root.actionById(id);
        if (!action)
            return;
        root.message = "";
        if (action.confirm) {
            root.pendingAction = id;
            return;
        }
        root.perform(id);
    }

    function perform(id) {
        const action = root.actionById(id);
        if (!action)
            return;

        const command = root.commandFor(id);
        if (command.length === 0) {
            root.message = "Onbekende actie";
            return;
        }

        root.pendingAction = "";

        if (root.testMode && !root.allowPower) {
            root.message = "Testmodus: " + action.label + " niet uitgevoerd";
            console.info("Simterlinux power (testmodus): " + action.label
                + " geweigerd · " + command.join(" "));
            return;
        }

        console.info("Simterlinux power: " + action.label + " · "
            + command.join(" "));

        if (root.dryRun) {
            root.message = "Proefmodus: " + action.label + " niet uitgevoerd";
            return;
        }

        Quickshell.execDetached(command);
        popup.close();
    }

    function cancelPending() {
        root.pendingAction = "";
    }

    function togglePopup() {
        if (!popup.visible) {
            root.pendingAction = "";
            root.message = "";
        }
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    function powerInfo() {
        const info = JSON.stringify({
            session: root.sessionName,
            testMode: root.testMode,
            allowPower: root.allowPower,
            dryRun: root.dryRun,
            pending: root.pendingAction,
            message: root.message,
            actions: root.actions.length
        });
        console.info("Simterlinux power-info: " + info);
        return info;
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
            source: Quickshell.iconPath("system-shutdown", "system-shutdown")
        }
    }

    // ------------------------------------------------------------------ popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 320
        implicitHeight: 344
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
                        source: Quickshell.iconPath("system-shutdown", "system-shutdown")
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    text: "Energie"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 31
                    text: "Sessie · " + root.sessionName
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

            Column {
                id: actionColumn
                x: 10
                y: 66
                width: parent.width - 20
                spacing: 2

                Repeater {
                    model: root.actions

                    delegate: Rectangle {
                        required property var modelData

                        width: actionColumn.width
                        height: 46
                        radius: 7
                        color: actionArea.containsMouse
                            ? Lib.Theme.alpha(modelData.danger
                                ? Lib.Theme.danger : Lib.Theme.accent, 0.14)
                            : "transparent"

                        Image {
                            id: actionIcon
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 20
                            height: 20
                            sourceSize: Qt.size(20, 20)
                            fillMode: Image.PreserveAspectFit
                            source: Quickshell.iconPath(modelData.icon, modelData.icon)
                        }

                        Text {
                            anchors.left: actionIcon.right
                            anchors.leftMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: modelData.danger ? Lib.Theme.danger : Lib.Theme.text
                            font.pixelSize: 12
                        }

                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            visible: modelData.confirm
                            text: "…"
                            color: Lib.Theme.textMuted
                            font.pixelSize: 12
                        }

                        MouseArea {
                            id: actionArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.request(modelData.id)
                        }
                    }
                }
            }

            Text {
                id: statusText
                anchors.left: parent.left
                anchors.leftMargin: 20
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                elide: Text.ElideRight
                text: root.message.length > 0
                    ? root.message
                    : (root.testMode && !root.allowPower
                        ? "Testmodus · power-acties geblokkeerd"
                        : (root.dryRun
                            ? "Proefmodus · acties worden alleen gelogd"
                            : "Acties gelden direct voor deze sessie"))
                color: root.message.length > 0
                    ? Lib.Theme.warning : Lib.Theme.alpha(Lib.Theme.textMuted, 0.75)
                font.pixelSize: 9
            }

            // ---- bevestiging

            Rectangle {
                id: confirmOverlay
                anchors.fill: parent
                visible: root.pendingAction.length > 0
                radius: popup.radius
                color: Lib.Theme.surface
                border.width: 1
                border.color: Lib.Theme.border
                z: 10

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    spacing: 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 44
                        height: 44
                        radius: 22
                        color: Lib.Theme.alpha(
                            root.pending && root.pending.danger
                                ? Lib.Theme.danger : Lib.Theme.accent, 0.16)

                        Image {
                            anchors.centerIn: parent
                            width: 24
                            height: 24
                            fillMode: Image.PreserveAspectFit
                            source: Quickshell.iconPath(
                                root.pending ? root.pending.icon : "system-shutdown",
                                "system-shutdown")
                        }
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.pending ? root.pending.label + "?" : ""
                        color: root.pending && root.pending.danger
                            ? Lib.Theme.danger : Lib.Theme.text
                        font.pixelSize: 17
                        font.bold: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        text: "Deze actie geldt direct voor de huidige sessie."
                        color: Lib.Theme.textMuted
                        font.pixelSize: 10
                    }

                    Item {
                        width: 1
                        height: 8
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 10

                        Rectangle {
                            width: 108
                            height: 32
                            radius: 7
                            color: cancelArea.containsMouse
                                ? Lib.Theme.alpha(Lib.Theme.text, 0.10)
                                : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.9)
                            border.width: 1
                            border.color: Lib.Theme.border

                            Text {
                                anchors.centerIn: parent
                                text: "Annuleren"
                                color: Lib.Theme.text
                                font.pixelSize: 11
                            }

                            MouseArea {
                                id: cancelArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.cancelPending()
                            }
                        }

                        Rectangle {
                            width: 108
                            height: 32
                            radius: 7
                            color: confirmArea.containsMouse
                                ? Lib.Theme.alpha(Lib.Theme.danger, 0.42)
                                : Lib.Theme.alpha(Lib.Theme.danger, 0.26)
                            border.width: 1
                            border.color: Lib.Theme.alpha(Lib.Theme.danger, 0.7)

                            Text {
                                anchors.centerIn: parent
                                text: "Ja, " + (root.pending
                                    ? root.pending.label.toLowerCase() : "doorgaan")
                                color: Lib.Theme.lighten(Lib.Theme.danger, 0.45)
                                font.pixelSize: 11
                                font.bold: true
                            }

                            MouseArea {
                                id: confirmArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.perform(root.pendingAction)
                            }
                        }
                    }
                }
            }
        }
    }
}
