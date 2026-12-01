// Basis voor alle popups.
//
// Op X11 krijgt een PopupWindow geen toetsenbordfocus (Escape en klik-buiten
// werken dan niet). Daarom is dit sinds stap 4 een focusbare PanelWindow met
// een eigen positie: standaard direct onder het balkitem waaraan de popup
// hangt, met een terugvalpositie rechtsonder voor de losse LXQt-widget.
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
//
// De popup houdt per exclusieve groep maximaal één venster open. Sluiten kan
// met Escape, met de close()-functie (bijvoorbeeld de ✕-knop) en, als de
// compositor focus geeft, door de focus te verliezen.

import QtQuick
import Quickshell

PanelWindow {
    id: root

    property Item anchorItem: null
    property var exclusiveGroup: null
    property int padding: Theme.spacing
    property int radius: Theme.radius
    property color backgroundColor: Theme.surface
    property color borderColor: Theme.border
    property bool closeOnEscape: true
    property bool closeOnFocusLost: true

    // Plaatsing onder het anker; de terugval (geen anker) is rechtsonder.
    property int anchorGap: Theme.spacingSmall
    property int edgeMargin: Theme.spacing
    property int fallbackMarginBottom: 40

    // Wordt bij open() herberekend; margins zijn niet reactief op itemposities.
    property int anchorLeft: root.edgeMargin
    property int anchorTop: Theme.barHeight + Theme.barMargin * 2 + Theme.spacingSmall

    default property alias content: contentScope.data

    readonly property bool hasAnchor: anchorItem !== null && anchorItem !== undefined
    readonly property bool isOpen: visible

    visible: false
    color: "transparent"
    implicitWidth: 320
    implicitHeight: 200
    focusable: true
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    anchors.top: root.hasAnchor
    anchors.left: root.hasAnchor
    anchors.right: !root.hasAnchor
    anchors.bottom: !root.hasAnchor

    margins.top: root.hasAnchor ? root.anchorTop : 0
    margins.left: root.hasAnchor ? root.anchorLeft : 0
    margins.right: root.hasAnchor ? 0 : root.edgeMargin
    margins.bottom: root.hasAnchor ? 0 : root.fallbackMarginBottom

    // Herbereken de positie ten opzichte van het balkitem. mapToItem() is niet
    // reactief, dus dit gebeurt bij open() en bij een wijziging van het anker.
    function reposition() {
        if (!root.hasAnchor)
            return;

        const point = root.anchorItem.mapToItem(null, 0, 0);
        const width = root.implicitWidth;
        const maxLeft = root.screen
            ? root.screen.width - width - root.edgeMargin
            : point.x;

        let left = Math.round(point.x + root.anchorItem.width / 2 - width / 2);
        left = Math.max(root.edgeMargin, Math.min(left, Math.max(root.edgeMargin, maxLeft)));

        root.anchorLeft = left;
        root.anchorTop = Math.round(point.y + root.anchorItem.height + root.anchorGap);
    }

    onAnchorItemChanged: {
        if (visible)
            root.reposition();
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
            root.reposition();

            if (root.exclusiveGroup) {
                const current = root.exclusiveGroup.currentPopup;
                if (current && current !== root)
                    current.close();
                root.exclusiveGroup.currentPopup = root;
            }

            Qt.callLater(function() {
                contentScope.forceActiveFocus();
            });
        } else if (root.exclusiveGroup && root.exclusiveGroup.currentPopup === root) {
            root.exclusiveGroup.currentPopup = null;
        }
    }

    function open(item) {
        if (item !== undefined && item !== null)
            anchorItem = item;
        root.reposition();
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
