// Systeem tray (SNI/StatusNotifierItem).
//
// Toont elk item uit Quickshell.Services.SystemTray als icoon in de balk.
// Linksklik activeert het item, rechtsklik opent het bijbehorende menu via
// QsMenuAnchor, scrollen wordt doorgegeven aan het item.
//
// Oudere XEmbed-only tray-apps verschijnen hier niet; dat is een bekende
// beperking van SNI (zie PROGRESS.md).

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "lib" as Lib

Module {
    id: root

    readonly property int count: SystemTray.items.values.length

    interactive: false
    padding: Lib.Theme.spacingSmall
    visible: Lib.Config.bar.widgets.tray && root.count > 0

    Component.onCompleted: console.info("Simterlinux tray: " + root.count + " item(s)")
    onCountChanged: console.info("Simterlinux tray: " + root.count + " item(s)")

    Repeater {
        model: SystemTray.items

        delegate: Item {
            id: trayButton
            required property int index
            required property var modelData
            readonly property var item: trayButton.modelData

            readonly property bool needsAttention: trayButton.item
                && trayButton.item.status === Status.NeedsAttention
            readonly property bool hasIcon: trayButton.item
                && trayButton.item.icon
                && trayButton.item.icon.length > 0

            implicitWidth: Lib.Theme.iconSize + Lib.Theme.spacing * 2
            implicitHeight: Lib.Theme.iconSize + Lib.Theme.spacing * 2

            Rectangle {
                anchors.fill: parent
                radius: Math.max(0, Lib.Theme.radius - 3)
                color: trayButton.needsAttention
                    ? Lib.Theme.alpha(Lib.Theme.warning, 0.25)
                    : (hover.hovered
                        ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                        : "transparent")
                border.width: trayButton.needsAttention ? 1 : 0
                border.color: Lib.Theme.warning
            }

            Image {
                anchors.centerIn: parent
                width: Lib.Theme.iconSize
                height: Lib.Theme.iconSize
                sourceSize: Qt.size(Lib.Theme.iconSize, Lib.Theme.iconSize)
                fillMode: Image.PreserveAspectFit
                source: trayButton.hasIcon
                    ? trayButton.item.icon
                    : Quickshell.iconPath("application-x-executable", "application-x-executable")
                visible: status !== Image.Error
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                acceptedButtons: Qt.LeftButton
                onTapped: {
                    if (!trayButton.item)
                        return;
                    if (trayButton.item.onlyMenu && trayButton.item.hasMenu)
                        trayMenu.open();
                    else
                        trayButton.item.activate();
                }
            }

            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: {
                    if (!trayButton.item)
                        return;
                    if (trayButton.item.hasMenu)
                        trayMenu.open();
                    else
                        trayButton.item.secondaryActivate();
                }
            }

            TapHandler {
                acceptedButtons: Qt.MiddleButton
                onTapped: {
                    if (trayButton.item)
                        trayButton.item.secondaryActivate();
                }
            }

            WheelHandler {
                onWheel: function(event) {
                    if (trayButton.item)
                        trayButton.item.scroll(event.angleDelta.y, false);
                }
            }

            // Platformmenu van het tray-item, verankerd onder het icoon.
            QsMenuAnchor {
                id: trayMenu
                menu: trayButton.item ? trayButton.item.menu : null
                anchor.item: trayButton
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
                anchor.margins.top: Lib.Theme.spacingSmall
            }
        }
    }
}
