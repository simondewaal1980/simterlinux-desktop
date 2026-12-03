// Sneltoetseneditor voor de Quickshell-balk.
//
// Toont één overzicht voor BSPWM, Hyprland en LXQt. De beheerliste staat in
// ~/.config/simterlinux/keybinds.json; scripts/simter-keybinds schrijft de
// generated configs en herlaadt de draaiende windowmanager. LXQt-systeem-
// sneltoetsen worden alleen getoond; eigen LXQt-sneltoetsen worden door het
// script aan LXQt toegevoegd.

import QtQuick
import Quickshell
import Quickshell.Io
import "lib" as Lib

Column {
    id: root

    property string scriptPath: ""
    property var shortcuts: []
    property string filter: "all"
    property var draft: null
    property string status: ""
    property string error: ""
    property bool busy: false
    property bool active: true

    property bool resetArmed: false
    property bool loading: false

    onActiveChanged: {
        if (!active && root.draft !== null && !root.busy)
            root.cancelDraft();
    }

    readonly property var targetOrder: ["bspwm", "hyprland", "lxqt"]
    readonly property var targetShort: ({ bspwm: "B", hyprland: "H", lxqt: "L" })
    readonly property var targetLabels: ({ bspwm: "BSPWM", hyprland: "Hyprland", lxqt: "LXQt" })

    spacing: 12

    // ------------------------------------------------------------- hulpjes

    function comboText(item) {
        if (!item)
            return "";
        if (typeof item.display === "string" && item.display.length > 0)
            return item.display;
        const labels = { super: "Super", shift: "Shift", ctrl: "Ctrl", alt: "Alt" };
        const parts = [];
        const mods = Array.isArray(item.mods) ? item.mods : [];
        for (let i = 0; i < mods.length; ++i)
            parts.push(labels[mods[i]] || mods[i]);
        const keyLabels = {
            mouse_down: "Scroll omlaag",
            mouse_up: "Scroll omhoog",
            "mouse:272": "Muis links",
            "mouse:273": "Muis rechts",
            grave: "`",
            Page_Up: "Page Up",
            Page_Down: "Page Down"
        };
        const key = String(item.key || "").trim();
        const keyText = keyLabels[key]
            || (key.indexOf("button") === 0 ? "Muis " + key.substring(6) : key);
        parts.push(key.length > 0 ? keyText : "…");
        return parts.join(" + ");
    }

    function matches(item) {
        const targets = Array.isArray(item.targets) ? item.targets : [];
        return root.filter === "all" || targets.indexOf(root.filter) !== -1;
    }

    function groups() {
        const result = [];
        const index = {};
        const list = Array.isArray(root.shortcuts) ? root.shortcuts : [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (!root.matches(item))
                continue;
            const category = String(item.category || "Overig");
            if (index[category] === undefined) {
                const group = { name: category, items: [] };
                index[category] = group;
                result.push(group);
            }
            index[category].items.push(item);
        }
        return result;
    }

    function countFor(target) {
        const list = Array.isArray(root.shortcuts) ? root.shortcuts : [];
        let count = 0;
        for (let i = 0; i < list.length; ++i) {
            const targets = Array.isArray(list[i].targets) ? list[i].targets : [];
            if (target === "all" || targets.indexOf(target) !== -1)
                ++count;
        }
        return count;
    }

    function copyItem(item) {
        return {
            id: item.id,
            label: item.label,
            category: item.category,
            mods: Array.isArray(item.mods) ? item.mods.slice() : [],
            key: item.key,
            action: item.action,
            command: item.command || "",
            targets: Array.isArray(item.targets) ? item.targets.slice() : [],
            enabled: item.enabled !== false,
            builtin: item.builtin === true,
            custom: item.custom === true,
            native: false,
            arg: item.arg,
            description: item.description || ""
        };
    }

    function managedItems() {
        const list = Array.isArray(root.shortcuts) ? root.shortcuts : [];
        const result = [];
        for (let i = 0; i < list.length; ++i) {
            const item = list[i];
            if (item.native === true)
                continue;
            result.push({
                id: item.id,
                label: item.label,
                category: item.category,
                mods: Array.isArray(item.mods) ? item.mods.slice() : [],
                key: item.key,
                action: item.action,
                command: item.command || "",
                targets: Array.isArray(item.targets) ? item.targets.slice() : [],
                enabled: item.enabled !== false,
                builtin: item.builtin === true,
                custom: item.custom === true,
                arg: item.arg
            });
        }
        return result;
    }

    function setDraft(name, value) {
        if (!root.draft)
            return;
        const next = Object.assign({}, root.draft);
        next[name] = value;
        root.draft = next;
    }

    function toggleMod(mod) {
        if (!root.draft)
            return;
        const mods = Array.isArray(root.draft.mods) ? root.draft.mods.slice() : [];
        const index = mods.indexOf(mod);
        if (index === -1)
            mods.push(mod);
        else
            mods.splice(index, 1);
        root.setDraft("mods", mods);
    }

    function toggleTarget(target) {
        if (!root.draft)
            return;
        const targets = Array.isArray(root.draft.targets) ? root.draft.targets.slice() : [];
        const index = targets.indexOf(target);
        if (index === -1)
            targets.push(target);
        else
            targets.splice(index, 1);
        root.setDraft("targets", targets);
    }

    function isExisting(id) {
        const list = Array.isArray(root.shortcuts) ? root.shortcuts : [];
        for (let i = 0; i < list.length; ++i) {
            if (list[i].id === id && list[i].native !== true)
                return true;
        }
        return false;
    }

    function startAdd() {
        if (root.busy || root.scriptPath.length === 0)
            return;
        let targets = ["bspwm", "hyprland"];
        if (root.filter === "bspwm" || root.filter === "hyprland" || root.filter === "lxqt")
            targets = [root.filter];
        root.draft = {
            id: "custom-" + Date.now(),
            label: "",
            category: "Eigen sneltoetsen",
            mods: ["super"],
            key: "",
            action: "exec",
            command: "",
            targets: targets,
            enabled: true,
            builtin: false,
            custom: true,
            native: false
        };
        root.error = "";
        root.status = "Nieuwe sneltoets invullen";
    }

    function startEdit(item) {
        if (!item || item.native === true || root.busy)
            return;
        root.draft = root.copyItem(item);
        root.error = "";
        root.status = "Sneltoets aanpassen";
    }

    function cancelDraft() {
        if (root.busy)
            return;
        root.draft = null;
        root.error = "";
        root.status = "";
    }

    function draftProblem() {
        if (!root.draft)
            return "";
        if (String(root.draft.label || "").trim().length === 0)
            return "Geef de sneltoets een naam.";
        if (String(root.draft.key || "").trim().length === 0)
            return "Vul een toets in, bijvoorbeeld Return of T.";
        if (root.draft.action === "exec"
                && String(root.draft.command || "").trim().length === 0)
            return "Vul een opdracht in.";
        if (!Array.isArray(root.draft.targets) || root.draft.targets.length === 0)
            return "Kies minstens één desktop.";
        return "";
    }

    function applyPayload(text, fallbackStatus) {
        try {
            const data = JSON.parse(text);
            if (Array.isArray(data.shortcuts))
                root.shortcuts = data.shortcuts;
            root.status = typeof data.status === "string" && data.status.length > 0
                ? data.status
                : fallbackStatus;
            root.error = "";
            return true;
        } catch (e) {
            root.error = "Het antwoord van simter-keybinds is niet leesbaar.";
            return false;
        }
    }

    function persist(list, message) {
        if (root.scriptPath.length === 0) {
            root.error = "simter-keybinds is niet gevonden. Draai ./install.sh.";
            return;
        }
        if (root.busy)
            return;
        root.busy = true;
        root.error = "";
        root.status = message;
        saveProc.command = [
            root.scriptPath, "--save",
            JSON.stringify({ version: 1, shortcuts: list })
        ];
        saveProc.running = true;
    }

    function saveDraft() {
        if (!root.draft)
            return;
        const problem = root.draftProblem();
        if (problem.length > 0) {
            root.error = problem;
            return;
        }
        const item = root.copyItem(root.draft);
        const list = root.managedItems();
        let found = false;
        for (let i = 0; i < list.length; ++i) {
            if (list[i].id === item.id) {
                list[i] = item;
                found = true;
                break;
            }
        }
        if (!found)
            list.push(item);
        root.persist(list, item.builtin ? "Sneltoets aanpassen…" : "Sneltoets toevoegen…");
    }

    function removeDraft() {
        if (!root.draft || root.busy)
            return;
        const id = root.draft.id;
        const list = root.managedItems().filter(item => item.id !== id);
        root.persist(list, "Sneltoets verwijderen…");
    }

    function toggleEnabled(item) {
        if (!item || item.native === true || root.busy)
            return;
        const list = root.managedItems();
        for (let i = 0; i < list.length; ++i) {
            if (list[i].id === item.id) {
                list[i].enabled = item.enabled !== true;
                break;
            }
        }
        root.persist(list, item.enabled ? "Sneltoets uitschakelen…" : "Sneltoets inschakelen…");
    }

    function requestReset() {
        if (root.busy)
            return;
        if (!root.resetArmed) {
            root.resetArmed = true;
            root.status = "Klik nogmaals op Herstel om de standaardwaarden terug te zetten.";
            resetTimer.restart();
            return;
        }
        root.resetArmed = false;
        root.busy = true;
        root.error = "";
        root.status = "Standaardwaarden herstellen…";
        resetProc.command = [root.scriptPath, "--reset"];
        resetProc.running = true;
    }

    function loadShortcuts() {
        if (root.scriptPath.length === 0 || loadProc.running || saveProc.running)
            return;
        root.busy = true;
        root.loading = true;
        loadProc.command = [root.scriptPath, "--json"];
        loadProc.running = true;
    }

    function openLxqtEditor() {
        if (lxqtEditorProc.running)
            return;
        root.error = "";
        root.status = "LXQt-sneltoetseneditor openen…";
        lxqtEditorProc.running = true;
    }

    // ---------------------------------------------------------- bouwstenen

    component ToggleSwitch: Item {
        id: toggle
        property bool checked: false
        signal toggled()

        implicitWidth: 34
        implicitHeight: 20

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: toggle.checked ? Lib.Theme.accent : Lib.Theme.surfaceAlt
            border.width: 1
            border.color: toggle.checked
                ? Lib.Theme.alpha(Lib.Theme.accent, 0.85)
                : Lib.Theme.border

            Behavior on color { ColorAnimation { duration: 120 } }
        }

        Rectangle {
            width: 14
            height: 14
            radius: 7
            x: toggle.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            color: toggle.checked ? Lib.Theme.onAccent : Lib.Theme.textMuted

            Behavior on x { NumberAnimation { duration: 120 } }
        }

        TapHandler {
            onTapped: toggle.toggled()
        }
    }

    component SmallButton: Rectangle {
        id: action

        property string label: ""
        property string icon: ""
        property bool active: false
        property bool available: true
        signal clicked()

        implicitWidth: labelText.implicitWidth + (action.icon.length > 0 ? 34 : 20)
        implicitHeight: 28
        radius: 6
        opacity: action.available ? 1 : 0.45
        color: action.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.20)
            : (actionArea.containsMouse && action.available
                ? Lib.Theme.alpha(Lib.Theme.text, 0.10)
                : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85))
        border.width: 1
        border.color: action.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.55)
            : Lib.Theme.border

        Row {
            anchors.centerIn: parent
            spacing: 5

            Image {
                width: 14
                height: 14
                anchors.verticalCenter: parent.verticalCenter
                fillMode: Image.PreserveAspectFit
                visible: action.icon.length > 0
                source: action.icon.length > 0
                    ? Quickshell.iconPath(action.icon, action.icon)
                    : ""
            }

            Text {
                id: labelText
                anchors.verticalCenter: parent.verticalCenter
                text: action.label
                color: action.active ? Lib.Theme.text : Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSizeSmall
            }
        }

        MouseArea {
            id: actionArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: action.available
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }

    component Chip: Rectangle {
        id: chip

        property string label: ""
        property bool active: false
        property bool available: true
        signal clicked()

        implicitWidth: chipText.implicitWidth + 18
        implicitHeight: 25
        radius: height / 2
        opacity: chip.available ? 1 : 0.4
        color: chip.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.22)
            : (chipArea.containsMouse && chip.available
                ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.70))
        border.width: 1
        border.color: chip.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.55)
            : Lib.Theme.border

        Text {
            id: chipText
            anchors.centerIn: parent
            text: chip.label
            color: chip.active ? Lib.Theme.text : Lib.Theme.textMuted
            font.pixelSize: Lib.Theme.fontSizeSmall
        }

        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            enabled: chip.available
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.clicked()
        }
    }

    component KeyPill: Rectangle {
        id: pill

        property string label: ""

        implicitWidth: Math.min(172, keyText.implicitWidth + 18)
        implicitHeight: 24
        radius: 6
        color: Lib.Theme.alpha(Lib.Theme.background, 0.55)
        border.width: 1
        border.color: Lib.Theme.alpha(Lib.Theme.border, 0.95)

        Text {
            id: keyText
            anchors.centerIn: parent
            width: parent.width - 14
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: pill.label
            color: Lib.Theme.text
            font.pixelSize: Lib.Theme.fontSizeSmall
            font.family: "Hack"
        }
    }

    component TargetBadge: Rectangle {
        id: badge

        property string text: ""
        property color tint: Lib.Theme.accent

        width: 18
        height: 16
        radius: 4
        color: Lib.Theme.alpha(badge.tint, 0.22)
        border.width: 1
        border.color: Lib.Theme.alpha(badge.tint, 0.55)

        Text {
            anchors.centerIn: parent
            text: badge.text
            color: badge.tint
            font.pixelSize: 8
            font.bold: true
        }
    }

    component Field: Column {
        id: field

        property string label: ""
        property string value: ""
        property string placeholder: ""
        signal edited(string value)

        function focusInput() {
            input.forceActiveFocus();
        }

        spacing: 4

        Text {
            text: field.label
            color: Lib.Theme.textMuted
            font.pixelSize: 9
        }

        Rectangle {
            width: parent.width
            height: 30
            radius: 6
            color: Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85)
            border.width: 1
            border.color: input.activeFocus
                ? Lib.Theme.alpha(Lib.Theme.accent, 0.75)
                : Lib.Theme.border

            Text {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: Text.AlignVCenter
                visible: input.text.length === 0 && !input.activeFocus
                text: field.placeholder
                elide: Text.ElideRight
                color: Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSizeSmall
            }

            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                text: field.value
                color: Lib.Theme.text
                font.pixelSize: Lib.Theme.fontSizeSmall
                selectByMouse: true
                clip: true
                inputMethodHints: Qt.ImhNoPredictiveText

                onTextEdited: field.edited(input.text)
                onAccepted: field.edited(input.text)

                Keys.onEscapePressed: {
                    input.text = field.value;
                    input.focus = false;
                }
            }
        }
    }

    // -------------------------------------------------------------- koptekst

    Item {
        width: parent.width
        height: Math.max(titleColumn.implicitHeight, headerButtons.height)

        Column {
            id: titleColumn
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                text: "Sneltoetsen"
                color: Lib.Theme.text
                font.pixelSize: 16
                font.bold: true
            }

            Text {
                width: root.width - headerButtons.width - 12
                text: root.busy
                    ? "Bezig…"
                    : (root.countFor("all") + " sneltoetsen · BSPWM, Hyprland en LXQt")
                elide: Text.ElideRight
                color: Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSizeSmall
            }
        }

        Row {
            id: headerButtons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            SmallButton {
                icon: "view-refresh"
                label: "Vernieuwen"
                available: !root.busy && root.scriptPath.length > 0
                onClicked: root.loadShortcuts()
            }

            SmallButton {
                icon: "list-add"
                label: "Toevoegen"
                active: root.draft !== null && root.draft.builtin === false
                available: !root.busy && root.scriptPath.length > 0
                onClicked: root.startAdd()
            }

            SmallButton {
                icon: "edit-undo"
                label: root.resetArmed ? "Zeker weten?" : "Herstel"
                active: root.resetArmed
                available: !root.busy && root.scriptPath.length > 0
                onClicked: root.requestReset()
            }
        }
    }

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        visible: root.error.length > 0 || root.status.length > 0
        text: root.error.length > 0 ? root.error : root.status
        color: root.error.length > 0 ? Lib.Theme.warning : Lib.Theme.textMuted
        font.pixelSize: Lib.Theme.fontSizeSmall
    }

    // ------------------------------------------------------------- filteren

    Row {
        width: parent.width
        spacing: 5

        Repeater {
            model: [
                { key: "all", label: "Alles" },
                { key: "bspwm", label: "BSPWM" },
                { key: "hyprland", label: "Hyprland" },
                { key: "lxqt", label: "LXQt" }
            ]

            Chip {
                label: modelData.label + " " + root.countFor(modelData.key)
                active: root.filter === modelData.key
                available: !root.busy
                onClicked: root.filter = modelData.key
            }
        }
    }

    // ---------------------------------------------------------------- formulier

    // Op X11 is de balk-popup een dock en krijgt die geen toetsenbordfocus.
    // Het bewerkformulier opent daarom als een gewoon, focusbaar venster.
    FloatingWindow {
        id: editorWindow
        visible: root.draft !== null
        implicitWidth: 560
        implicitHeight: 560
        title: "Simterlinux-sneltoets"
        color: Lib.Theme.background

        onVisibleChanged: {
            if (visible)
                Qt.callLater(function() { nameField.focusInput(); });
        }

        onClosed: {
            if (root.draft !== null)
                root.draft = null;
        }

        Shortcut {
            sequences: ["Escape"]
            onActivated: root.cancelDraft()
        }

        Rectangle {
            anchors.fill: parent
            color: Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.98)
            border.width: 1
            border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.35)
        }

        Column {
            id: draftColumn
            x: 18
            y: 18
            width: parent.width - 36
            spacing: 10

            Row {
                width: parent.width
                spacing: 8

                Text {
                    width: parent.width - closeDraft.width - 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.draft && root.draft.builtin
                        ? "Sneltoets aanpassen"
                        : (root.draft && root.isExisting(root.draft.id)
                            ? "Eigen sneltoets aanpassen"
                            : "Nieuwe eigen sneltoets")
                    color: Lib.Theme.text
                    font.pixelSize: 13
                    font.bold: true
                }

                SmallButton {
                    id: closeDraft
                    label: "Sluiten"
                    available: !root.busy
                    onClicked: root.cancelDraft()
                }
            }

            Text {
                width: parent.width
                visible: root.error.length > 0
                wrapMode: Text.WordWrap
                text: root.error
                color: Lib.Theme.warning
                font.pixelSize: Lib.Theme.fontSizeSmall
            }

            Field {
                id: nameField
                width: parent.width
                label: "Naam"
                value: root.draft ? String(root.draft.label || "") : ""
                placeholder: "bijv. Terminal of Mijn programma"
                onEdited: function(value) { root.setDraft("label", value); }
            }

            Column {
                width: parent.width
                spacing: 5

                Text {
                    text: "Modifiers"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 9
                }

                Row {
                    spacing: 6

                    Repeater {
                        model: [
                            { key: "super", label: "Super" },
                            { key: "shift", label: "Shift" },
                            { key: "ctrl", label: "Ctrl" },
                            { key: "alt", label: "Alt" }
                        ]

                        Chip {
                            label: modelData.label
                            active: root.draft
                                && Array.isArray(root.draft.mods)
                                && root.draft.mods.indexOf(modelData.key) !== -1
                            available: root.draft !== null && !root.busy
                            onClicked: root.toggleMod(modelData.key)
                        }
                    }
                }
            }

            Row {
                width: parent.width
                spacing: 10

                Field {
                    width: parent.width - preview.width - 10
                    label: "Toets"
                    value: root.draft ? String(root.draft.key || "") : ""
                    placeholder: "bijv. Return, T, Left, Print of F5"
                    onEdited: function(value) { root.setDraft("key", value); }
                }

                Column {
                    id: preview
                    width: 172
                    spacing: 4

                    Text {
                        text: "Voorbeeld"
                        color: Lib.Theme.textMuted
                        font.pixelSize: 9
                    }

                    KeyPill {
                        width: preview.width
                        label: root.comboText(root.draft)
                    }
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: "Toetsen: Return, Space, Tab, Escape, Left/Right/Up/Down, Print, "
                    + "F1–F24, grave, letters en cijfers. Muis: button4/button5 of mouse:272/mouse:273."
                color: Lib.Theme.textMuted
                font.pixelSize: 9
            }

            Field {
                width: parent.width
                visible: root.draft !== null && root.draft.action === "exec"
                label: "Opdracht"
                value: root.draft ? String(root.draft.command || "") : ""
                placeholder: "bijv. kitty of firefox"
                onEdited: function(value) { root.setDraft("command", value); }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                visible: root.draft !== null && root.draft.action !== "exec"
                text: "Actie: " + (root.draft ? String(root.draft.description || root.draft.action || "") : "")
                color: Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSizeSmall
            }

            Item {
                width: parent.width
                height: 28
                visible: root.draft !== null && root.draft.builtin !== true

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Desktops"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 9
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Chip {
                        label: "BSPWM"
                        active: root.draft
                            && Array.isArray(root.draft.targets)
                            && root.draft.targets.indexOf("bspwm") !== -1
                        available: root.draft !== null && !root.busy
                        onClicked: root.toggleTarget("bspwm")
                    }

                    Chip {
                        label: "Hyprland"
                        active: root.draft
                            && Array.isArray(root.draft.targets)
                            && root.draft.targets.indexOf("hyprland") !== -1
                        available: root.draft !== null && !root.busy
                        onClicked: root.toggleTarget("hyprland")
                    }

                    Chip {
                        label: "LXQt"
                        active: root.draft
                            && Array.isArray(root.draft.targets)
                            && root.draft.targets.indexOf("lxqt") !== -1
                        available: root.draft !== null && !root.busy
                        onClicked: root.toggleTarget("lxqt")
                    }
                }
            }

            Text {
                width: parent.width
                wrapMode: Text.WordWrap
                visible: root.draft !== null && root.draft.builtin === true
                text: "Deze sneltoets hoort bij " + (root.draft
                    ? (root.draft.targets || []).map(target => root.targetLabels[target] || target).join(" + ")
                    : "") + ". De actie zelf blijft ongewijzigd."
                color: Lib.Theme.textMuted
                font.pixelSize: 9
            }

            Row {
                width: parent.width
                spacing: 8

                SmallButton {
                    label: root.draft && root.isExisting(root.draft.id)
                        ? "Opslaan"
                        : "Toevoegen"
                    icon: "document-save"
                    active: true
                    available: !root.busy
                    onClicked: root.saveDraft()
                }

                SmallButton {
                    label: "Annuleren"
                    available: !root.busy
                    onClicked: root.cancelDraft()
                }

                SmallButton {
                    label: "Verwijderen"
                    icon: "edit-delete"
                    visible: root.draft !== null && root.draft.builtin !== true
                        && root.isExisting(root.draft.id)
                    available: !root.busy
                    onClicked: root.removeDraft()
                }
            }
        }
    }

    // ----------------------------------------------------------- lijst

    Repeater {
        model: root.groups()

        Column {
            id: group
            width: root.width
            spacing: 4

            property var groupData: modelData

            Item {
                width: parent.width
                height: 24

                Text {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    text: group.groupData.name
                    color: Lib.Theme.textMuted
                    font.pixelSize: 10
                    font.bold: true
                }

                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: group.groupData.items.length
                    color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.65)
                    font.pixelSize: 9
                }
            }

            Repeater {
                model: group.groupData.items

                Rectangle {
                    id: row
                    width: group.width
                    height: 44
                    radius: 7
                    color: rowArea.containsMouse && entry.native !== true
                        ? Lib.Theme.alpha(Lib.Theme.text, 0.055)
                        : "transparent"
                    opacity: entry.enabled === false ? 0.6 : 1

                    property var entry: modelData

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton
                        cursorShape: entry.native === true
                            ? Qt.ArrowCursor
                            : Qt.PointingHandCursor
                        onClicked: root.startEdit(entry)
                    }

                    ToggleSwitch {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.native !== true
                        checked: entry.enabled !== false
                        enabled: !root.busy
                        onToggled: root.toggleEnabled(entry)
                    }

                    Text {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        visible: entry.native === true
                        text: "SYS"
                        color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.8)
                        font.pixelSize: 8
                        font.bold: true
                    }

                    Column {
                        id: rowText
                        x: entry.native === true ? 38 : 48
                        width: parent.width - x - badges.width - keyPill.width - 70
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: entry.label
                            elide: Text.ElideRight
                            color: Lib.Theme.text
                            font.pixelSize: Lib.Theme.fontSize
                        }

                        Text {
                            width: parent.width
                            text: entry.native === true
                                ? (entry.description || "LXQt-systeemsneltoets")
                                : (entry.description || entry.command || "")
                            elide: Text.ElideRight
                            color: Lib.Theme.textMuted
                            font.pixelSize: 9
                        }
                    }

                    Row {
                        id: badges
                        anchors.right: keyPill.left
                        anchors.rightMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Repeater {
                            model: root.targetOrder

                            TargetBadge {
                                visible: Array.isArray(entry.targets)
                                    && entry.targets.indexOf(modelData) !== -1
                                text: root.targetShort[modelData] || "?"
                                tint: modelData === "bspwm"
                                    ? Lib.Theme.accentMuted
                                    : (modelData === "hyprland"
                                        ? Lib.Theme.success
                                        : Lib.Theme.warning)
                            }
                        }
                    }

                    KeyPill {
                        id: keyPill
                        anchors.right: editButton.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        label: root.comboText(entry)
                    }

                    Item {
                        id: editButton
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 24
                        visible: entry.native !== true

                        Text {
                            anchors.centerIn: parent
                            text: "✎"
                            color: rowArea.containsMouse ? Lib.Theme.accent : Lib.Theme.textMuted
                            font.pixelSize: 13
                        }
                    }
                }
            }
        }
    }

    Text {
        width: parent.width
        visible: root.groups().length === 0 && !root.busy
        wrapMode: Text.WordWrap
        text: root.shortcuts.length === 0
            ? "Geen sneltoetsen geladen. Controleer of simter-keybinds bestaat."
            : "Geen sneltoetsen gevonden voor deze filter."
        color: Lib.Theme.textMuted
        font.pixelSize: Lib.Theme.fontSizeSmall
    }

    Row {
        width: parent.width
        spacing: 9

        SmallButton {
            label: "LXQt-editor openen"
            icon: "configure-shortcuts"
            available: !root.busy
            onClicked: root.openLxqtEditor()
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 190
            wrapMode: Text.WordWrap
            text: "De LXQt-systeemsneltoetsen beheert LXQt zelf; hier open je de "
                + "oorspronkelijke editor."
            color: Lib.Theme.textMuted
            font.pixelSize: 9
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Lib.Theme.border
    }

    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        text: "B = BSPWM · H = Hyprland · L = LXQt. Wijzigingen worden direct "
            + "opgeslagen in keybinds.json en naar generated/ geschreven. "
            + "LXQt-systeemsneltoetsen (SYS) beheert LXQt zelf; eigen LXQt-"
            + "sneltoetsen worden via de LXQt-config toegevoegd."
        color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.8)
        font.pixelSize: 9
    }

    // ------------------------------------------------------------ processen

    Process {
        id: resolveProc
        command: ["sh", "-c", 'for p in "${SIMTER_KEYBINDS:-}" "$HOME/.local/bin/simter-keybinds" "$HOME/projecten/Simterlinux/scripts/simter-keybinds" "$HOME/.config/simterlinux/scripts/simter-keybinds" "/usr/local/bin/simter-keybinds"; do [ -n "$p" ] && [ -x "$p" ] && { printf "%s\\n" "$p"; exit 0; }; done']

        stdout: StdioCollector {
            id: resolveOut
            waitForEnd: true
            onStreamFinished: {
                root.scriptPath = resolveOut.text.trim();
                if (root.scriptPath.length > 0) {
                    root.loadShortcuts();
                } else {
                    root.error = "simter-keybinds is niet gevonden. Draai ./install.sh.";
                }
            }
        }
    }

    Process {
        id: loadProc
        command: []

        stdout: StdioCollector {
            id: loadOut
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: loadErr
            waitForEnd: true
        }

        onExited: function(code) {
            root.busy = false;
            root.loading = false;
            if (code === 0) {
                root.applyPayload(loadOut.text, "Sneltoetsen geladen");
            } else {
                const message = loadErr.text.trim();
                root.error = message.length > 0
                    ? message
                    : "Sneltoetsen laden mislukt.";
            }
        }
    }

    Process {
        id: saveProc
        command: []

        stdout: StdioCollector {
            id: saveOut
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: saveErr
            waitForEnd: true
        }

        onExited: function(code) {
            root.busy = false;
            if (code === 0) {
                if (root.applyPayload(saveOut.text, "Sneltoetsen opgeslagen"))
                    root.draft = null;
            } else {
                const message = saveErr.text.trim();
                root.error = message.length > 0
                    ? message
                    : "Sneltoetsen opslaan mislukt.";
            }
        }
    }

    Process {
        id: resetProc
        command: []

        stdout: StdioCollector {
            id: resetOut
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: resetErr
            waitForEnd: true
        }

        onExited: function(code) {
            root.busy = false;
            if (code === 0) {
                if (root.applyPayload(resetOut.text, "Standaardwaarden hersteld"))
                    root.draft = null;
            } else {
                const message = resetErr.text.trim();
                root.error = message.length > 0
                    ? message
                    : "Herstellen mislukt.";
            }
        }
    }

    Process {
        id: lxqtEditorProc
        command: ["lxqt-config-globalkeyshortcuts"]

        onExited: function(code) {
            if (code !== 0)
                root.error = "De LXQt-sneltoetseneditor kon niet worden geopend.";
            else
                root.status = "LXQt-editor gesloten";
        }
    }

    Timer {
        id: resetTimer
        interval: 4000
        onTriggered: root.resetArmed = false
    }

    Component.onCompleted: resolveProc.running = true
}
