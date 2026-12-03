// Container voor een widgetgroep in de balk: padding, hoverachtergrond en
// klikafhandeling. Kinderen worden in een rij geplaatst en samen gecentreerd.

import QtQuick
import "lib" as Lib

Item {
    id: root

    default property alias content: contentHolder.data

    property int padding: Lib.Theme.spacingSmall
    property bool active: false
    property bool interactive: true
    property color baseColor: "transparent"

    readonly property bool hovered: hover.hovered

    signal clicked()

    // Alle balkitems houden dezelfde hoogte als een icoonknop
    // (iconSize + 2 × spacing). Zonder dit minimum zijn tekstmodules zoals
    // weer/volume maar net zo hoog als hun tekst en staan hun iconen hoger
    // dan de tray- en instellingenknoppen.
    readonly property int minimumHeight: Lib.Theme.iconSize + Lib.Theme.spacing * 2

    implicitWidth: contentHolder.implicitWidth + padding * 2
    implicitHeight: Math.max(contentHolder.implicitHeight, minimumHeight)

    Rectangle {
        id: background
        anchors.fill: parent
        radius: Math.max(0, Lib.Theme.radius - 3)
        color: root.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.20)
            : (root.hovered && root.interactive
                ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                : root.baseColor)
        border.width: root.active ? 1 : 0
        border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.45)
    }

    Row {
        id: contentHolder
        anchors.centerIn: parent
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
