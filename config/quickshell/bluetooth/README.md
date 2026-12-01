# Bluetooth-widget voor de LXQt-balk en Simterlinux-balk

De popup zelf staat sinds stap 4 in `config/quickshell/lib/BluetoothPopup.qml`.
Deze map is alleen nog de losse host voor de LXQt-paneelknop; de balk gebruikt
dezelfde popup rechtstreeks.

## Gebruik

- **LXQt:** klik op het Bluetooth-icoon in de paneelbalk (tussen de mount- en
  volume-iconen). `~/.local/bin/bluetooth-widget` start of toggelt de host.
- **Simterlinux-balk:** klik op het Bluetooth-icoon rechts in de balk.
- De popup toont de adapter, een aan/uit-schakelaar en de bekende apparaten.
- Met **Apparaten zoeken** worden nieuwe apparaten gezocht; sluiten stopt het
  zoeken automatisch.
- Per apparaat: **Koppelen**, **Verbinden** of **Verbreken**.
- Sluiten: het **✕** rechtsboven, Escape, nogmaals op het balkicoon, of een
  klik buiten de popup.

Het balkicoon volgt de status:

| Icoon | Betekenis |
| --- | --- |
| `bluetooth-disabled` | adapter uit |
| `bluetooth-active` | aan, geen verbinding |
| `bluetooth-paired` | minstens één apparaat verbonden |

## Bestanden

| Pad | Functie |
| --- | --- |
| `config/quickshell/lib/BluetoothPopup.qml` | gedeelde popup (balk + LXQt) |
| `config/quickshell/bluetooth/shell.qml` | host voor de LXQt-widget |
| `config/quickshell/lib/PopupBase.qml` | focusbare PanelWindow-popupbasis |
| `~/.local/bin/bluetooth-widget` | toggle/start-script voor de paneelknop |
| `~/.local/bin/bluetooth-bar-icon` | icoon + tooltip voor de LXQt-panel |
| `~/.local/bin/quickshell-bluetooth` | startwrapper (zet `pairable on`) |
| `~/.config/autostart/quickshell-bluetooth.desktop` | start de widget bij inloggen |

`scripts/dev-link.sh` koppelt `~/.config/quickshell/bluetooth` aan deze map.
De LXQt-panelconfig wordt niet aangeraakt.

## Handmatig bedienen

```sh
quickshell ipc -p ~/.config/quickshell/bluetooth call bluetooth toggle
quickshell ipc -p ~/.config/quickshell/bluetooth call bluetooth scan
quickshell ipc -p ~/.config/quickshell/bluetooth call bluetooth pairDevice 08:F0:B6:97:2B:1E
quickshell ipc -p ~/.config/quickshell/bluetooth show
```

In de Simterlinux-balk (voor tests):

```sh
quickshell ipc -p config/quickshell/bar call simter toggleBluetooth
quickshell ipc -p config/quickshell/bar call simter scanBluetooth
quickshell ipc -p config/quickshell/bar call simter closePopups
```

## Beperkingen

- Koppelen gebeurt via `bluetoothctl`, omdat Quickshell zelf geen BlueZ-agent
  heeft. Daardoor werkt Just Works zonder extra bevestigingsdialoog.
- Bij een nieuwe koppeling moet het apparaat in koppelmodus staan; anders
  adverteert het niet en kan de popup het niet vinden.
- De popup is een focusbare `PanelWindow`. Op X11 hangt Escape/klik-buiten af
  van de focus die de windowmanager geeft; de ✕-knop en het balkicoon werken
  altijd.
