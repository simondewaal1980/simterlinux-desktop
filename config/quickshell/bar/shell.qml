// Simterlinux — minimale balk-shell (stap 2).
//
// Start met:
//   SIMTER_TEST=1 quickshell -p config/quickshell/bar
// In testmodus reserveert de balk geen ruimte, zodat de LXQt-sessie niet
// verspringt. Zonder SIMTER_TEST gedraagt de balk zich als echte paneelbalk.
//
// De widgetindeling volgt in stap 3 (Bar.qml). Tot die tijd toont de balk
// alleen zijn achtergrond met een klein plaatsaanduidingstekstje.

//@ pragma IconTheme Papirus-Dark

import QtQuick
import Quickshell
import "lib" as Lib

ShellRoot {
    id: root

    readonly property bool testMode: String(Quickshell.env("SIMTER_TEST") || "") === "1"
    readonly property int barHeight: Lib.Config.bar.height
    readonly property int barMargin: Lib.Config.bar.margin

    PanelWindow {
        id: panel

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
            id: bar

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: root.barMargin
            anchors.leftMargin: root.barMargin
            anchors.rightMargin: root.barMargin
            height: root.barHeight
            radius: Lib.Theme.radius
            color: Lib.Theme.overlay
            border.width: 1
            border.color: Lib.Theme.alpha(Lib.Theme.border, 0.9)

            // Plaatsaanduiding; wordt in stap 3 vervangen door de echte indeling.
            Text {
                anchors.centerIn: parent
                text: "Simterlinux"
                color: Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSize
                font.letterSpacing: 0.5
            }
        }
    }

    Component.onCompleted: {
        console.info("Simterlinux balk: testMode=" + root.testMode
            + " hoogte=" + root.barHeight
            + " marge=" + root.barMargin
            + " config=" + Lib.Config.settingsPath);
    }
}
