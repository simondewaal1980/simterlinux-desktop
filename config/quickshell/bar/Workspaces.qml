// Tien werkbladen, getekend volgens het contract uit WorkspaceBackend.qml.
// Zonder backend (testmodus onder LXQt) blijven het tien lege knoppen met
// nummer 1…10; klikken doet dan niets.

import QtQuick
import "lib" as Lib

Module {
    id: root

    property var backend: null

    readonly property int workspaceCount: backend && backend.count > 0
        ? backend.count
        : 10
    readonly property int activeIndex: backend ? backend.active : 0
    readonly property var workspaceStates: backend ? backend.states : []

    interactive: false
    padding: Lib.Theme.spacingSmall

    function selectWorkspace(index) {
        if (!root.backend) {
            console.info("Simterlinux balk: testmodus, werkblad "
                + (index + 1) + " heeft geen WM-backend");
            return;
        }
        root.backend.activate(index);
    }

    function isOccupied(index) {
        const state = root.workspaceStates ? root.workspaceStates[index] : null;
        return state ? !!state.occupied : false;
    }

    function isUrgent(index) {
        const state = root.workspaceStates ? root.workspaceStates[index] : null;
        return state ? !!state.urgent : false;
    }

    Repeater {
        model: root.workspaceCount

        delegate: Item {
            id: workspace
            required property int index

            readonly property bool active: workspace.index === root.activeIndex
            readonly property bool occupied: root.isOccupied(workspace.index)
            readonly property bool urgent: root.isUrgent(workspace.index)
            readonly property bool hovered: hover.hovered

            implicitWidth: Math.max(Lib.Theme.iconSize + 4,
                label.implicitWidth + Lib.Theme.spacing * 2)
            implicitHeight: Lib.Theme.iconSize + 4

            Rectangle {
                anchors.fill: parent
                radius: Math.max(0, Lib.Theme.radius - 3)
                color: workspace.active
                    ? Lib.Theme.accent
                    : (workspace.urgent
                        ? Lib.Theme.alpha(Lib.Theme.warning, 0.25)
                        : (workspace.hovered
                            ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                            : "transparent"))
                border.width: workspace.urgent && !workspace.active ? 1 : 0
                border.color: Lib.Theme.warning

                Behavior on color {
                    ColorAnimation { duration: 120 }
                }
            }

            Text {
                id: label
                anchors.centerIn: parent
                text: workspace.index + 1
                font.pixelSize: Lib.Theme.fontSizeSmall
                font.bold: workspace.active
                color: workspace.active
                    ? Lib.Theme.onAccent
                    : (workspace.urgent
                        ? Lib.Theme.warning
                        : (workspace.occupied
                            ? Lib.Theme.text
                            : Lib.Theme.alpha(Lib.Theme.textMuted, 0.6)))
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: root.selectWorkspace(workspace.index)
            }
        }
    }

    WheelHandler {
        onWheel: function (event) {
            if (!root.backend)
                return;
            if (event.angleDelta.y > 0)
                root.backend.prev();
            else if (event.angleDelta.y < 0)
                root.backend.next();
        }
    }
}
