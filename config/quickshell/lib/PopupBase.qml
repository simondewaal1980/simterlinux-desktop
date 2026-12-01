// Basis voor alle popups: ankert aan een balkitem, sluit op Escape of wanneer
// de focus naar buiten gaat, en houdt per groep maximaal één popup open.
//
// Gebruik:
//   PopupBase {
//       id: popup
//       anchorItem: someBarItem
//       implicitWidth: 320
//       implicitHeight: 200
//       Column { ... }
//   }
//   popup.open(someBarItem) / popup.close() / popup.toggle(someBarItem)

import QtQuick
import Quickshell

PopupWindow {
    id: root

    property Item anchorItem: null
    property var exclusiveGroup: null
    property int padding: Theme.spacing
    property int radius: Theme.radius
    property color backgroundColor: Theme.surface
    property color borderColor: Theme.border
    property bool closeOnEscape: true
    property bool closeOnFocusLost: true

    default property alias content: contentScope.data

    visible: false
    color: "transparent"
    implicitWidth: 320
    implicitHeight: 200
    grabFocus: true

    anchor {
        item: root.anchorItem
        rect: Qt.rect(0, 0,
            root.anchorItem ? root.anchorItem.width : 0,
            root.anchorItem ? root.anchorItem.height : 0)
        edges: Edges.Bottom
        gravity: Edges.Bottom
        margins {
            top: Theme.spacingSmall
        }
        adjustment: PopupAdjustment.SlideX | PopupAdjustment.FlipY
    }

    Rectangle {
        id: background
        anchors.fill: parent
        radius: root.radius
        color: root.backgroundColor
        border.width: 1
        border.color: root.borderColor
    }

    FocusScope {
        id: contentScope
        anchors.fill: parent
        anchors.margins: root.padding
        focus: root.visible

        Keys.onEscapePressed: {
            if (root.closeOnEscape)
                root.close();
        }

        onActiveFocusChanged: {
            if (root.visible && root.closeOnFocusLost && !activeFocus)
                root.close();
        }
    }

    onVisibleChanged: {
        if (visible) {
            if (root.exclusiveGroup) {
                const current = root.exclusiveGroup.currentPopup;
                if (current && current !== root)
                    current.close();
                root.exclusiveGroup.currentPopup = root;
            }
            contentScope.forceActiveFocus();
        } else if (root.exclusiveGroup && root.exclusiveGroup.currentPopup === root) {
            root.exclusiveGroup.currentPopup = null;
        }
    }

    function open(item) {
        if (item !== undefined && item !== null)
            anchorItem = item;
        visible = true;
    }

    function close() {
        visible = false;
    }

    function toggle(item) {
        if (visible && (item === undefined || item === null || item === anchorItem))
            close();
        else
            open(item);
    }
}
