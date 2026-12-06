// Apt- en Flatpak-updatetracker voor de balk.
//
// Toont een icoon met het aantal beschikbare updates (en markeert
// veiligheidsupdates). De telling komt uit scripts/simter-update-check, dat
// de lokale apt-lijsten simuleert en de Flatpak-caches leest: geen root,
// geen netwerk. Standaard elke Config.updates.refreshMinutes (30) verversen.
//
// De popup toont de pakketlijst met per regel de bron (apt of flatpak).
// "Updaten" opent kitty met
//   sudo apt update && sudo apt full-upgrade
// gevolgd door flatpak update voor de gebruikers- en systeeminstallatie.
// "Vernieuwen" leest de lokale lijsten opnieuw.
//
// Zonder lijsten of bij een fout blijft de widget bruikbaar: de laatste
// telling blijft staan, met een foutmelding in de popup.

import QtQuick
import Quickshell
import Quickshell.Io
import "lib" as Lib

Item {
    id: root

    property var popupGroup: null

    property var report: null
    property bool loading: false
    property string error: ""
    property var lastChecked: null

    readonly property var packages: report && Array.isArray(report.packages)
        ? report.packages : []
    readonly property int count: report && report.count !== undefined
        ? Number(report.count) : root.packages.length
    readonly property int aptCount: report && report.apt !== undefined
        ? Number(report.apt) : Math.max(0, root.count - root.flatpakCount)
    readonly property int flatpakCount: report && report.flatpak !== undefined
        ? Number(report.flatpak) : 0
    readonly property int security: report && report.security !== undefined
        ? Number(report.security) : 0
    readonly property bool hasReport: report !== null

    readonly property int refreshMinutes: Math.max(1, Number(Lib.Config.updates.refreshMinutes) || 30)

    readonly property string repoScriptPath: {
        const base = String(Qt.resolvedUrl(".")).replace(/^file:\/\//, "");
        return base + (base.endsWith("/") ? "" : "/")
            + "../../../scripts/simter-update-check";
    }
    readonly property string localScriptPath: String(Quickshell.env("HOME") || "")
        + "/.local/bin/simter-update-check"
    readonly property string overrideScript: String(Quickshell.env("SIMTER_UPDATE_SCRIPT") || "")

    readonly property string statusText: {
        if (root.loading && !root.hasReport)
            return "Bezig met controleren…";
        if (root.lastChecked === null)
            return root.error.length > 0 ? root.error : "Nog niet gecontroleerd";
        const when = Qt.formatDateTime(root.lastChecked, "HH:mm");
        return root.error.length > 0
            ? "Fout · " + when
            : "Gecontroleerd " + when;
    }

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    onVisibleChanged: {
        if (!visible)
            popup.close();
    }

    function refresh() {
        if (checkProc.running)
            return;
        root.loading = true;
        checkProc.running = true;
    }

    function handleOutput(text) {
        root.loading = false;

        let parsed = null;
        try {
            parsed = JSON.parse(text);
        } catch (e) {
            parsed = null;
        }

        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
            root.error = "Kon de update-status niet lezen";
            console.warn("Simterlinux updates: ongeldige uitvoer van "
                + "simter-update-check");
            return;
        }

        root.report = parsed;
        root.error = parsed.error ? String(parsed.error) : "";
        root.lastChecked = parsed.timestamp
            ? new Date(Number(parsed.timestamp) * 1000)
            : new Date();

        console.info("Simterlinux updates: " + root.count + " update(s) ("
            + root.aptCount + " apt, " + root.flatpakCount + " flatpak), "
            + root.security + " security"
            + (root.error.length > 0 ? " (" + root.error + ")" : ""));
    }

    function openUpdater() {
        // Kitty voert het programma na de opties direct uit; bash -c houdt
        // de update-opdrachten en de afsluitprompt bij elkaar. Flatpak kent
        // geen systeembrede + gebruikersupdate in één aanroep: daarom eerst
        // de gebruikersinstallatie en daarna expliciet de systeeminstallatie.
        // Na afloop vraagt de IPC-oproep de balk om opnieuw te tellen.
        Quickshell.execDetached([
            "kitty", "--title", "Simter Linux — updates",
            "bash", "-c",
            "sudo apt update && sudo apt full-upgrade; echo; "
                + "if command -v flatpak >/dev/null 2>&1; then "
                + "flatpak update --user -y --noninteractive; "
                + "sudo flatpak update --system -y --noninteractive; "
                + "fi; "
                + "quickshell ipc -c simter-bar call simter refreshUpdates "
                + ">/dev/null 2>&1 || true; echo; "
                + "read -r -p \"Druk op Enter om te sluiten…\""
        ]);
        popup.close();
    }

    function togglePopup() {
        popup.toggle(root);
    }

    function closePopup() {
        popup.close();
    }

    // ------------------------------------------------------------------ data

    Process {
        id: checkProc
        running: false

        // Eerste argument: repo-script (ontwikkeling). Tweede: ~/.local/bin
        // (na installatie). Derde: expliciete override via SIMTER_UPDATE_SCRIPT.
        // De repo-variant loopt via de eventuele symlink in ~/.config, zodat
        // ook een geïnstalleerde shell het script in de repo vindt.
        command: [
            "sh", "-c",
            'if [ -n "$3" ] && [ -x "$3" ]; then exec bash "$3"; fi; '
                + 'if [ -x "$1" ]; then exec bash "$1"; fi; '
                + 'if [ -x "$2" ]; then exec bash "$2"; fi; '
                + 'echo "simter-update-check niet gevonden" >&2; exit 127',
            "simter", root.repoScriptPath, root.localScriptPath,
            root.overrideScript
        ]

        stdout: StdioCollector {
            id: checkOut
            waitForEnd: true
            onStreamFinished: root.handleOutput(checkOut.text)
        }
    }

    Timer {
        interval: root.refreshMinutes * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // ---------------------------------------------------------------- balkknop

    Module {
        id: button
        anchors.fill: parent
        padding: Lib.Theme.spacingSmall
        onClicked: root.togglePopup()

        Row {
            spacing: Lib.Theme.spacingSmall

            Image {
                anchors.verticalCenter: parent.verticalCenter
                width: Lib.Theme.iconSize
                height: Lib.Theme.iconSize
                sourceSize: Qt.size(Lib.Theme.iconSize, Lib.Theme.iconSize)
                fillMode: Image.PreserveAspectFit
                source: Quickshell.iconPath("system-upgrade", "system-upgrade")
                opacity: root.count > 0 ? 1 : 0.6
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.count > 0 || (root.loading && !root.hasReport)
                text: root.loading && !root.hasReport ? "…" : root.count
                color: root.security > 0
                    ? Lib.Theme.danger
                    : (root.count > 0 ? Lib.Theme.warning : Lib.Theme.textMuted)
                font.pixelSize: Lib.Theme.fontSize
                font.bold: root.count > 0
            }
        }
    }

    // ------------------------------------------------------------------ popup

    Lib.PopupBase {
        id: popup
        exclusiveGroup: root.popupGroup
        implicitWidth: 380
        implicitHeight: 420
        padding: 0

        Item {
            anchors.fill: parent

            // ---- kop

            Rectangle {
                id: header
                width: parent.width
                height: 56
                color: "transparent"

                Rectangle {
                    id: headerIcon
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    radius: 9
                    color: Lib.Theme.surfaceAlt

                    Image {
                        anchors.centerIn: parent
                        width: 21
                        height: 21
                        fillMode: Image.PreserveAspectFit
                        source: Quickshell.iconPath("system-upgrade", "system-upgrade")
                    }
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 10
                    text: "Updates"
                    color: Lib.Theme.text
                    font.pixelSize: 15
                    font.bold: true
                }

                Text {
                    anchors.left: headerIcon.right
                    anchors.leftMargin: 11
                    anchors.top: parent.top
                    anchors.topMargin: 30
                    text: "apt + flatpak · Debian sid"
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

            // ---- samenvatting

            Item {
                id: summary
                y: header.height
                width: parent.width
                height: 84

                Text {
                    id: countText
                    x: 18
                    y: 14
                    text: root.hasReport ? root.count : "—"
                    color: !root.hasReport
                        ? Lib.Theme.textMuted
                        : (root.count > 0
                            ? (root.security > 0 ? Lib.Theme.danger : Lib.Theme.warning)
                            : Lib.Theme.success)
                    font.pixelSize: 34
                    font.bold: true
                }

                Text {
                    anchors.left: countText.right
                    anchors.leftMargin: 12
                    anchors.top: countText.top
                    anchors.topMargin: 6
                    text: !root.hasReport
                        ? "onbekend"
                        : (root.count === 0
                            ? "systeem is up-to-date"
                            : (root.count === 1
                                ? "update beschikbaar"
                                : "updates beschikbaar"))
                    color: Lib.Theme.text
                    font.pixelSize: 12
                    font.bold: true
                }

                Text {
                    anchors.left: countText.right
                    anchors.leftMargin: 12
                    anchors.top: countText.top
                    anchors.topMargin: 30
                    width: parent.width - countText.width - 40
                    elide: Text.ElideRight
                    text: {
                        if (root.error.length > 0)
                            return root.error;
                        if (!root.hasReport)
                            return root.statusText;

                        const sources = [];
                        if (root.aptCount > 0)
                            sources.push(root.aptCount + " apt");
                        if (root.flatpakCount > 0)
                            sources.push(root.flatpakCount + " flatpak");
                        if (root.security > 0) {
                            const security = root.security + " security-update"
                                + (root.security === 1 ? "" : "s");
                            return sources.length > 0
                                ? security + " · " + sources.join(" · ")
                                : security;
                        }
                        if (root.count > 0)
                            return sources.join(" · ");
                        return "Geen security-updates";
                    }
                    color: root.error.length > 0
                        ? Lib.Theme.warning
                        : (root.security > 0 ? Lib.Theme.danger : Lib.Theme.textMuted)
                    font.pixelSize: 10
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: Lib.Theme.border
                }
            }

            // ---- pakketlijst

            Text {
                id: listTitle
                x: 18
                y: 152
                text: "PAKKETTEN"
                color: Lib.Theme.textMuted
                font.pixelSize: 9
                font.letterSpacing: 1.2
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 18
                y: 151
                text: root.hasReport ? root.packages.length : 0
                color: Lib.Theme.textMuted
                font.pixelSize: 9
            }

            Item {
                id: listArea
                x: 16
                y: 172
                width: parent.width - 32
                height: parent.height - 172 - 54
                clip: true

                Flickable {
                    anchors.fill: parent
                    clip: true
                    contentHeight: packageColumn.height
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: packageColumn
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: root.packages

                            delegate: Rectangle {
                                required property var modelData

                                width: packageColumn.width
                                height: 40
                                radius: 6
                                color: rowArea.containsMouse
                                    ? Lib.Theme.surfaceAlt
                                    : Lib.Theme.alpha(Lib.Theme.surfaceAlt, 0.55)

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 3
                                    height: 22
                                    radius: 2
                                    color: modelData.security
                                        ? Lib.Theme.danger
                                        : Lib.Theme.alpha(Lib.Theme.accent, 0.55)
                                }

                                Text {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 20
                                    anchors.right: metaRow.left
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideRight
                                    text: modelData.name
                                    color: modelData.security
                                        ? Lib.Theme.warning : Lib.Theme.text
                                    font.pixelSize: 11
                                }

                                Row {
                                    id: metaRow
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 8

                                    Rectangle {
                                        visible: modelData.source === "flatpak"
                                        width: sourceLabel.implicitWidth + 8
                                        height: 14
                                        radius: 3
                                        color: Lib.Theme.alpha(Lib.Theme.accent, 0.18)

                                        Text {
                                            id: sourceLabel
                                            anchors.centerIn: parent
                                            text: "FLATPAK"
                                            color: Lib.Theme.accent
                                            font.pixelSize: 7
                                            font.bold: true
                                            font.letterSpacing: 0.5
                                        }
                                    }

                                    Text {
                                        text: modelData.version
                                        color: Lib.Theme.textMuted
                                        font.pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    id: rowArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.NoButton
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
                    visible: root.packages.length === 0
                    text: {
                        if (root.loading)
                            return "Bezig met controleren…";
                        if (root.error.length > 0)
                            return root.error;
                        if (!root.hasReport)
                            return "Nog niet gecontroleerd.";
                        return "Systeem is up-to-date.";
                    }
                    color: Lib.Theme.textMuted
                    font.pixelSize: 11
                    lineHeight: 1.3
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
                height: 54
                color: "transparent"

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: refreshBtn.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    text: root.statusText
                    color: root.error.length > 0
                        ? Lib.Theme.warning : Lib.Theme.textMuted
                    font.pixelSize: 9
                }

                Rectangle {
                    id: refreshBtn
                    anchors.right: updateBtn.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: 84
                    height: 28
                    radius: 6
                    color: refreshArea.containsMouse
                        ? Lib.Theme.alpha(Lib.Theme.text, 0.08)
                        : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: root.loading ? "Bezig…" : "Vernieuwen"
                        color: Lib.Theme.textMuted
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: refreshArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.refresh()
                    }
                }

                Rectangle {
                    id: updateBtn
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 100
                    height: 28
                    radius: 6
                    color: updateArea.containsMouse
                        ? Lib.Theme.alpha(Lib.Theme.accent, 0.38)
                        : Lib.Theme.alpha(Lib.Theme.accent, 0.24)
                    border.width: 1
                    border.color: Lib.Theme.alpha(Lib.Theme.accent, 0.65)

                    Text {
                        anchors.centerIn: parent
                        text: "Updaten"
                        color: Lib.Theme.lighten(Lib.Theme.accent, 0.4)
                        font.pixelSize: 10
                        font.bold: true
                    }

                    MouseArea {
                        id: updateArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openUpdater()
                    }
                }
            }
        }
    }
}
