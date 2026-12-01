// Klok met datum in het midden van de balk.
//
// Een kalenderpopup volgt samen met de popup-herziening (PopupBase krijgt op
// X11 een focusbare PanelWindow in plaats van een PopupWindow). Tot die tijd
// is dit een compacte, niet-interactieve weergave.

import QtQuick
import "lib" as Lib

Module {
    id: root

    property date now: new Date()

    readonly property var dayNames: ["zo", "ma", "di", "wo", "do", "vr", "za"]
    readonly property var monthNames: [
        "jan", "feb", "mrt", "apr", "mei", "jun",
        "jul", "aug", "sep", "okt", "nov", "dec"
    ]

    interactive: false
    padding: Lib.Theme.spacing

    function formatTime(value) {
        return Qt.formatDateTime(value, "HH:mm");
    }

    function formatDate(value) {
        return root.dayNames[value.getDay()] + " " + value.getDate() + " "
            + root.monthNames[value.getMonth()];
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    Row {
        spacing: Lib.Theme.spacing

        Item {
            implicitWidth: timeLabel.implicitWidth
            implicitHeight: Lib.Theme.fontSize + 6

            Text {
                id: timeLabel
                anchors.verticalCenter: parent.verticalCenter
                text: root.formatTime(root.now)
                color: Lib.Theme.text
                font.pixelSize: Lib.Theme.fontSize + 1
                font.bold: true
            }
        }

        Item {
            implicitWidth: dateLabel.implicitWidth
            implicitHeight: Lib.Theme.fontSize + 6

            Text {
                id: dateLabel
                anchors.verticalCenter: parent.verticalCenter
                text: root.formatDate(root.now)
                color: Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSizeSmall
            }
        }
    }
}
