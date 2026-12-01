// De balk zelf: een zwevend paneel bovenaan met drie groepen.
//
// Links   werkbladen
// Midden  klok met datum
// Rechts  tray en Bluetooth; hier komen in stap 5–6 weer, volume enz.
//
// In testmodus (SIMTER_TEST=1) reserveert het paneel geen ruimte, zodat de
// LXQt-panel en de bestaande sessie niet verspringen.

import QtQuick
import Quickshell
import "lib" as Lib

PanelWindow {
    id: root

    property bool testMode: false
    property var backend: null

    readonly property int barHeight: Lib.Config.bar.height
    readonly property int barMargin: Lib.Config.bar.margin

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: root.barHeight + root.barMargin * 2
    exclusiveZone: root.testMode ? 0 : implicitHeight
    exclusionMode: root.testMode ? ExclusionMode.Ignore : ExclusionMode.Normal
    aboveWindows: true
    focusable: false
    color: "transparent"

    Rectangle {
        id: surface

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: root.barMargin
            leftMargin: root.barMargin
            rightMargin: root.barMargin
        }
        height: root.barHeight
        radius: Lib.Theme.radius
        color: Lib.Theme.alpha(Lib.Theme.background, Lib.Config.bar.opacity)
        border.width: 1
        border.color: Lib.Theme.alpha(Lib.Theme.border, 0.9)
    }

    Module {
        id: workspaceGroup
        anchors.left: surface.left
        anchors.leftMargin: Lib.Theme.spacingSmall
        anchors.verticalCenter: surface.verticalCenter
        padding: Lib.Theme.spacingSmall

        visible: Lib.Config.bar.widgets.workspaces

        Workspaces {
            backend: root.backend
        }
    }

    Clock {
        id: clock
        anchors.centerIn: surface

        visible: Lib.Config.bar.widgets.clock
    }

    Lib.Divider {
        anchors.right: clock.left
        anchors.rightMargin: Lib.Theme.spacingSmall
        anchors.verticalCenter: surface.verticalCenter

        visible: clock.visible
    }

    Lib.Divider {
        anchors.left: clock.right
        anchors.leftMargin: Lib.Theme.spacingSmall
        anchors.verticalCenter: surface.verticalCenter

        visible: clock.visible
    }

    Module {
        id: statusGroup
        anchors.right: surface.right
        anchors.rightMargin: Lib.Theme.spacingSmall
        anchors.verticalCenter: surface.verticalCenter
        padding: Lib.Theme.spacingSmall

        interactive: false

        Row {
            spacing: Lib.Theme.spacingSmall

            Tray {
                id: tray
            }

            Module {
                id: bluetoothGroup
                padding: Lib.Theme.spacingSmall
                visible: Lib.Config.bar.widgets.bluetooth

                Lib.IconButton {
                    id: bluetoothButton
                    icon: bluetoothPopup.barIcon
                    tooltip: bluetoothPopup.barTooltip
                    active: bluetoothPopup.visible
                    onClicked: bluetoothPopup.toggle(bluetoothButton)
                }
            }

            Lib.Divider {
                anchors.verticalCenter: parent.verticalCenter
                visible: tray.visible || bluetoothGroup.visible
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Simterlinux"
                color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.8)
                font.pixelSize: Lib.Theme.fontSizeSmall
                font.letterSpacing: 0.5
            }
        }
    }

    // Gedeelde Bluetooth-popup; de knop hierboven opent hem.
    Lib.BluetoothPopup {
        id: bluetoothPopup
    }

    function toggleBluetooth() {
        bluetoothPopup.toggle(bluetoothButton);
    }

    function toggleBluetoothScan() {
        bluetoothPopup.toggleScan();
    }

    function closePopups() {
        bluetoothPopup.close();
    }
}
