// Gemeenschappelijk contract voor de werkblad-backends (stap 3).
//
// Workspaces.qml kent alleen deze eigenschappen en functies. De concrete
// implementaties zijn BspwmBackend.qml en HyprlandBackend.qml. Zonder WM
// (testmodus onder LXQt) gebruikt Workspaces.qml zijn eigen statische
// terugval, zodat er nooit een backend geladen hoeft te worden.
//
//   name      "bspwm" of "hyprland"
//   count     aantal werkbladen (10)
//   active    0-gebaseerde index van het actieve werkblad
//   states    [{ occupied: bool, urgent: bool }, ...]
//
//   activate(index) / next() / prev()
//
// De schakelfunctie heet bewust geen focus(): Item heeft al een focus-
// eigenschap, waardoor een functie met die naam niet aanroepbaar is.

import QtQuick

Item {
    id: root

    property string name: ""
    property int count: 10
    property int active: 0
    property var states: []

    signal changed()

    function activate(index) {
        // Wordt door de concrete backend overschreven.
    }

    function next() {
        if (root.count <= 0)
            return;
        root.activate((root.active + 1) % root.count);
    }

    function prev() {
        if (root.count <= 0)
            return;
        root.activate((root.active + root.count - 1) % root.count);
    }

    function stateAt(index) {
        if (root.states && index >= 0 && index < root.states.length)
            return root.states[index];
        return ({ occupied: false, urgent: false });
    }
}
