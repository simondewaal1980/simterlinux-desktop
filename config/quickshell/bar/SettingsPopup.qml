// Instellingen voor Simterlinux: thema (wallpaper/palet), balk en de
// windowmanagers BSPWM en Hyprland.
//
// De popup schrijft via Config.qml naar ~/.config/simterlinux/settings.json.
// Een wallpaperwissel start daarnaast Palette.qml (palette.json) en
// scripts/set-wallpaper (de echte desktopachtergrond). De balk leest de
// configuratie rechtstreeks, dus hoogte, marge, plaats en widgets veranderen
// meteen.
//
// WM-instellingen worden door scripts/simter-wm-settings uit settings.json
// vertaald naar generated/theme.lua, generated/monitor.lua en theme.sh. Draait
// de betreffende WM, dan past het script de waarden ook live toe met hyprctl
// of bspc; anders gelden ze bij de volgende login.

import QtQuick
import Quickshell
import Quickshell.Io
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null

    readonly property string scriptPath: root.resolvedScript
    property string resolvedScript: ""
    property var wallpapers: []
    property int activeTab: 0
    property string status: ""
    property bool loadingWallpapers: false
    property var applyQueue: []

    // WM-configuratie: het script wordt één keer opgezocht en daarna bij
    // iedere instellingenwijziging (gedebounced) opnieuw uitgevoerd.
    readonly property string wmScriptPath: root.wmResolvedScript
    property string wmResolvedScript: ""
    property string wmStatus: ""
    property bool wmBusy: false
    property bool wmQueued: false

    readonly property string currentWallpaper: {
        const configured = String(Lib.Config.wallpaper || "");
        return configured.length > 0 ? configured : String(Lib.Palette.effectiveWallpaper || "");
    }

    readonly property var accentChoices: [
        "#3c8ce6", "#4caf7d", "#e05a5a", "#e0a83c", "#a06ee0", "#e07a3c"
    ]

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    visible: Lib.Config.bar.widgets.settings

    onVisibleChanged: {
        if (!visible)
            popup.close();
    }

    // ------------------------------------------------------------- hulpjes

    function imageUrl(path) {
        return "file://" + encodeURI(String(path))
            .replace(/#/g, "%23")
            .replace(/\?/g, "%3F");
    }

    function shortName(path) {
        let name = String(path)
            .replace(/\/contents\/images\/.*$/, "")
            .replace(/\/wallpaper.*$/, "")
            .replace(/\/+$/, "");
        const parts = name.split("/");
        name = parts.length > 0 ? parts[parts.length - 1] : name;
        name = name.replace(/-theme$/, "").replace(/_wallpaper$/, "");
        name = name.replace(/\.[^.]+$/, "");
        return name.length > 0 ? name : String(path);
    }

    function isSelected(path) {
        return String(path) === root.currentWallpaper;
    }

    function browseStart() {
        const path = root.currentWallpaper;
        const slash = path.lastIndexOf("/");
        return slash > 0 ? path.substring(0, slash + 1) : "/usr/share/wallpapers/";
    }

    function selectWallpaper(path) {
        const clean = String(path || "").trim();
        if (clean.length === 0)
            return;

        root.status = "Wallpaper toepassen…";
        Lib.Palette.applyWallpaper(clean);

        root.ensureInList(clean);

        if (root.scriptPath.length === 0) {
            root.status = "Wallpaper opgeslagen; script niet gevonden";
            return;
        }

        root.applyQueue = root.applyQueue.concat([clean]);
        root.pumpApply();

        // Een handmatige keuze geeft de rotatie weer een volle interval.
        if (rotateTimer.running)
            rotateTimer.restart();
    }

    function rotateWallpaper() {
        const list = root.wallpapers;
        if (list.length < 2) {
            root.status = "Minimaal twee wallpapers nodig om te wisselen";
            return;
        }

        const current = list.indexOf(root.currentWallpaper);
        root.selectWallpaper(list[(current + 1) % list.length]);
    }

    function pumpApply() {
        if (applyProc.running || root.applyQueue.length === 0)
            return;

        const next = root.applyQueue[0];
        root.applyQueue = root.applyQueue.slice(1);
        applyProc.command = [root.scriptPath, next];
        applyProc.running = true;
    }

    function ensureInList(path) {
        if (root.wallpapers.indexOf(path) !== -1)
            return;
        root.wallpapers = [path].concat(root.wallpapers);
    }

    function loadWallpapers() {
        if (root.scriptPath.length === 0 || listProc.running)
            return;

        root.loadingWallpapers = true;
        listProc.command = [root.scriptPath, "--list"];
        listProc.running = true;
    }

    function browse() {
        if (browseProc.running)
            return;
        browseProc.command = [
            "zenity", "--file-selection",
            "--title=Wallpaper kiezen",
            "--file-filter=Afbeeldingen | *.png *.jpg *.jpeg *.webp *.svg",
            "--filename=" + root.browseStart()
        ];
        browseProc.running = true;
    }

    function togglePopup() {
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    function paletteInfo() {
        const info = JSON.stringify({
            source: Lib.Palette.effectiveWallpaper,
            paletteSource: Lib.Palette.lastSource,
            busy: Lib.Palette.busy,
            error: Lib.Palette.error,
            wallpaper: Lib.Config.wallpaper,
            accent: String(Lib.Theme.accent)
        });
        console.info("Simterlinux instellingen-info: " + info);
        return info;
    }

    // --------------------------------------------------- windowmanagers

    function scheduleWmWrite(delay) {
        wmTimer.interval = (delay === undefined) ? 400 : delay;
        wmTimer.restart();
    }

    function applyWmSettings(verbose) {
        if (root.wmResolvedScript.length === 0) {
            root.wmStatus = "WM-script niet gevonden";
            return;
        }
        if (wmProc.running) {
            root.wmQueued = true;
            return;
        }

        root.wmQueued = false;
        root.wmBusy = true;
        if (verbose === true)
            root.wmStatus = "WM-configuraties schrijven…";

        wmProc.command = [root.wmResolvedScript, "--write"];
        wmProc.running = true;
    }

    function wmStatusText() {
        return root.wmStatus.replace(/\n/g, " · ");
    }

    function wmInfo() {
        const info = JSON.stringify({
            script: root.wmResolvedScript,
            busy: root.wmBusy,
            status: root.wmStatus,
            settings: Lib.Config.settingsPath,
            wm: Lib.Config.wm,
            scaling: Lib.Config.appearance.scaling
        });
        console.info("Simterlinux wm-info: " + info);
        return info;
    }

    // ------------------------------------------------------- inline bouwstenen

    component ToggleSwitch: Item {
        id: toggle
        property bool checked: false
        signal toggled()

        implicitWidth: 38
        implicitHeight: 22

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
            width: 16
            height: 16
            radius: 8
            x: toggle.checked ? parent.width - width - 3 : 3
            anchors.verticalCenter: parent.verticalCenter
            color: toggle.checked ? Lib.Theme.onAccent : Lib.Theme.textMuted

            Behavior on x { NumberAnimation { duration: 120 } }
        }

        TapHandler {
            onTapped: toggle.toggled()
        }
    }

    component SettingSlider: Item {
        id: slider

        property real value: 0
        property real from: 0
        property real to: 1
        signal moved(real value)

        readonly property real fraction: slider.to > slider.from
            ? Math.max(0, Math.min(1, (slider.value - slider.from) / (slider.to - slider.from)))
            : 0

        implicitHeight: 24

        Rectangle {
            id: track
            width: parent.width
            height: 6
            radius: 3
            anchors.verticalCenter: parent.verticalCenter
            color: Lib.Theme.surfaceAlt
        }

        Rectangle {
            width: track.width * slider.fraction
            height: track.height
            radius: track.radius
            anchors.left: track.left
            anchors.verticalCenter: track.verticalCenter
            color: Lib.Theme.accent
        }

        Rectangle {
            width: 14
            height: 14
            radius: 7
            x: Math.max(0, Math.min(track.width - width, track.width * slider.fraction - width / 2))
            anchors.verticalCenter: track.verticalCenter
            color: Lib.Theme.lighten(Lib.Theme.accent, 0.3)
            border.width: 2
            border.color: Lib.Theme.background
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            function emitAt(x) {
                const fraction = Math.max(0, Math.min(1, x / Math.max(1, slider.width)));
                slider.moved(slider.from + fraction * (slider.to - slider.from));
            }

            onPressed: function(mouse) { emitAt(mouse.x); }
            onPositionChanged: function(mouse) {
                if (pressed)
                    emitAt(mouse.x);
            }
        }
    }

    component SliderRow: Item {
        id: row
        property string label: ""
        property real value: 0
        property real from: 0
        property real to: 1
        property string display: ""
        signal moved(real value)

        implicitHeight: 46

        Text {
            anchors.left: parent.left
            anchors.top: parent.top
            text: row.label
            color: Lib.Theme.text
            font.pixelSize: Lib.Theme.fontSize
        }

        Text {
            anchors.right: parent.right
            anchors.top: parent.top
            text: row.display.length > 0 ? row.display : String(Math.round(row.value))
            color: Lib.Theme.textMuted
            font.pixelSize: Lib.Theme.fontSizeSmall
        }

        SettingSlider {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            value: row.value
            from: row.from
            to: row.to
            onMoved: function(value) { row.moved(value); }
        }
    }

    component StringRow: Item {
        id: row

        property string label: ""
        property string value: ""
        property string placeholder: ""
        signal committed(string value)

        implicitHeight: 42

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: row.label
            color: Lib.Theme.text
            font.pixelSize: Lib.Theme.fontSize
        }

        Rectangle {
            id: field
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 200
            height: 28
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
                text: row.placeholder
                color: Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSizeSmall
            }

            TextInput {
                id: input
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                verticalAlignment: TextInput.AlignVCenter
                text: row.value
                color: Lib.Theme.text
                font.pixelSize: Lib.Theme.fontSizeSmall
                selectByMouse: true
                clip: true

                onAccepted: row.commit()
                onEditingFinished: row.commit()

                Keys.onEscapePressed: {
                    input.text = row.value;
                    input.focus = false;
                }
            }
        }

        function commit() {
            const clean = input.text.trim();
            if (clean !== row.value)
                row.committed(clean);
        }
    }

    component WmControls: Column {
        id: controls

        spacing: 12

        SliderRow {
            width: controls.width
            label: "Gaps binnen"
            value: Lib.Config.wm.gapsIn
            from: 0
            to: 40
            display: Math.round(Lib.Config.wm.gapsIn) + " px"
            onMoved: function(value) {
                Lib.Config.set("wm.gapsIn", Math.round(value));
            }
        }

        SliderRow {
            width: controls.width
            label: "Gaps buiten"
            value: Lib.Config.wm.gapsOut
            from: 0
            to: 64
            display: Math.round(Lib.Config.wm.gapsOut) + " px"
            onMoved: function(value) {
                Lib.Config.set("wm.gapsOut", Math.round(value));
            }
        }

        SliderRow {
            width: controls.width
            label: "Randbreedte"
            value: Lib.Config.wm.borderWidth
            from: 0
            to: 12
            display: Math.round(Lib.Config.wm.borderWidth) + " px"
            onMoved: function(value) {
                Lib.Config.set("wm.borderWidth", Math.round(value));
            }
        }

        SliderRow {
            width: controls.width
            label: "Afgeronde hoeken"
            value: Lib.Config.wm.rounding
            from: 0
            to: 24
            display: Math.round(Lib.Config.wm.rounding) + " px"
            onMoved: function(value) {
                Lib.Config.set("wm.rounding", Math.round(value));
            }
        }
    }

    component ActionButton: Rectangle {
        id: action

        property string label: ""
        property string icon: ""
        property bool active: false
        signal clicked()

        implicitWidth: labelText.implicitWidth + 38
        implicitHeight: 30
        radius: 7
        color: action.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.20)
            : (actionArea.containsMouse
                ? Lib.Theme.alpha(Lib.Theme.text, 0.10)
                : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85))
        border.width: 1
        border.color: action.active
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.55)
            : Lib.Theme.border

        Row {
            anchors.centerIn: parent
            spacing: 6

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
            cursorShape: Qt.PointingHandCursor
            onClicked: action.clicked()
        }
    }

    component TabButton: Rectangle {
        id: tab

        property string label: ""
        property string icon: ""
        property bool selected: false
        signal clicked()

        height: 38
        radius: 7
        color: tab.selected
            ? Lib.Theme.alpha(Lib.Theme.accent, 0.20)
            : (tabArea.containsMouse
                ? Lib.Theme.alpha(Lib.Theme.text, 0.07)
                : "transparent")
        border.width: tab.selected ? 1 : 0
        border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.45)

        Row {
            x: 11
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Image {
                width: 16
                height: 16
                anchors.verticalCenter: parent.verticalCenter
                fillMode: Image.PreserveAspectFit
                source: Quickshell.iconPath(tab.icon, tab.icon)
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tab.label
                color: tab.selected ? Lib.Theme.text : Lib.Theme.textMuted
                font.pixelSize: Lib.Theme.fontSize
                font.bold: tab.selected
            }
        }

        MouseArea {
            id: tabArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tab.clicked()
        }
    }

    // ------------------------------------------------------------- balkknop

    Lib.IconButton {
        id: button
        anchors.fill: parent
        icon: "settings"
        tooltip: "Instellingen"
        active: popup.visible
        onClicked: root.togglePopup()
    }

    // ---------------------------------------------------------------- popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 780
        implicitHeight: 640
        padding: 0
        // Het sneltoetsenformulier opent een eigen focusbaar venster. De
        // instellingenpopup mag daarbij niet meteen sluiten.
        closeOnFocusLost: false

        Item {
            anchors.fill: parent

            Rectangle {
                id: header
                width: parent.width
                height: 58
                color: "transparent"

                Rectangle {
                    id: headerIcon
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32
                    height: 32
                    radius: 8
                    color: Lib.Theme.surfaceAlt

                    Image {
                        anchors.centerIn: parent
                        width: 19
                        height: 19
                        fillMode: Image.PreserveAspectFit
                        source: Quickshell.iconPath("settings", "settings")
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    text: "Instellingen"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 30
                    text: "Thema, balk en sneltoetsen · wijzigingen worden direct opgeslagen"
                    color: Lib.Theme.textMuted
                    font.pixelSize: 10
                }

                Rectangle {
                    id: closeBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 26
                    radius: 6
                    color: closeArea.containsMouse
                        ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        color: Lib.Theme.textMuted
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.close()
                    }
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Lib.Theme.border
                }
            }

            Item {
                anchors.top: header.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom

                Rectangle {
                    id: sidebar
                    width: 142
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    color: Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.35)

                    Column {
                        x: 10
                        y: 14
                        width: 122
                        spacing: 6

                        TabButton {
                            width: parent.width
                            label: "Thema"
                            icon: "preferences-desktop-theme"
                            selected: root.activeTab === 0
                            onClicked: root.activeTab = 0
                        }

                        TabButton {
                            width: parent.width
                            label: "Balk"
                            icon: "preferences-desktop"
                            selected: root.activeTab === 1
                            onClicked: root.activeTab = 1
                        }

                        TabButton {
                            width: parent.width
                            label: "Sneltoetsen"
                            icon: "configure-shortcuts"
                            selected: root.activeTab === 2
                            onClicked: root.activeTab = 2
                        }

                        TabButton {
                            width: parent.width
                            label: "BSPWM"
                            icon: "preferences-system-windows"
                            selected: root.activeTab === 3
                            onClicked: root.activeTab = 3
                        }

                        TabButton {
                            width: parent.width
                            label: "Hyprland"
                            icon: "preferences-desktop-display"
                            selected: root.activeTab === 4
                            onClicked: root.activeTab = 4
                        }

                        TabButton {
                            width: parent.width
                            label: "Systeem"
                            icon: "preferences-system"
                            selected: root.activeTab === 5
                            onClicked: root.activeTab = 5
                        }
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 12
                        text: "WM- en sneltoetswijzigingen worden direct opgeslagen en in de generated configs geschreven."
                        wrapMode: Text.WordWrap
                        color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.75)
                        font.pixelSize: 9
                    }
                }

                Item {
                    id: contentArea
                    anchors.left: sidebar.right
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    anchors.topMargin: 14
                    anchors.bottomMargin: 14

                    // -------------------------------------------------- Thema

                    Flickable {
                        id: themeFlick
                        anchors.fill: parent
                        visible: root.activeTab === 0
                        contentWidth: width
                        contentHeight: themeColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: themeColumn
                            width: parent.width
                            spacing: 12

                            Row {
                                id: wallpaperHeader
                                width: parent.width
                                spacing: 10

                                Column {
                                    width: wallpaperHeader.width - browseButton.width - wallpaperHeader.spacing
                                    spacing: 2

                                    Text {
                                        text: "Wallpaper"
                                        color: Lib.Theme.text
                                        font.pixelSize: 16
                                        font.bold: true
                                    }

                                    Text {
                                        id: wallpaperSource
                                        width: parent.width
                                        text: root.currentWallpaper.length > 0
                                            ? root.currentWallpaper
                                            : "Standaardwallpaper"
                                        elide: Text.ElideMiddle
                                        color: Lib.Theme.textMuted
                                        font.pixelSize: 9
                                    }
                                }

                                ActionButton {
                                    id: browseButton
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: "folder-open"
                                    label: "Bladeren…"
                                    onClicked: root.browse()
                                }
                            }

                            Grid {
                                width: parent.width
                                columns: 3
                                rowSpacing: 10
                                columnSpacing: 10

                                Repeater {
                                    model: root.wallpapers

                                    Rectangle {
                                        id: tile
                                        width: 184
                                        height: 108
                                        radius: 8
                                        color: Lib.Theme.surfaceAlt
                                        border.width: root.isSelected(modelData) ? 2 : 1
                                        border.color: root.isSelected(modelData)
                                            ? Lib.Theme.accent
                                            : Lib.Theme.border
                                        clip: true

                                        Image {
                                            anchors.fill: parent
                                            anchors.margins: root.isSelected(modelData) ? 2 : 1
                                            source: root.imageUrl(modelData)
                                            fillMode: Image.PreserveAspectCrop
                                            asynchronous: true
                                            sourceSize: Qt.size(368, 216)
                                        }

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            height: 28
                                            color: Lib.Theme.alpha(Lib.Theme.background, 0.74)

                                            Text {
                                                anchors.left: parent.left
                                                anchors.leftMargin: 7
                                                anchors.right: parent.right
                                                anchors.rightMargin: 7
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: root.shortName(modelData)
                                                elide: Text.ElideRight
                                                color: Lib.Theme.text
                                                font.pixelSize: 9
                                            }
                                        }

                                        Rectangle {
                                            visible: root.isSelected(modelData)
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.margins: 6
                                            width: 20
                                            height: 20
                                            radius: 10
                                            color: Lib.Theme.accent

                                            Text {
                                                anchors.centerIn: parent
                                                text: "✓"
                                                color: Lib.Theme.onAccent
                                                font.pixelSize: 11
                                                font.bold: true
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.selectWallpaper(modelData)
                                        }
                                    }
                                }
                            }

                            Text {
                                visible: root.loadingWallpapers && root.wallpapers.length === 0
                                text: "Wallpapers zoeken…"
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            Text {
                                visible: !root.loadingWallpapers && root.wallpapers.length === 0
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Geen wallpapers gevonden. Gebruik “Bladeren…” om een afbeelding te kiezen."
                                color: Lib.Theme.warning
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            Item {
                                width: parent.width
                                height: 28

                                Row {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 9

                                    Image {
                                        width: 16
                                        height: 16
                                        anchors.verticalCenter: parent.verticalCenter
                                        fillMode: Image.PreserveAspectFit
                                        source: Quickshell.iconPath("media-playlist-repeat", "media-playlist-repeat")
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Automatisch wisselen"
                                        color: Lib.Theme.text
                                        font.pixelSize: Lib.Theme.fontSize
                                    }
                                }

                                ToggleSwitch {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Lib.Config.wallpaperRotation.enabled === true
                                    onToggled: Lib.Config.set("wallpaperRotation.enabled",
                                        !Lib.Config.wallpaperRotation.enabled)
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Wisselt automatisch tussen de wallpapers hierboven. Elke wissel past ook het palet van de balk aan."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            SliderRow {
                                width: parent.width
                                visible: Lib.Config.wallpaperRotation.enabled === true
                                label: "Wisselinterval"
                                value: Lib.Config.wallpaperRotation.minutes
                                from: 1
                                to: 240
                                display: Math.round(Lib.Config.wallpaperRotation.minutes) + " min"
                                onMoved: function(value) {
                                    Lib.Config.set("wallpaperRotation.minutes",
                                        Math.round(value));
                                }
                            }

                            Row {
                                width: parent.width
                                spacing: 9
                                visible: Lib.Config.wallpaperRotation.enabled === true

                                ActionButton {
                                    icon: "media-skip-forward"
                                    label: "Nu wisselen"
                                    onClicked: root.rotateWallpaper()
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 130
                                    elide: Text.ElideRight
                                    text: root.wallpapers.length > 1
                                        ? root.wallpapers.length + " wallpapers in de roulatie"
                                        : "Minimaal twee wallpapers nodig"
                                    color: Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSizeSmall
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Lib.Theme.border
                            }

                            Text {
                                text: "Weergave"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Item {
                                width: parent.width
                                height: 28

                                Row {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 9

                                    Image {
                                        width: 16
                                        height: 16
                                        anchors.verticalCenter: parent.verticalCenter
                                        fillMode: Image.PreserveAspectFit
                                        source: Quickshell.iconPath("preferences-desktop-theme", "preferences-desktop-theme")
                                    }

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Accent uit wallpaper"
                                        color: Lib.Theme.text
                                        font.pixelSize: Lib.Theme.fontSize
                                    }
                                }

                                ToggleSwitch {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Lib.Config.appearance.accentFromWallpaper !== false
                                    onToggled: {
                                        Lib.Config.set("appearance.accentFromWallpaper",
                                            !Lib.Config.appearance.accentFromWallpaper);
                                        Lib.Palette.schedule(0);
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Het accent wordt uit de dominante kleuren van de wallpaper afgeleid. Zet dit uit om het fallbackaccent te gebruiken."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            Item {
                                width: parent.width
                                height: 30

                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Fallbackaccent"
                                    color: Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSize
                                }

                                Row {
                                    id: accents
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8

                                    Repeater {
                                        model: root.accentChoices

                                        Rectangle {
                                            width: 24
                                            height: 24
                                            radius: 12
                                            color: modelData
                                            border.width: String(Lib.Config.appearance.fallbackAccent).toLowerCase() === modelData
                                                ? 2 : 1
                                            border.color: String(Lib.Config.appearance.fallbackAccent).toLowerCase() === modelData
                                                ? Lib.Theme.text
                                                : Lib.Theme.alpha(Lib.Theme.background, 0.6)

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    Lib.Config.set("appearance.fallbackAccent", modelData);
                                                    Lib.Palette.schedule(0);
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Item {
                                width: parent.width
                                height: 30

                                Text {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Palet"
                                    color: Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSize
                                }

                                Row {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 5

                                    Repeater {
                                        model: [
                                            Lib.Theme.background,
                                            Lib.Theme.surface,
                                            Lib.Theme.surfaceAlt,
                                            Lib.Theme.border,
                                            Lib.Theme.accent,
                                            Lib.Theme.accentMuted,
                                            Lib.Theme.textMuted,
                                            Lib.Theme.text
                                        ]

                                        Rectangle {
                                            width: 20
                                            height: 20
                                            radius: 5
                                            color: modelData
                                            border.width: 1
                                            border.color: Lib.Theme.alpha(Lib.Theme.text, 0.12)
                                        }
                                    }
                                }
                            }

                            Row {
                                width: parent.width
                                spacing: 9

                                ActionButton {
                                    icon: "view-refresh"
                                    label: "Palet opnieuw"
                                    onClicked: {
                                        Lib.Palette.schedule(0);
                                        root.status = "Palet opnieuw berekenen…";
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 160
                                    elide: Text.ElideRight
                                    text: root.status.length > 0
                                        ? root.status
                                        : (Lib.Palette.busy
                                            ? "Palet wordt berekend…"
                                            : (Lib.Palette.error.length > 0
                                                ? Lib.Palette.error
                                                : "Palet is bijgewerkt"))
                                    color: Lib.Palette.error.length > 0
                                        ? Lib.Theme.warning
                                        : Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSizeSmall
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "GTK- en Qt-apps gebruiken hetzelfde palet. Qt volgt via de GTK3-platformthema-brug; nieuwe vensters pakken de kleuren automatisch."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }
                        }
                    }

                    // --------------------------------------------------- Balk

                    Flickable {
                        id: barFlick
                        anchors.fill: parent
                        visible: root.activeTab === 1
                        contentWidth: width
                        contentHeight: barColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: barColumn
                            width: parent.width
                            spacing: 12

                            Text {
                                text: "Plaatsing"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Row {
                                spacing: 8

                                ActionButton {
                                    icon: "go-up"
                                    label: "Boven"
                                    active: Lib.Config.bar.position !== "bottom"
                                    onClicked: Lib.Config.set("bar.position", "top")
                                }

                                ActionButton {
                                    icon: "go-down"
                                    label: "Onder"
                                    active: Lib.Config.bar.position === "bottom"
                                    onClicked: Lib.Config.set("bar.position", "bottom")
                                }
                            }

                            Item {
                                width: parent.width
                                height: 28

                                Row {
                                    anchors.left: parent.left
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 9

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Zwevend"
                                        color: Lib.Theme.text
                                        font.pixelSize: Lib.Theme.fontSize
                                    }
                                }

                                ToggleSwitch {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Lib.Config.bar.floating !== false
                                    onToggled: Lib.Config.set("bar.floating", !Lib.Config.bar.floating)
                                }
                            }

                            SliderRow {
                                width: parent.width
                                label: "Hoogte"
                                value: Lib.Config.bar.height
                                from: 24
                                to: 64
                                display: Math.round(Lib.Config.bar.height) + " px"
                                onMoved: function(value) {
                                    Lib.Config.set("bar.height", Math.round(value));
                                }
                            }

                            SliderRow {
                                width: parent.width
                                label: "Marge"
                                value: Lib.Config.bar.margin
                                from: 0
                                to: 32
                                display: Math.round(Lib.Config.bar.margin) + " px"
                                onMoved: function(value) {
                                    Lib.Config.set("bar.margin", Math.round(value));
                                }
                            }

                            SliderRow {
                                width: parent.width
                                label: "Doorzichtigheid"
                                value: Lib.Config.bar.opacity
                                from: 0.4
                                to: 1
                                display: Math.round(Lib.Config.bar.opacity * 100) + "%"
                                onMoved: function(value) {
                                    Lib.Config.set("bar.opacity", value);
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Lib.Theme.border
                            }

                            Text {
                                text: "Widgets"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Grid {
                                width: parent.width
                                columns: 2
                                rowSpacing: 6
                                columnSpacing: 16

                                Repeater {
                                    model: [
                                        { key: "clock", label: "Klok" },
                                        { key: "workspaces", label: "Werkbladen" },
                                        { key: "tray", label: "Systeemvak" },
                                        { key: "bluetooth", label: "Bluetooth" },
                                        { key: "weather", label: "Weer" },
                                        { key: "updates", label: "Updates" },
                                        { key: "volume", label: "Volume" },
                                        { key: "network", label: "Netwerk" },
                                        { key: "power", label: "Powermenu" }
                                    ]

                                    Item {
                                        width: (barColumn.width - 16) / 2
                                        height: 30

                                        Text {
                                            anchors.left: parent.left
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.label
                                            color: Lib.Theme.text
                                            font.pixelSize: Lib.Theme.fontSize
                                        }

                                        ToggleSwitch {
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            checked: Lib.Config.bar.widgets[modelData.key] !== false
                                            onToggled: {
                                                Lib.Config.set("bar.widgets." + modelData.key,
                                                    !Lib.Config.bar.widgets[modelData.key]);
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "De balk past hoogte, marge, plaats en widgets meteen aan. Instellingen worden in settings.json bewaard."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }
                        }
                    }

                    // ---------------------------------------------- Sneltoetsen

                    Flickable {
                        id: keybindsFlick
                        anchors.fill: parent
                        visible: root.activeTab === 2
                        contentWidth: width
                        contentHeight: keybindsTab.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        KeybindsTab {
                            id: keybindsTab
                            width: parent.width
                            active: keybindsFlick.visible
                        }
                    }

                    // -------------------------------------------------- BSPWM

                    Flickable {
                        id: bspwmFlick
                        anchors.fill: parent
                        visible: root.activeTab === 3
                        contentWidth: width
                        contentHeight: bspwmColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: bspwmColumn
                            width: parent.width
                            spacing: 12

                            Text {
                                text: "BSPWM-vensters"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Gaps, randen en hoeken gelden ook voor Hyprland. De balkhoogte, marge en plaats uit het tabblad Balk bepalen de gereserveerde ruimte bovenaan of onderaan."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            WmControls {
                                width: parent.width
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Lib.Theme.border
                            }

                            Text {
                                text: "Toepassen"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Draait BSPWM, dan past het script de waarden meteen toe met bspc. De kleuren volgen het palet van de wallpaper. Afgeronde hoeken worden door picom bij de volgende login opnieuw gelezen."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            Row {
                                width: parent.width
                                spacing: 10

                                ActionButton {
                                    icon: "view-refresh"
                                    label: "Nu toepassen"
                                    active: root.wmBusy
                                    onClicked: root.applyWmSettings(true)
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 160
                                    wrapMode: Text.WordWrap
                                    text: root.wmStatusText().length > 0
                                        ? root.wmStatusText()
                                        : "Nog niet toegepast"
                                    color: Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSizeSmall
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Bestand: generated/theme.sh in de BSPWM-configmap."
                                color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.8)
                                font.pixelSize: 9
                            }
                        }
                    }

                    // ------------------------------------------------ Hyprland

                    Flickable {
                        id: hyprlandFlick
                        anchors.fill: parent
                        visible: root.activeTab === 4
                        contentWidth: width
                        contentHeight: hyprlandColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: hyprlandColumn
                            width: parent.width
                            spacing: 12

                            Text {
                                text: "Hyprland-vensters"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Dezelfde gaps, randen en hoeken als bij BSPWM. Kleuren komen uit het wallpaper-palet."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            WmControls {
                                width: parent.width
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Lib.Theme.border
                            }

                            Text {
                                text: "Monitor"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Laat de connector leeg om de veilige 150%-regel voor elke monitor te gebruiken. Een vaste regel wordt in generated/monitor.lua bewaard en bij de volgende login toegepast."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            StringRow {
                                width: parent.width
                                label: "Connector"
                                value: Lib.Config.wm.hyprland.output
                                placeholder: "bijv. HDMI-A-1"
                                onCommitted: function(value) {
                                    Lib.Config.set("wm.hyprland.output", value);
                                }
                            }

                            StringRow {
                                width: parent.width
                                label: "Modus"
                                value: Lib.Config.wm.hyprland.mode
                                placeholder: "preferred of 3840x2160@60"
                                onCommitted: function(value) {
                                    Lib.Config.set("wm.hyprland.mode",
                                        value.length > 0 ? value : "preferred");
                                }
                            }

                            StringRow {
                                width: parent.width
                                label: "Positie"
                                value: Lib.Config.wm.hyprland.position
                                placeholder: "auto of 0x0"
                                onCommitted: function(value) {
                                    Lib.Config.set("wm.hyprland.position",
                                        value.length > 0 ? value : "auto");
                                }
                            }

                            SliderRow {
                                width: parent.width
                                label: "Monitorschaal"
                                value: Lib.Config.wm.hyprland.scale
                                from: 0.5
                                to: 2.0
                                display: Math.round(Lib.Config.wm.hyprland.scale * 100) + "%"
                                onMoved: function(value) {
                                    Lib.Config.set("wm.hyprland.scale",
                                        Math.round(value * 100) / 100);
                                }
                            }

                            Row {
                                width: parent.width
                                spacing: 10

                                ActionButton {
                                    icon: "view-refresh"
                                    label: "Nu toepassen"
                                    active: root.wmBusy
                                    onClicked: root.applyWmSettings(true)
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 160
                                    wrapMode: Text.WordWrap
                                    text: root.wmStatusText().length > 0
                                        ? root.wmStatusText()
                                        : "Nog niet toegepast"
                                    color: Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSizeSmall
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Bestanden: generated/theme.lua en generated/monitor.lua in de Hyprland-configmap."
                                color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.8)
                                font.pixelSize: 9
                            }
                        }
                    }

                    // ------------------------------------------------ Systeem

                    Flickable {
                        id: systemFlick
                        anchors.fill: parent
                        visible: root.activeTab === 5
                        contentWidth: width
                        contentHeight: systemColumn.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: systemColumn
                            width: parent.width
                            spacing: 12

                            Text {
                                text: "Schaal"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            SliderRow {
                                width: parent.width
                                label: "Interface-schaal"
                                value: Lib.Config.appearance.scaling
                                from: 0.75
                                to: 2.0
                                display: Math.round(Lib.Config.appearance.scaling * 100) + "%"
                                onMoved: function(value) {
                                    Lib.Config.set("appearance.scaling",
                                        Math.round(value * 100) / 100);
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "De BSPWM-sessie gebruikt deze schaal voor Qt en GTK bij de volgende login. Hyprland schaalt via de monitorschaal in het tabblad Hyprland."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Lib.Theme.border
                            }

                            Text {
                                text: "Verversen"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            SliderRow {
                                width: parent.width
                                label: "Weer"
                                value: Lib.Config.weather.refreshMinutes
                                from: 5
                                to: 120
                                display: Math.round(Lib.Config.weather.refreshMinutes) + " min"
                                onMoved: function(value) {
                                    Lib.Config.set("weather.refreshMinutes", Math.round(value));
                                }
                            }

                            SliderRow {
                                width: parent.width
                                label: "Updates"
                                value: Lib.Config.updates.refreshMinutes
                                from: 5
                                to: 120
                                display: Math.round(Lib.Config.updates.refreshMinutes) + " min"
                                onMoved: function(value) {
                                    Lib.Config.set("updates.refreshMinutes", Math.round(value));
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Lib.Theme.border
                            }

                            Text {
                                text: "Configuratie"
                                color: Lib.Theme.text
                                font.pixelSize: 16
                                font.bold: true
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WrapAnywhere
                                text: "Instellingen: " + Lib.Config.settingsPath
                                color: Lib.Theme.textMuted
                                font.pixelSize: 9
                            }

                            Row {
                                width: parent.width
                                spacing: 10

                                ActionButton {
                                    icon: "document-save"
                                    label: "Opnieuw genereren"
                                    active: root.wmBusy
                                    onClicked: root.applyWmSettings(true)
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 190
                                    wrapMode: Text.WordWrap
                                    text: root.wmStatusText().length > 0
                                        ? root.wmStatusText()
                                        : "Nog niet gegenereerd"
                                    color: Lib.Theme.textMuted
                                    font.pixelSize: Lib.Theme.fontSizeSmall
                                }
                            }

                            Text {
                                width: parent.width
                                wrapMode: Text.WordWrap
                                text: "Handmatig controleren: scripts/simter-wm-settings --dry-run toont de inhoud zonder iets te schrijven."
                                color: Lib.Theme.textMuted
                                font.pixelSize: Lib.Theme.fontSizeSmall
                            }
                        }
                    }
                }
            }
        }
    }

    // --------------------------------------------------------------- processen

    Process {
        id: resolveProc
        command: ["sh", "-c", 'for p in "${SIMTER_SET_WALLPAPER:-}" "$HOME/.local/bin/simter-set-wallpaper" "$HOME/projecten/Simterlinux/scripts/set-wallpaper" "$HOME/.config/simterlinux/scripts/set-wallpaper" "/usr/local/bin/simter-set-wallpaper"; do [ -n "$p" ] && [ -x "$p" ] && { printf "%s\\n" "$p"; exit 0; }; done']

        stdout: StdioCollector {
            id: resolveOut
            waitForEnd: true
            onStreamFinished: {
                root.resolvedScript = resolveOut.text.trim();
                if (root.resolvedScript.length > 0) {
                    root.loadWallpapers();
                } else {
                    root.status = "Wallpaper-script niet gevonden";
                }
            }
        }
    }

    Process {
        id: listProc

        stdout: StdioCollector {
            id: listOut
            waitForEnd: true
            onStreamFinished: {
                const seen = {};
                const result = [];
                const lines = listOut.text.split("\n");

                for (let i = 0; i < lines.length; ++i) {
                    const path = lines[i].trim();
                    if (path.length === 0 || seen[path])
                        continue;
                    seen[path] = true;
                    result.push(path);
                }

                root.wallpapers = root.ensureCurrent(result);
                root.loadingWallpapers = false;

                if (result.length === 0)
                    root.status = "Geen wallpapers gevonden";
            }
        }

        onExited: function(code) {
            if (code !== 0)
                root.loadingWallpapers = false;
        }
    }

    Process {
        id: applyProc

        stdout: StdioCollector {
            id: applyOut
            waitForEnd: true
            onStreamFinished: {
                const text = applyOut.text.trim();
                if (text.length > 0)
                    root.status = "Wallpaper: " + text;
            }
        }

        onExited: function(code) {
            if (code !== 0)
                root.status = "Wallpaper toepassen mislukt";
            root.pumpApply();
        }
    }

    Process {
        id: browseProc

        stdout: StdioCollector {
            id: browseOut
            waitForEnd: true
            onStreamFinished: {
                const path = browseOut.text.trim();
                if (path.length > 0)
                    root.selectWallpaper(path);
            }
        }
    }

    function ensureCurrent(list) {
        const current = root.currentWallpaper;
        if (current.length === 0 || list.indexOf(current) !== -1)
            return list;
        return [current].concat(list);
    }

    // ---------------------------------------------------------- wallpaperrotatie

    Timer {
        id: rotateTimer
        interval: Math.max(1, Math.round(
            Number(Lib.Config.wallpaperRotation.minutes) || 30)) * 60000
        repeat: true
        running: Lib.Config.wallpaperRotation.enabled === true
            && root.scriptPath.length > 0
            && root.wallpapers.length > 1
        onTriggered: root.rotateWallpaper()
    }

    // ------------------------------------------------------ WM-processen

    Process {
        id: wmResolveProc
        command: ["sh", "-c", 'for p in "${SIMTER_WM_SETTINGS:-}" "$HOME/.local/bin/simter-wm-settings" "$HOME/projecten/Simterlinux/scripts/simter-wm-settings" "$HOME/.config/simterlinux/scripts/simter-wm-settings" "/usr/local/bin/simter-wm-settings"; do [ -n "$p" ] && [ -x "$p" ] && { printf "%s\\n" "$p"; exit 0; }; done']

        stdout: StdioCollector {
            id: wmResolveOut
            waitForEnd: true
            onStreamFinished: {
                root.wmResolvedScript = wmResolveOut.text.trim();
                if (root.wmResolvedScript.length > 0) {
                    root.scheduleWmWrite(150);
                } else {
                    root.wmStatus = "WM-script niet gevonden";
                }
            }
        }
    }

    Process {
        id: wmProc
        command: []

        stdout: StdioCollector {
            id: wmOut
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: wmErr
            waitForEnd: true
        }

        onExited: function(code) {
            root.wmBusy = false;
            if (code === 0) {
                const text = wmOut.text.trim();
                root.wmStatus = text.length > 0 ? text : "WM-configuraties bijgewerkt";
            } else {
                const error = wmErr.text.trim();
                root.wmStatus = "WM-configuraties mislukt"
                    + (error.length > 0 ? ": " + error : "");
            }

            if (root.wmQueued)
                root.applyWmSettings(false);
        }
    }

    Timer {
        id: wmTimer
        interval: 400
        onTriggered: root.applyWmSettings(false)
    }

    // Elke wijziging in settings.json en elk nieuw paletteaccent werkt door
    // in de WM-configs. De timer voorkomt dat een schuifregelaar tientallen
    // processen achter elkaar start.
    Connections {
        target: Lib.Config
        function onChanged() {
            root.scheduleWmWrite(400);
        }
    }

    Connections {
        target: Lib.Theme
        function onAccentChanged() {
            root.scheduleWmWrite(600);
        }
        function onBorderChanged() {
            root.scheduleWmWrite(600);
        }
    }

    Component.onCompleted: {
        resolveProc.running = true;
        wmResolveProc.running = true;
    }
}
