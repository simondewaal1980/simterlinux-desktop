// Simterlinux — balk-shell.
//
// Start met:
//   quickshell -p config/quickshell/bar            (echte balk)
//   SIMTER_TEST=1 quickshell -p config/quickshell/bar   (naast LXQt)
//
// De WM-backend wordt hier gekozen. Alleen onder Hyprland wordt
// HyprlandBackend.qml geladen (het enige bestand met een Hyprland-import);
// onder BSPWM BspwmBackend.qml. Zonder WM blijft de balk statisch.
// SIMTER_WM=bspwm|hyprland forceert een backend voor tests.

//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import Quickshell.Io
import "lib" as Lib

ShellRoot {
    id: root

    readonly property bool testMode: String(Quickshell.env("SIMTER_TEST") || "") === "1"
    readonly property string sessionKind: root.detectSession()

    function detectSession() {
        const override = String(Quickshell.env("SIMTER_WM") || "").toLowerCase();
        if (override === "bspwm" || override === "hyprland")
            return override;

        if (root.testMode)
            return "none";

        if (String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "").length > 0)
            return "hyprland";

        const desktop = [
            Quickshell.env("XDG_CURRENT_DESKTOP"),
            Quickshell.env("XDG_SESSION_DESKTOP"),
            Quickshell.env("DESKTOP_SESSION")
        ].map(value => String(value || "")).join(":").toLowerCase();

        if (desktop.indexOf("hyprland") !== -1)
            return "hyprland";
        if (desktop.indexOf("bspwm") !== -1
                || String(Quickshell.env("BSPWM_SOCKET") || "").length > 0)
            return "bspwm";

        return "none";
    }

    Loader {
        id: backendLoader

        active: root.sessionKind !== "none"
        asynchronous: false
        source: root.sessionKind === "hyprland"
            ? "lib/HyprlandBackend.qml"
            : (root.sessionKind === "bspwm" ? "lib/BspwmBackend.qml" : "")

        onStatusChanged: {
            if (status === Loader.Error)
                console.warn("Simterlinux balk: WM-backend kon niet geladen worden");
        }
    }

    Bar {
        id: bar

        testMode: root.testMode
        backend: backendLoader.item
        sessionKind: root.sessionKind
    }

    // IPC voor tests en latere bediening op afstand:
    //   quickshell ipc -p config/quickshell/bar call simter toggleBluetooth
    IpcHandler {
        target: "simter"

        function toggleBluetooth() {
            bar.toggleBluetooth();
        }

        function scanBluetooth() {
            bar.toggleBluetoothScan();
        }

        function toggleWeather() {
            bar.toggleWeather();
        }

        function refreshWeather() {
            bar.refreshWeather();
        }

        function toggleUpdates() {
            bar.toggleUpdates();
        }

        function refreshUpdates() {
            bar.refreshUpdates();
        }

        function toggleVolume() {
            bar.toggleVolume();
        }

        function setVolumePercent(percent: int) {
            bar.setVolumePercent(percent);
        }

        function setInputVolumePercent(percent: int) {
            bar.setInputVolumePercent(percent);
        }

        function toggleMute() {
            bar.toggleMute();
        }

        function toggleInputMute() {
            bar.toggleInputMute();
        }

        function selectAudioDevice(id: int) {
            bar.selectAudioDevice(id);
        }

        function setVolumeTab(tab: int) {
            bar.setVolumeTab(tab);
        }

        function refreshNetwork() {
            bar.refreshNetwork();
        }

        function toggleNetwork() {
            bar.toggleNetwork();
        }

        function togglePower() {
            bar.togglePower();
        }

        function toggleSettings() {
            bar.toggleSettings();
        }

        function setWallpaper(path: string) {
            bar.setWallpaper(path);
        }

        function settingsInfo() {
            return bar.settingsInfo();
        }

        function wmInfo() {
            return bar.wmInfo();
        }

        function applyWmSettings() {
            bar.applyWmSettings();
        }

        function setIntSetting(path: string, value: int) {
            bar.setIntSetting(path, value);
        }

        function setStringSetting(path: string, value: string) {
            bar.setStringSetting(path, value);
        }

        function powerAction(name: string, confirm: bool) {
            bar.powerAction(name, confirm);
        }

        function weatherInfo() {
            return bar.weatherInfo();
        }

        function updatesInfo() {
            return bar.updatesInfo();
        }

        function volumeInfo() {
            return bar.volumeInfo();
        }

        function networkInfo() {
            return bar.networkInfo();
        }

        function powerInfo() {
            return bar.powerInfo();
        }

        function closePopups() {
            bar.closePopups();
        }
    }

    Component.onCompleted: {
        console.info("Simterlinux balk: testMode=" + root.testMode
            + " sessie=" + root.sessionKind
            + " hoogte=" + Lib.Config.bar.height
            + " marge=" + Lib.Config.bar.margin
            + " config=" + Lib.Config.settingsPath);
    }
}
