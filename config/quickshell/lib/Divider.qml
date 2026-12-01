// Dunne scheidingslijn tussen widgetgroepen in de balk.

import QtQuick

Item {
    id: root

    property int thickness: 1
    property int length: 16
    property color lineColor: Theme.alpha(Theme.textMuted, 0.35)

    implicitWidth: thickness
    implicitHeight: length

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.lineColor
    }
}
