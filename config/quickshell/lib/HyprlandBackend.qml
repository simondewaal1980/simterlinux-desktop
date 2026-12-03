// Hyprland-werkbladen via Quickshell.Hyprland (stap 3).
//
// Dit is het enige bestand met een Hyprland-import. shell.qml laadt het
// alleen als Hyprland daadwerkelijk draait, zodat de X11-sessies nooit een
// Wayland-module importeren.

import QtQuick
import Quickshell.Hyprland

WorkspaceBackend {
    id: root

    name: "hyprland"
    count: 10

    function refresh() {
        const next = [];
        for (let i = 0; i < root.count; ++i)
            next.push({ occupied: false, urgent: false });

        const workspaces = Hyprland.workspaces.values || [];
        for (let i = 0; i < workspaces.length; ++i) {
            const workspace = workspaces[i];
            const id = Number(workspace.id);
            if (id >= 1 && id <= root.count) {
                next[id - 1].occupied = true;
                next[id - 1].urgent = !!workspace.urgent;
            }
        }

        let active = 0;
        const focused = Hyprland.focusedWorkspace;
        if (focused) {
            const id = Number(focused.id);
            if (id >= 1 && id <= root.count)
                active = id - 1;
        }

        root.states = next;
        root.active = active;
        root.changed();
    }

    function activate(index) {
        root.active = index;
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + (index + 1) + " })");
    }

    Connections {
        target: Hyprland

        function onFocusedWorkspaceChanged() {
            root.refresh();
        }

        function onRawEvent(event) {
            const name = event ? String(event.name) : "";
            if (name === "workspace"
                    || name === "createworkspace"
                    || name === "destroyworkspace"
                    || name === "moveworkspace"
                    || name === "renameworkspace"
                    || name === "urgent")
                root.refresh();
        }
    }

    Connections {
        target: Hyprland.workspaces

        function onValuesChanged() {
            root.refresh();
        }
    }

    Component.onCompleted: root.refresh()
}
