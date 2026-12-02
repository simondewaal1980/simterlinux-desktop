// De balk zelf: een zwevend paneel bovenaan met drie groepen.
//
// Links   werkbladen
// Midden  klok met datum
// Rechts  weer, updates, tray en Bluetooth; stap 6 voegt volume, netwerk en
//         de powermenu toe.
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

    // Houdt bij welke popup open is; alle popups in de balk delen deze groep.
    QtObject {
        id: popupGroup
        property var currentPopup: null
    }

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

            Weather {
                id: weather
                popupGroup: popupGroup
                visible: Lib.Config.bar.widgets.weather
            }

            Updates {
                id: updates
                popupGroup: popupGroup
                visible: Lib.Config.bar.widgets.updates
            }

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
        exclusiveGroup: popupGroup
    }

    function toggleBluetooth() {
        bluetoothPopup.toggle(bluetoothButton);
    }

    function toggleBluetoothScan() {
        bluetoothPopup.toggleScan();
    }

    function toggleWeather() {
        weather.togglePopup();
    }

    function refreshWeather() {
        weather.refresh();
    }

    function toggleUpdates() {
        updates.togglePopup();
    }

    function refreshUpdates() {
        updates.refresh();
    }

    // Compacte status voor tests en latere diagnoses (IPC).
    function weatherInfo() {
        const info = JSON.stringify({
            hasData: weather.hasData,
            temperature: weather.temperature,
            condition: weather.condition,
            stale: weather.stale,
            loading: weather.loading,
            error: weather.error,
            status: weather.statusText
        });
        console.info("Simterlinux weer-info: " + info);
        return info;
    }

    function updatesInfo() {
        const info = JSON.stringify({
            hasReport: updates.hasReport,
            count: updates.count,
            security: updates.security,
            packages: updates.packages.length,
            loading: updates.loading,
            error: updates.error,
            status: updates.statusText
        });
        console.info("Simterlinux updates-info: " + info);
        return info;
    }

    function closePopups() {
        bluetoothPopup.close();
        weather.closePopup();
        updates.closePopup();
    }
}
