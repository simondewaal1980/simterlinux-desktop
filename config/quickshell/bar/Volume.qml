// Geluid voor de balk: afspelen en opnemen.
//
// De balk toont volume en mute van de standaarduitvoer. Klik opent een popup
// met twee tabbladen: Afspelen en Opnemen. Beide tabbladen hebben een
// volumeschuif, een mute-knop en een lijst met beschikbare apparaten. Een klik
// op een apparaat maakt het de standaard-sink of -source.
//
// Volume en mute lopen via Quickshell.Services.Pipewire als de node een
// bruikbaar volume meldt; anders via wpctl. De apparaatlijst komt uit
// Pipewire.nodes en het kiezen van een standaardapparaat uit
// Pipewire.preferredDefaultAudioSink/Source. Zo werkt de widget ook als de
// Quickshell-binding met PipeWire geen volumewaarden levert.
//
// Scrollen op het balkicoon past het uitvoervolume met 5% aan.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null

    // 0 = afspelen, 1 = opnemen.
    property int tab: 0

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property var output: outputChannel
    readonly property var input: inputChannel

    readonly property var sinkList: root.buildDevices(true)
    readonly property var sourceList: root.buildDevices(false)
    readonly property var devices: root.tab === 1 ? root.sourceList : root.sinkList

    readonly property var channel: root.tab === 1 ? root.input : root.output
    readonly property bool recording: root.tab === 1

    readonly property int percent: root.channel.percent
    readonly property bool muted: root.channel.muted
    readonly property real volume: root.channel.volume
    readonly property bool pipewireUsable: root.channel.pipewireUsable
    readonly property string fallbackError: root.channel.error

    readonly property int outputPercent: root.output.percent
    readonly property bool outputMuted: root.output.muted
    readonly property string outputDeviceName: root.nodeLabel(root.sink)
    readonly property string inputDeviceName: root.nodeLabel(root.source)

    readonly property string deviceName: root.nodeLabel(root.channel.node)
    readonly property string outputIconName: {
        if (root.outputMuted || root.outputPercent === 0)
            return "audio-volume-muted";
        if (root.outputPercent < 34)
            return "audio-volume-low";
        if (root.outputPercent < 67)
            return "audio-volume-medium";
        return "audio-volume-high";
    }
    readonly property string iconName: root.recording
        ? "audio-input-microphone" : root.outputIconName

    readonly property string statusText: {
        if (root.muted)
            return "Gedempt · " + root.deviceName;
        return root.percent + "% · " + root.deviceName;
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onVisibleChanged: {
        if (!visible)
            popup.close();
    }

    // ------------------------------------------------------------ apparaten

    function nodeLabel(node) {
        if (node === null || node === undefined)
            return root.recording ? "Standaardmicrofoon" : "Standaarduitvoer";
        const description = String(node.description || "").trim();
        if (description.length > 0)
            return description;
        const nickname = String(node.nickname || "").trim();
        if (nickname.length > 0)
            return nickname;
        const name = String(node.name || "").trim();
        return name.length > 0
            ? name
            : (root.recording ? "Standaardmicrofoon" : "Standaarduitvoer");
    }

    function buildDevices(sinks) {
        const values = Pipewire.nodes && Pipewire.nodes.values
            ? Pipewire.nodes.values : [];
        const out = [];
        for (let i = 0; i < values.length; ++i) {
            const node = values[i];
            if (node === null || node === undefined || !node.audio)
                continue;
            // Alleen echte audio-sinks of -sources; monitorbronnen zijn de
            // weergave van een sink en horen niet bij de microfoonkeuze.
            if (Boolean(node.isSink) !== Boolean(sinks))
                continue;
            if (!sinks && /\.monitor$/.test(String(node.name || "")))
                continue;
            out.push(node);
        }
        out.sort(function(a, b) {
            return root.nodeLabel(a).localeCompare(root.nodeLabel(b));
        });
        return out;
    }

    function isCurrentDevice(node) {
        const current = node && node.isSink ? root.sink : root.source;
        return current !== null && current !== undefined
            && node !== null && node !== undefined
            && Number(current.id) === Number(node.id);
    }

    function selectDevice(node) {
        if (node === null || node === undefined)
            return;

        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;

        // De volumewidget leest @DEFAULT_AUDIO_SINK@/@DEFAULT_AUDIO_SOURCE@;
        // ververs direct na de wissel ook de wpctl-terugval.
        root.output.refreshSoon(0);
        root.input.refreshSoon(0);
    }

    function selectDeviceById(id) {
        const wanted = Number(id);
        const values = Pipewire.nodes && Pipewire.nodes.values
            ? Pipewire.nodes.values : [];
        for (let i = 0; i < values.length; ++i) {
            if (Number(values[i].id) === wanted) {
                root.selectDevice(values[i]);
                return true;
            }
        }
        return false;
    }

    // ------------------------------------------------------------- bediening

    function setTab(index) {
        root.tab = Number(index) === 1 ? 1 : 0;
    }

    function setVolume(value) {
        root.output.setVolume(value);
    }

    function setVolumePercent(percent) {
        root.setVolume(Number(percent) / 100);
    }

    function setInputVolume(value) {
        root.input.setVolume(value);
    }

    function setInputVolumePercent(percent) {
        root.setInputVolume(Number(percent) / 100);
    }

    function nudge(delta) {
        root.setVolume(root.output.volume + delta);
    }

    function toggleMute() {
        root.output.toggleMute();
    }

    function toggleInputMute() {
        root.input.toggleMute();
    }

    function togglePopup() {
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    // --------------------------------------------------------------- kanalen

    Lib.AudioChannel {
        id: outputChannel
        node: root.sink
        isSource: false
        active: root.visible
    }

    Lib.AudioChannel {
        id: inputChannel
        node: root.source
        isSource: true
        active: root.visible
    }

    // -------------------------------------------------------------- balkknop

    Module {
        id: button
        anchors.fill: parent
        padding: Lib.Theme.spacingSmall
        active: popup.visible
        onClicked: root.togglePopup()

        Row {
            spacing: 3

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: Lib.Theme.iconSize
                height: Lib.Theme.iconSize
                sourceSize: Qt.size(Lib.Theme.iconSize, Lib.Theme.iconSize)
                fillMode: Image.PreserveAspectFit
                source: Quickshell.iconPath(root.outputIconName, root.outputIconName)
                opacity: root.outputMuted ? 0.6 : 1
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.outputPercent + "%"
                color: root.outputMuted ? Lib.Theme.textMuted : Lib.Theme.text
                font.pixelSize: Lib.Theme.fontSizeSmall
            }
        }

        WheelHandler {
            onWheel: function(wheel) {
                const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                root.nudge(delta);
            }
        }
    }

    // ------------------------------------------------------------------ popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 360
        implicitHeight: 410
        padding: 0

        Item {
            anchors.fill: parent

            Rectangle {
                id: header
                width: parent.width
                height: 54
                color: "transparent"

                Rectangle {
                    id: headerIcon
                    x: 16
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
                        opacity: root.muted ? 0.6 : 1
                        source: Quickshell.iconPath(root.iconName, root.iconName)
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 9
                    text: "Geluid"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 29
                    anchors.right: closeBtn.left
                    anchors.rightMargin: 10
                    elide: Text.ElideRight
                    text: (root.recording ? "Opnemen · " : "Afspelen · ")
                        + root.deviceName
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

            // ---- tabbladen

            Item {
                id: tabs
                x: 16
                y: 64
                width: parent.width - 32
                height: 30

                Rectangle {
                    anchors.fill: parent
                    radius: 7
                    color: Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85)
                    border.width: 1
                    border.color: Lib.Theme.border
                }

                Rectangle {
                    x: root.tab === 0 ? 1 : parent.width / 2
                    y: 1
                    width: parent.width / 2 - 1
                    height: parent.height - 2
                    radius: 6
                    color: Lib.Theme.alpha(Lib.Theme.accent, 0.22)
                    border.width: 1
                    border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.45)

                    Behavior on x {
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }
                }

                Row {
                    anchors.fill: parent

                    Item {
                        width: parent.width / 2
                        height: parent.height

                        Row {
                            anchors.centerIn: parent
                            spacing: 5

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 13
                                height: 13
                                fillMode: Image.PreserveAspectFit
                                source: Quickshell.iconPath("audio-volume-high", "audio-volume-high")
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Afspelen"
                                color: root.tab === 0 ? Lib.Theme.text : Lib.Theme.textMuted
                                font.pixelSize: 10
                                font.bold: root.tab === 0
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setTab(0)
                        }
                    }

                    Item {
                        width: parent.width / 2
                        height: parent.height

                        Row {
                            anchors.centerIn: parent
                            spacing: 5

                            Image {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 13
                                height: 13
                                fillMode: Image.PreserveAspectFit
                                source: Quickshell.iconPath("audio-input-microphone", "audio-input-microphone")
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Opnemen"
                                color: root.tab === 1 ? Lib.Theme.text : Lib.Theme.textMuted
                                font.pixelSize: 10
                                font.bold: root.tab === 1
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.setTab(1)
                        }
                    }
                }
            }

            // ---- volume

            Text {
                id: percentText
                x: 18
                y: 104
                text: root.muted ? "Gedempt" : root.percent + "%"
                color: root.muted ? Lib.Theme.textMuted : Lib.Theme.text
                font.pixelSize: 30
                font.bold: true
            }

            Rectangle {
                id: muteBtn
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.top: parent.top
                anchors.topMargin: 110
                width: 92
                height: 30
                radius: 7
                color: muteArea.containsMouse
                    ? Lib.Theme.alpha(Lib.Theme.text, 0.10)
                    : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.85)
                border.width: 1
                border.color: root.muted
                    ? Lib.Theme.alpha(Lib.Theme.warning, 0.65)
                    : Lib.Theme.border

                Row {
                    anchors.centerIn: parent
                    spacing: 6

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14
                        height: 14
                        fillMode: Image.PreserveAspectFit
                        opacity: root.muted ? 0.7 : 1
                        source: Quickshell.iconPath(
                            root.recording
                                ? "audio-input-microphone"
                                : (root.muted ? "audio-volume-muted" : "audio-volume-high"),
                            "audio-volume-high")
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.muted ? "Aan" : "Dempen"
                        color: root.muted ? Lib.Theme.warning : Lib.Theme.text
                        font.pixelSize: 10
                    }
                }

                MouseArea {
                    id: muteArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.channel.toggleMute()
                }
            }

            Item {
                id: slider
                x: 18
                y: 146
                width: parent.width - 36
                height: 26

                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 6
                    radius: 3
                    color: Lib.Theme.surfaceAlt
                }

                Rectangle {
                    anchors.left: track.left
                    anchors.verticalCenter: track.verticalCenter
                    width: track.width * root.volume
                    height: track.height
                    radius: track.radius
                    color: root.muted
                        ? Lib.Theme.textMuted
                        : Lib.Theme.accent
                }

                Rectangle {
                    id: knob
                    x: Math.max(0, Math.min(track.width - width,
                        track.width * root.volume - width / 2))
                    anchors.verticalCenter: track.verticalCenter
                    width: 14
                    height: 14
                    radius: 7
                    color: root.muted
                        ? Lib.Theme.textMuted
                        : Lib.Theme.lighten(Lib.Theme.accent, 0.3)
                    border.width: 2
                    border.color: Lib.Theme.background
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: function(mouse) {
                        root.channel.setVolume(mouse.x / width);
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed)
                            root.channel.setVolume(mouse.x / width);
                    }
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 18
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.top: slider.bottom
                anchors.topMargin: 2
                elide: Text.ElideRight
                text: root.pipewireUsable
                    ? root.statusText
                    : (root.fallbackError.length > 0
                        ? root.fallbackError + " · wpctl"
                        : root.statusText + " · wpctl")
                color: root.fallbackError.length > 0
                    ? Lib.Theme.warning : Lib.Theme.textMuted
                font.pixelSize: 9
            }

            // ---- apparaten

            Text {
                id: deviceLabel
                x: 18
                y: 198
                text: root.recording ? "MICROFOON" : "UITVOER"
                color: Lib.Theme.textMuted
                font.pixelSize: 9
                font.letterSpacing: 1.2
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 18
                y: 197
                text: root.devices.length
                color: Lib.Theme.textMuted
                font.pixelSize: 9
            }

            Item {
                id: deviceListArea
                x: 16
                y: 218
                width: parent.width - 32
                height: parent.height - 218 - 38
                clip: true

                Flickable {
                    anchors.fill: parent
                    clip: true
                    contentHeight: deviceColumn.height
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: deviceColumn
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: root.devices

                            delegate: Rectangle {
                                id: deviceRow
                                required property var modelData

                                readonly property var device: modelData
                                readonly property bool current: root.isCurrentDevice(device)

                                width: deviceColumn.width
                                height: 35
                                radius: 7
                                color: deviceRow.current
                                    ? Lib.Theme.alpha(Lib.Theme.accent, 0.20)
                                    : (rowArea.containsMouse
                                        ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                                        : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.55))
                                border.width: deviceRow.current ? 1 : 0
                                border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.45)

                                Image {
                                    id: rowIcon
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 16
                                    height: 16
                                    fillMode: Image.PreserveAspectFit
                                    source: Quickshell.iconPath(
                                        deviceRow.device.isSink
                                            ? "audio-speakers"
                                            : "audio-input-microphone",
                                        "audio-card")
                                }

                                Text {
                                    id: rowName
                                    anchors.left: rowIcon.right
                                    anchors.leftMargin: 8
                                    anchors.right: rowCheck.left
                                    anchors.rightMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: root.nodeLabel(deviceRow.device)
                                    color: Lib.Theme.text
                                    font.pixelSize: 10
                                    font.bold: deviceRow.current
                                }

                                Text {
                                    id: rowCheck
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: deviceRow.current ? "✓" : ""
                                    color: Lib.Theme.accent
                                    font.pixelSize: 12
                                    font.bold: true
                                }

                                MouseArea {
                                    id: rowArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.selectDevice(deviceRow.device)
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    width: parent.width - 20
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    visible: root.devices.length === 0
                    text: Pipewire.ready
                        ? "Geen apparaten gevonden."
                        : "PipeWire is nog niet klaar."
                    color: Lib.Theme.textMuted
                    font.pixelSize: 10
                }
            }

            // ---- voettekst

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: footer.top
                height: 1
                color: Lib.Theme.border
            }

            Rectangle {
                id: footer
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 34
                color: "transparent"

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Klik een apparaat om het als standaard te kiezen"
                    color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.75)
                    font.pixelSize: 9
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.pipewireUsable ? "PipeWire" : "wpctl"
                    color: Lib.Theme.alpha(Lib.Theme.textMuted, 0.75)
                    font.pixelSize: 9
                }
            }
        }
    }
}
