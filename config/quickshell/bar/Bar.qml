// De balk zelf: een zwevend paneel bovenaan met drie groepen.
//
// Links   werkbladen
// Midden  klok met datum
// Rechts  weer, updates, volume, netwerk, tray, Bluetooth en de powermenu.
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
    property string sessionKind: "none"

    // Houdt bij welke popup open is; alle popups in de balk delen deze groep.
    QtObject {
        id: popupGroup
        property var currentPopup: null
    }

    readonly property int barHeight: Lib.Config.bar.height
    readonly property int barMargin: Lib.Config.bar.margin
    readonly property bool atBottom: Lib.Config.bar.position === "bottom"
    readonly property bool floating: Lib.Config.bar.floating !== false
    readonly property int edge: root.floating ? root.barMargin : 0

    anchors {
        top: !root.atBottom
        bottom: root.atBottom
        left: true
        right: true
    }

    implicitHeight: root.barHeight + root.edge * 2
    exclusiveZone: root.testMode ? 0 : implicitHeight
    exclusionMode: root.testMode ? ExclusionMode.Ignore : ExclusionMode.Normal
    aboveWindows: true
    focusable: false
    color: "transparent"

    Rectangle {
        id: surface

        x: root.edge
        y: root.atBottom
            ? parent.height - root.barHeight - root.edge
            : root.edge
        width: parent.width - root.edge * 2
        height: root.barHeight
        radius: root.floating ? Lib.Theme.radius : 0
        color: Lib.Theme.alpha(Lib.Theme.background, Lib.Config.bar.opacity)
        border.width: root.floating ? 1 : 0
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

            Volume {
                id: volume
                popupGroup: popupGroup
                visible: Lib.Config.bar.widgets.volume
            }

            Network {
                id: network
                popupGroup: popupGroup
                visible: Lib.Config.bar.widgets.network
            }

            Tray {
                id: tray
                visible: Lib.Config.bar.widgets.tray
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

            SettingsPopup {
                id: settingsPopup
                popupGroup: popupGroup
            }

            PowerMenu {
                id: powerPopup
                popupGroup: popupGroup
                sessionKind: root.sessionKind
                testMode: root.testMode
                visible: Lib.Config.bar.widgets.power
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

    function toggleVolume() {
        volume.togglePopup();
    }

    function setVolumePercent(percent) {
        volume.setVolumePercent(percent);
    }

    function setInputVolumePercent(percent) {
        volume.setInputVolumePercent(percent);
    }

    function toggleMute() {
        volume.toggleMute();
    }

    function toggleInputMute() {
        volume.toggleInputMute();
    }

    function selectAudioDevice(id) {
        return volume.selectDeviceById(id);
    }

    function setVolumeTab(tab) {
        volume.setTab(tab);
    }

    function refreshNetwork() {
        network.refresh();
    }

    function toggleNetwork() {
        network.togglePopup();
    }

    function togglePower() {
        powerPopup.togglePopup();
    }

    function toggleSettings() {
        settingsPopup.togglePopup();
    }

    function setWallpaper(path) {
        settingsPopup.selectWallpaper(path);
    }

    function settingsInfo() {
        return settingsPopup.paletteInfo();
    }

    function wmInfo() {
        return settingsPopup.wmInfo();
    }

    function applyWmSettings() {
        settingsPopup.applyWmSettings(true);
    }

    function setIntSetting(path, value) {
        Lib.Config.set(String(path), Math.round(Number(value)));
    }

    function setStringSetting(path, value) {
        Lib.Config.set(String(path), String(value));
    }

    function powerAction(name, confirm) {
        if (confirm === true || confirm === "true") {
            powerPopup.pendingAction = name;
            powerPopup.perform(name);
        } else {
            powerPopup.request(name);
        }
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
            apt: updates.aptCount,
            flatpak: updates.flatpakCount,
            security: updates.security,
            packages: updates.packages.length,
            loading: updates.loading,
            error: updates.error,
            status: updates.statusText
        });
        console.info("Simterlinux updates-info: " + info);
        return info;
    }

    function volumeInfo() {
        const info = JSON.stringify({
            percent: volume.outputPercent,
            muted: volume.outputMuted,
            device: volume.outputDeviceName,
            sinkId: volume.sink ? volume.sink.id : null,
            inputPercent: volume.input.percent,
            inputMuted: volume.input.muted,
            inputDevice: volume.inputDeviceName,
            sourceId: volume.source ? volume.source.id : null,
            tab: volume.recording ? "opnemen" : "afspelen",
            sinks: volume.sinkList.length,
            sources: volume.sourceList.length,
            source: volume.output.pipewireUsable ? "pipewire" : "wpctl",
            inputSource: volume.input.pipewireUsable ? "pipewire" : "wpctl",
            error: volume.output.error,
            inputError: volume.input.error
        });
        console.info("Simterlinux volume-info: " + info);
        return info;
    }

    function networkInfo() {
        const info = JSON.stringify({
            connected: network.connected,
            kind: network.kind,
            label: network.label,
            interface: network.interfaceName,
            address: network.address,
            signal: network.signal,
            source: network.usingQuickshell ? "quickshell" : "nmcli/ip",
            error: network.pollError
        });
        console.info("Simterlinux netwerk-info: " + info);
        return info;
    }

    function powerInfo() {
        return powerPopup.powerInfo();
    }

    function closePopups() {
        bluetoothPopup.close();
        weather.closePopup();
        updates.closePopup();
        volume.closePopup();
        network.closePopup();
        settingsPopup.closePopup();
        powerPopup.closePopup();
    }
}
