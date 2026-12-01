// Icoonknop met hover-, actief- en tooltipstatus.
//
// De tooltiptekst wordt hier alleen bijgehouden; de balk toont hem later via
// een PopupBase. Zo blijft deze knop bruikbaar zonder extra venster.

import QtQuick
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    property string icon: ""
    property string tooltip: ""
    property bool active: false
    property bool interactive: true
    property int iconSize: Theme.iconSize
    property int buttonSize: iconSize + Theme.spacing * 2

    readonly property bool hovered: hover.hovered
    readonly property bool hasTooltip: tooltip.length > 0

    signal clicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize

    Rectangle {
        id: background
        anchors.fill: parent
        radius: Math.max(0, Theme.radius - 2)
        color: root.active
            ? Theme.alpha(Theme.accent, 0.20)
            : (root.hovered && root.interactive
                ? Theme.alpha(Theme.text, 0.08)
                : "transparent")
        border.width: root.active ? 1 : 0
        border.color: Theme.alpha(Theme.accent, 0.45)
    }

    IconImage {
        id: image
        anchors.centerIn: parent
        implicitSize: root.iconSize
        source: root.icon.length > 0 ? Quickshell.iconPath(root.icon, true) : ""
        visible: root.icon.length > 0 && status !== Image.Error
    }

    Text {
        anchors.centerIn: parent
        visible: !image.visible
        text: "?"
        color: Theme.textMuted
        font.pixelSize: Theme.fontSize
    }

    HoverHandler {
        id: hover
        enabled: root.interactive
    }

    TapHandler {
        enabled: root.interactive
        onTapped: root.clicked()
    }
}
