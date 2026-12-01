// Bluetooth-widget voor de LXQt-balk.
//
// Dunne host rond de gedeelde popup in ../../lib/BluetoothPopup.qml. De
// bestaande paneelknop en ~/.local/bin/bluetooth-widget gebruiken nog steeds
// dezelfde IPC-naam en functies:
//
//   quickshell ipc -p ~/.config/quickshell/bluetooth call bluetooth toggle
//   quickshell ipc -p ~/.config/quickshell/bluetooth call bluetooth scan
//   quickshell ipc -p ~/.config/quickshell/bluetooth call bluetooth pairDevice <MAC>
//
// Zonder balkitem valt de popup terug op de vroegere plek rechtsonder, boven
// de LXQt-panel.

//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import Quickshell.Io
import "lib" as Lib

ShellRoot {
    id: root

    Lib.BluetoothPopup {
        id: popup
        fallbackMarginBottom: 40
    }

    IpcHandler {
        target: "bluetooth"

        function toggle() {
            popup.toggle();
        }

        function open() {
            popup.open();
        }

        function close() {
            popup.close();
        }

        function scan() {
            popup.toggleScan();
        }

        function pairDevice(address: string) {
            popup.pairDevice(address);
        }
    }
}
