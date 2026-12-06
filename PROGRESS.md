# Simterlinux — voortgang

Laatst bijgewerkt: 2026-12-05
Status: **stap 0 t/m 11 klaar; stap 12 in uitvoering; stap 13 en 14 klaar;
sneltoetseneditor toegevoegd**.
Stap 2 t/m 7 zijn op
X11 in testmodus getest: de balk verschijnt, de klok loopt, de SNI-tray toont
de beschikbare iconen, de gedeelde Bluetooth-popup werkt, het weer voor
Eindhoven komt binnen, de updateteller leest de apt-lijsten, het volume volgt
wpctl, het netwerk toont de bekabelde verbinding, de powermenu vraagt om
bevestiging en een wallpaperwissel kleurt de balk meteen mee. Stap 8
(Hyprland-configuratie) is statisch gevalideerd met
`Hyprland --verify-config`; stap 9 (BSPWM) met `sh -n`, `sxhkd`, `xrdb`,
`picom --diagnostics` en een stub-test van `bspwmrc`. Stap 10 genereert de
WM-configs vanuit de testbalk en past ze met stub-`bspc`/`hyprctl` live toe.
Stap 11 levert `install.sh` en `uninstall.sh`: symlinks of kopieën, back-ups,
manifest, sessiekeuze en een geteste rollback; de LXQt-configuratie en
Bluetooth-autostart bleven ongewijzigd.

**Stap 12 (eindtest):** de LXQt-testbalk is opnieuw getest (4 tray-iconen,
weer, updates, volume, netwerk, werkbladen, wallpaper/palet) en de
BSPWM-sessie is in een geneste X-server (Xephyr) bewezen: tien werkbladen,
balk op 75 px, top_padding 93 px bij 150%, gaps 8 px, rand 3 px, wallpaper,
tray en werken zonder overlap. Daarbij zijn drie echte fouten gevonden en
opgelost: (1) `Xft.dpi: 144` schaalde Qt dubbel bovenop `QT_SCALE_FACTOR`,
(2) BSPWM-paddings/gaps werden niet met de sessieschaal omgerekend, waardoor
de balk over vensters viel, en (3) `presel_*_border_color`/`urgent_border_color`
bestaan niet in BSPWM 0.9.12. Hyprland start volgens de journal en
`Hyprland --verify-config` is `config ok`; de visuele eindcontrole in een
echte Hyprland-login is op 2026-12-03 begonnen. `hyprland-guiutils` is
inmiddels geïnstalleerd.

Bij de eerste echte Hyprland-login (2026-12-03) bleek dat Hyprland 0.57.2 de
Lua-config leest en oude hyprctl-commando's als Lua uitvoert. Daardoor deed
afmelden niets: `hyprctl dispatch exit` gaf een Lua-fout. Het powermenu,
`simter-rofi power` en de werkbladklikken in de balk gebruiken nu de
Lua-dispatchers (`hl.dsp.exit()`, `hl.dsp.focus(...)`); de live WM-instellingen
gaan via `hyprctl eval` in plaats van het niet meer ondersteunde
`hyprctl keyword`.

De NVIDIA-driver is op 2026-12-02 bijgewerkt naar 620.70.10; GRUB staat op
`nvidia_drm.modeset=1 nvidia_drm.fbdev=0`. De reboot-verificatie is geslaagd:
`modeset=Y`, `fbdev=N`, `nvidia-smi` en `glxinfo` melden 620.70.10.
Volgende actie: inloggen in Hyprland via SDDM, de checklist afwerken
(balk, tray, Bluetooth, wallpaper, sneltoetsen, picom-alternatief) en daarna
stap 12 afronden.

> Lees bij het hervatten eerst dit bestand. Begin daarna met de eerstvolgende
> open stap. Lees alleen de bestanden die bij die stap horen.

## Vastgelegde keuzes

- **Balk:** boven, zwevend, met duidelijke widgetgroepen.
- **Beheer:** project in `/home/simon/projecten/Simterlinux` + installatiescript.
- **Instellingenwidget:** uiterlijk + gedrag (wallpaper, thema, balk,
  gaps/borders/rounding, scaling, herladen). Geen keybind-editor.
- **Extra widgets:** volume en netwerk.
- **Powerwidget:** alleen powermenu (lock/suspend/logout/reboot/shutdown).
  Geen accu- of powerprofielwidget.
- **Thema:** donker, accenten afgeleid van de wallpaper.
- **Schaal:** 150% (huidige effectieve schaal op de 4K-monitor).
- **LXQt:** blijft volledig intact en kiesbaar in SDDM.

## Systeem

- Debian sid, LXQt 2.4.2, X11, SDDM.
- 3840×2160@60Hz op de NVIDIA RTX 3060 (HDMI), 32-inch klasse.
- Huidige scaling: `QT_SCALE_FACTOR=1.5`, `GDK_SCALE=2`,
  `GDK_DPI_SCALE=0.75`.
- Huidige wallpaper: donkerblauwe Debian “ceratopsian”-golf.
- Huidige LXQt-panel: 32px, onderaan, ±80% zwart, Papirus-Dark,
  Debian-thema, actieve desktop rood.
- Quickshell 0.3.2 lokaal in `~/.local/opt/quickshell`; modules voor X11,
  Wayland, Hyprland, SystemTray, UPower, ColorQuantizer en FileView zijn
  beschikbaar.
- Bestaande Bluetooth-popup: `~/.config/quickshell/bluetooth/` is sinds stap 4
  een host rond de gedeelde `lib/BluetoothPopup.qml`; dezelfde popup wordt in
  de balk gebruikt.
- Hyprland 0.57.2 en bspwm 0.9.12 zijn geïnstalleerd. Hyprland 0.55 en later
  verkiezen `hyprland.lua` boven de oude `hyprland.conf`; Simterlinux gebruikt
  daarom de Lua-config (zie `docs/hyprland.md`).
- NVIDIA KMS/modeset is gecontroleerd: `modeset=Y`, `fbdev=N`.

## Statusoverzicht

| Stap | Status | Onderwerp |
| --- | --- | --- |
| 0 | **klaar** | Veilige basis, back-ups, Git, mappen, dev-links |
| 1 | **klaar** | Pakketten en NVIDIA controleren |
| 2 | **klaar** | QML-fundament: thema, config, UI-bouwstenen |
| 3 | **klaar** | Balklayout, klok en werkbladen |
| 4 | **klaar** | System tray en Bluetooth |
| 5 | **klaar** | Weer Eindhoven en updatetracker |
| 6 | **klaar** | Volume, netwerk en powermenu |
| 7 | **klaar** | Wallpaper/palette-engine + instellingen Thema/Balk |
| 8 | **klaar** | Hyprland-configuratie |
| 9 | **klaar** | BSPWM-configuratie |
| 10 | **klaar** | Instellingen voor BSPWM en Hyprland |
| 11 | **klaar** | Installer, sessiekeuze en LXQt-behoud |
| 12 | **in uitvoering** | Eindtest en documentatie |
| 13 | **klaar** | Donker GTK- en Qt-thema uit het balkpalet |
| 14 | **klaar** | Rofi-menusysteem in alle drie de desktops |

## Stap 0 — checklist

- [x] `PROGRESS.md` aangemaakt.
- [x] Back-up gemaakt in `~/.config/simterlinux/backup-2026-12-01/`:
  - `~/.config/lxqt/` (inclusief `panel.conf` en `panel.conf.bak-bluetooth`);
  - `~/.config/quickshell/bluetooth/`;
  - `~/.config/autostart/quickshell-bluetooth.desktop`;
  - `~/.config/pcmanfm-qt/lxqt/settings.conf`.
- [x] `git init` in `/home/simon/projecten/Simterlinux` (branch `main`,
  repo-lokale identiteit `Simon <simon@localhost>`).
- [x] Mappenstructuur aangemaakt:
  - `config/quickshell/bar/`
  - `config/quickshell/lib/`
  - `config/quickshell/bluetooth/`
  - `config/hypr/`
  - `config/bspwm/`
  - `config/picom/`
  - `config/gtk-3.0/`
  - `scripts/`
  - `docs/`
  - (lege mappen bevatten een `.gitkeep`)
- [x] `docs/architecture.md` geschreven met:
  - QML-componenten en hun verantwoordelijkheden;
  - `Theme`-kleurrollen;
  - `Config`-sleutels;
  - backend-interface voor Hyprland en BSPWM;
  - paden van generated bestanden.
- [x] `scripts/dev-link.sh` gemaakt:
  - linkt alleen nieuwe Quickshell-mappen (`simter-bar`, `lib`) naar
    `~/.config`;
  - raakt de LXQt-panelconfig en `~/.config/quickshell/bluetooth` niet aan;
  - maakt eerst een back-up van bestaande doelen;
  - `--dry-run` getest; echte links volgen bij de test van stap 2.
- [x] `.gitignore` gemaakt voor logs, caches en back-ups.
- [x] `git add -A && git commit -m "stap 0: veilige basis"` → `0d08e5b`.
- [x] Status in dit bestand bijgewerkt.

**Klaar wanneer:** de back-ups bestaan, het Git-project werkt, de mappen er
staan en de actieve LXQt-sessie ongewijzigd draait.

## Uitvoeringsafspraken

- Elke stap is een aparte oplevering. Stop na de verificatie van die stap.
- Maximaal ±8 bestanden per stap openen.
- Gebruik `rg -n` voor zoeken en `sed -n 'x,yp'` voor gerichte stukken.
- Grote uitvoer naar `~/.local/state/simterlinux/stap-N.log`; bekijk alleen de
  laatste regels.
- Screenshots alleen na stap 3 en bij de eindtest (stap 12).
- Na iedere stap:
  ```sh
  git status --short
  git diff --stat
  git add -A && git commit -m "stap N: ..."
  ```
- Geen sudo-acties zonder de gebruiker. Pakketinstallatie en NVIDIA/GRUB
  gebeuren door de gebruiker.
- Geen automatische upgrades en geen destructieve power-acties zonder
  bevestiging.
- Bij een te grote stap: splitsen en dit bestand bijwerken.

## Stappen

### Stap 1 — Pakketten en NVIDIA controleren
**Resultaat:** `packages.txt`, `scripts/install-packages.sh`, NVIDIA-status
vastgelegd.

- Pakketten: `hyprland xdg-desktop-portal-hyprland xwayland hyprpaper
  hypridle hyprlock hyprpolkitagent bspwm sxhkd picom feh rofi wofi fnott
  dunst i3lock xss-lock grim slurp wl-clipboard cliphist maim xclip zenity`.
- Gebruiker voert `sudo ./scripts/install-packages.sh` uit.
- Controleer `nvidia_drm.modeset`. Staat die op 0: `nvidia_drm.modeset=1
  nvidia_drm.fbdev=1` toevoegen, GRUB/initramfs bijwerken en rebooten.
- **Test:** `hyprctl version`, `bspwm -v`, `command -v quickshell`.
- **Klaar wanneer:** pakketten aanwezig zijn en de NVIDIA-status bekend is.

**Uitgevoerd 2026-12-01:**

- `packages.txt` en `scripts/install-packages.sh` aangemaakt; alle 24 pakketten
  geïnstalleerd via `pkexec` (apt-log:
  `~/.local/state/simterlinux/stap-1.log`).
- Aanwezig: Hyprland 0.57.2, BSPWM 0.9.12, picom 13, Quickshell 0.3.2.
  `hyprctl version` meldt alleen dat Hyprland niet draait (verwacht op X11).
- NVIDIA: driver 550.163.01, kernel 7.3.6+deb14-amd64. `nvidia_drm.modeset`
  stond op `N`; GRUB is aangepast aan
  `quiet nvidia_drm.modeset=1 nvidia_drm.fbdev=1`, initramfs en GRUB zijn
  bijgewerkt. Back-up: `/etc/default/grub.bak-simterlinux-2026-12-01`.
  Details: `docs/nvidia-status.md`.
- **Afgerond 2026-12-02:** na de reboot gaf
  `cat /sys/module/nvidia_drm/parameters/modeset` `Y`; zie de 620-sectie
  hieronder.

**Opnieuw uitgevoerd 2026-12-01, na de zwarte-schermrollback:**

- De root-subvolume `@` is teruggezet vanuit een Timeshift-snapshot van vóór de
  GRUB-wijziging; `/home` is een aparte subvolume en bleef intact. Daardoor
  waren de 24 pakketten weer weg en stond GRUB terug op alleen `quiet`.
- Stap 0 gecontroleerd: back-ups in `~/.config/simterlinux/backup-2026-12-01/`,
  mappenstructuur, Git en `scripts/dev-link.sh --dry-run` zijn ongewijzigd in
  orde. Geen herstel nodig.
- `scripts/install-packages.sh` opnieuw gedraaid: 24/24 pakketten `ok`
  (Hyprland 0.57.2, BSPWM 0.9.12, picom 13; Quickshell 0.3.2 staat in
  `~/.local`). Log: `~/.local/state/simterlinux/stap-1.log`.
- **Oorzaak zwart scherm gevonden:** de drie mislukte boots (21:11:58,
  21:14:50, 21:19:16) bevatten alle een kernel-oops: NULL-deref in
  `drm_gem_lock` via `drm_fbdev_ttm_helper_fb_dirty` zodra `fbcon` op
  `nvidia-drmdrmfb` overschakelt. `nvidia_drm.fbdev=1` is in driver 550
  EXPERIMENTEEL en botst met kernel 7.3.6; `nvidia_drm.modeset=1` is niet de
  schuldige. Volledige analyse: `docs/nvidia-status.md`.
- **Correctie (2026-12-02 toegepast):**
  `scripts/enable-nvidia-modeset.sh` zet `nvidia_drm.modeset=1` én
  `nvidia_drm.fbdev=0`, maakt een back-up, werkt initramfs/GRUB bij en is
  idempotent. De 620-driver heeft `fbdev` standaard aan; expliciet `fbdev=0`
  houdt de console-overname uit die onder 550 crashte.
- **Niet meer doen:** `nvidia_drm.fbdev=1` op driver 550 + kernel 7.3.6.

**Driver-upgrade 2026-12-02:**

- Debian sid levert nog 550.163.01; NVIDIA's officiële CUDA-repository voor
  Debian 13 levert **620.70.10-1**. Die is geïnstalleerd met
  `scripts/install-nvidia-driver.sh`, inclusief keyring, 620-pinning, open
  kernelmodule en `nvidia-driver-cuda` (voor `nvidia-smi`).
- DKMS bouwt `nvidia/620.70.10` voor `7.3.6+deb14-amd64` én
  `6.12.118+deb13-amd64`; beide modules zijn aanwezig.
- `/etc/modules-load.d/simterlinux-nvidia.conf` laadt `nvidia`,
  `nvidia-modeset` en `nvidia-drm` bij het opstarten. De oude 550-pakketten
  deden dat via een bestand dat bij de overgang verdween.
- `/etc/modprobe.d/nvidia.conf` is hersteld (de oude alternatives lieten een
  `.dpkg-new` achter); `nouveau`/`nova-core` zijn geblacklist.
- GRUB: `quiet nvidia_drm.modeset=1 nvidia_drm.fbdev=0`; initramfs en
  `grub.cfg` zijn bijgewerkt.
- Back-up: `/var/backups/simterlinux/nvidia-20261202-162657/`;
  Timeshift-snapshot vóór de upgrade: `2026-12-02_16-27-00`.
- **Eerste 620-boot (2026-12-02):** zwart scherm met alleen de muiscursor.
  De LXQt-sessie liep wel, maar Xorg kon `glxserver_nvidia` niet laden: in `@`
  ontbrak de symlink
  `libglxserver_nvidia.so -> libglxserver_nvidia.so.620.70.10`. Die is
  hersteld; `scripts/install-nvidia-driver.sh` controleert hem nu ook.
- **Afgerond 2026-12-02:** de reboot is geslaagd; `modeset=Y`, `fbdev=N`,
  `nvidia-smi` meldt 620.70.10 en `glxinfo -B` meldt
  “4.6.0 NVIDIA 620.70.10”. Zie `docs/nvidia-status.md`.

### Stap 2 — QML-fundament
**Resultaat:** minimale balk-shell, statisch donker palet, gedeelde
UI-bouwstenen.

- Bestanden: `Theme.qml`, `Config.qml`, `Module.qml`, `Divider.qml`,
  `IconButton.qml`, `PopupBase.qml`, minimale `shell.qml`.
- `//@ pragma IconTheme Papirus-Dark`.
- Testmodus `SIMTER_TEST=1`: geen exclusive zone, zodat de LXQt-sessie niet
  verspringt.
- **Test:** `quickshell -p config/quickshell/bar` op X11; één screenshot;
  geen QML-fouten.
- **Klaar wanneer:** de lege balk zichtbaar is op 150% schaal.

**Uitgevoerd 2026-12-01:**

- Bestanden aangemaakt: `lib/Theme.qml`, `lib/Config.qml`, `lib/Divider.qml`,
  `lib/IconButton.qml`, `lib/PopupBase.qml`, `lib/qmldir`, `bar/Module.qml`
  en `bar/shell.qml`.
- `Theme.qml` bevat alle kleurrollen uit `docs/architecture.md`, helpers
  `alpha`/`darken`/`lighten`, layoutconstanten en leest optioneel
  `~/.config/simterlinux/palette.json`; zonder palet geldt het statische
  donkere palet.
- `Config.qml` leest/schrijft `~/.config/simterlinux/settings.json`, vult
  ontbrekende sleutels met de defaults uit de architectuur, valideert
  getallen en heeft `set("bar.height", …)` voor de latere instellingenwidget.
  Schrijven maakt de configmap zo nodig aan. Getest: bestand wordt aangemaakt
  met de defaults; `loaded` wordt daarna `true` en een tweede wijziging komt
  direct door.
- `Module`, `Divider`, `IconButton` en `PopupBase` zijn minimale bouwstenen;
  `PopupBase` ankert aan een balkitem, sluit op Escape of focusverlies en
  houdt via `exclusiveGroup.currentPopup` één popup tegelijk open.
- **Importbeperking Quickshell 0.3.2:** imports buiten de config-root worden
  geblokkeerd (`qs-blackhole`). Daarom staat in `bar/` de relatieve symlink
  `lib -> ../lib`; `shell.qml` importeert die als `"lib"`. Zowel
  `quickshell -p config/quickshell/bar` als `quickshell -c simter-bar`
  (na `scripts/dev-link.sh`) werkt daarmee.
- `scripts/dev-link.sh` voor het eerst echt uitgevoerd: `simter-bar` en `lib`
  zijn naar `~/.config/quickshell/` gekoppeld; de LXQt-panelconfig en de
  Bluetooth-map zijn niet aangeraakt.
- **Test:** `SIMTER_TEST=1 quickshell -p config/quickshell/bar` en
  `SIMTER_TEST=1 quickshell -c simter-bar`: `Configuration Loaded`, geen
  QML-fouten. Het paneelvenster meet 3840×75 px: 50 logische px
  (34 balk + 2×8 marge) × 1,5 schaal. In testmodus is `exclusiveZone` 0, dus
  de LXQt-panel bleef onderaan staan. Screenshot (tijdelijk):
  `/tmp/opencode/stap2-balk.png`.
- **Klaar wanneer:** gehaald — de lege donkere balk met plaatsaanduiding is
  zichtbaar op 150% schaal.

### Stap 3 — Balklayout, klok en werkbladen
**Resultaat:** links/midden/rechts-indeling, klok en 10 werkbladen met
Hyprland- en BSPWM-backend.

- Bestanden: `Bar.qml`, `Clock.qml`, `Workspaces.qml`, `BspwmBackend.qml`,
  `HyprlandBackend.qml`.
- Hyprland-import alleen in het Hyprland-bestand, zodat X11 niet crasht.
- BSPWM via `bspc subscribe`/`bspc query`; Hyprland via
  `Quickshell.Hyprland`.
- **Test:** X11-screenshot; klok loopt; klikken op werkbladen crasht niet.
- **Klaar wanneer:** de balk de gewenste indeling en scheiding heeft.

**Uitgevoerd 2026-12-01:**

- Bestanden aangemaakt: `bar/Bar.qml`, `bar/Clock.qml`, `bar/Workspaces.qml`,
  `lib/WorkspaceBackend.qml`, `lib/BspwmBackend.qml`,
  `lib/HyprlandBackend.qml`; `bar/shell.qml` herschreven en `lib/qmldir`
  uitgebreid.
- `Bar.qml` is het `PanelWindow`: zwevend, 34 px hoog met 8 px marge,
  linker werkbladgroep, gecentreerde klok met scheidingslijnen en een
  tijdelijke “Simterlinux”-plaatsaanduiding rechts. In testmodus blijft
  `exclusiveZone` 0.
- `Clock.qml` toont `HH:mm` en de Nederlandse datum (bijv. `di 1 dec`) en
  ververst elke seconde. De kalenderpopup is bewust teruggetrokken: een
  `PopupWindow` krijgt op X11 geen toetsenbordfocus (Escape kwam in de
  terminal terecht). `PopupBase` wordt bij stap 4 herzien naar een focusbare
  `PanelWindow`.
- Backendkeuze in `shell.qml` op basis van `HYPRLAND_INSTANCE_SIGNATURE`,
  `BSPWM_SOCKET` en `XDG_CURRENT_DESKTOP`/`XDG_SESSION_DESKTOP`/
  `DESKTOP_SESSION`; `SIMTER_WM=bspwm|hyprland` forceert een backend voor
  tests. Zonder WM gebruikt `Workspaces.qml` tien statische werkbladen.
- De schakelfunctie heet `activate()` in plaats van `focus()`: `Item` heeft
  al een `focus`-eigenschap, waardoor een functie met die naam niet
  aanroepbaar was (opgelost na de eerste kliktest).
- `BspwmBackend.qml` leest namen, focus en bezette desktops met
  `bspc query` en ververst op `bspc subscribe report`; zonder draaiende BSPWM
  degradeert hij naar tien lege werkbladen en probeert hij het abonnement
  elke 5 s opnieuw.
- `HyprlandBackend.qml` gebruikt `Hyprland.workspaces.values`,
  `Hyprland.focusedWorkspace` en `Hyprland.dispatch("workspace N")`; het is
  het enige bestand met een Hyprland-import en wordt alleen onder Hyprland
  geladen.
- **Test:** `SIMTER_TEST=1 quickshell -p config/quickshell/bar` →
  3840×75 px, geen QML-fouten, klok `21:56 di 1 dec`, LXQt-panel bleef
  onderaan. Screenshot (tijdelijk): `/tmp/opencode/stap3-balk.png`.
  Een synthetische klik op werkblad 4 logde
  “testmodus, werkblad 4 heeft geen WM-backend”; het proces bleef leven.
- `SIMTER_TEST=1 SIMTER_WM=bspwm`: backend laadt en overleeft zonder
  draaiende BSPWM (geen QML-fouten). `SIMTER_WM=hyprland`: laadt met alleen
  de verwachte waarschuwing dat `HYPRLAND_INSTANCE_SIGNATURE` ontbreekt.
- **Klaar wanneer:** gehaald — de balk heeft de linker/midden/rechterindeling
  met scheiding, een lopende klok en tien werkbladen.

### Stap 4 — System tray en Bluetooth
**Resultaat:** tray met SNI-iconen en de bestaande Bluetooth-popup in de balk.

- Bestanden: `Tray.qml`, `config/quickshell/lib/BluetoothPopup.qml`,
  aangepaste `config/quickshell/bluetooth/shell.qml`.
- De LXQt-autostart blijft werken; de popup wordt gedeeld.
- **Test:** LXQt Bluetooth-widget opent nog; in de testbalk opent de popup,
  scant en toont apparaten; tray-iconen verschijnen.
- **Klaar wanneer:** zowel LXQt als de nieuwe balk Bluetooth kunnen bedienen.

**Uitgevoerd 2026-12-01:**

- `bar/Tray.qml` toegevoegd: leest `SystemTray.items`, toont de SNI-iconen en
  geeft linksklik (`activate`), rechtsklik (`QsMenuAnchor`), middenklik
  (`secondaryActivate`) en scrollen door aan het tray-item. In de testbalk
  verschenen 4 tray-iconen; de teller wordt in de log gemeld.
- `lib/BluetoothPopup.qml` toegevoegd: de bestaande Bluetooth-widget is
  overgezet naar een gedeelde popup met `Theme`-kleuren. De bestaande logica
  (adapter aan/uit, zoeken, koppelen via `bluetoothctl`, trust en automatisch
  herverbinden) is behouden. Nieuwe eigenschappen `barIcon`, `barTooltip` en
  `connectedCount` leveren het balkicoon; `toggleScan()` en `pairDevice()` zijn
  als functies beschikbaar voor de host en IPC.
- `lib/PopupBase.qml` herzien van `PopupWindow` naar een focusbare
  `PanelWindow`: positie onder het balkitem via `mapToItem`, terugval
  rechtsonder voor de losse LXQt-widget, Escape/focusverlies sluiten, één popup
  per exclusieve groep. De `PopupWindow`-variant kreeg op X11 geen
  toetsenbordfocus.
- `bar/Bar.qml`: rechtergroep bevat nu de tray, een Bluetooth-icoonknop (status
  volgt de adapter/verbinding) en de tijdelijke “Simterlinux”-tekst. De popup
  hangt aan die knop. `bar/shell.qml` kreeg een `IpcHandler` (`simter`) met
  `toggleBluetooth`, `scanBluetooth` en `closePopups` voor tests en latere
  bediening.
- `bluetooth/shell.qml` is nu een dunne host rond `Lib.BluetoothPopup` met
  dezelfde IPC-target `bluetooth` en functies (`toggle`, `open`, `close`,
  `scan`, `pairDevice`). De map heeft de relatieve symlink `lib -> ../lib` en
  een korte README. `scripts/dev-link.sh` koppelt sinds deze stap ook
  `~/.config/quickshell/bluetooth` aan de repo; de bestaande map is geback-upt
  in `~/.config/simterlinux/backup-dev-link-20261201-222944/quickshell/bluetooth`.
- **Test:** `SIMTER_TEST=1 quickshell -p config/quickshell/bar` → tray meldt
  4 items, geen QML-fouten. Via IPC de popup geopend: 360×312 px (testschaal
  1.0; de echte sessie gebruikt 150%), direct onder de Bluetooth-knop, met de
  twee gekoppelde apparaten. `scanBluetooth` gaf `Discovering: yes` en 6
  apparaten in de lijst. Sluiten via IPC zette het venster op `IsUnMapped`.
- **LXQt-test:** na het koppelen van de symlink de widget opnieuw gestart met
  `quickshell-bluetooth -n`; de bestaande paneelknop opent de gedeelde popup
  (540×468 px op 150%, rechtsonder boven de LXQt-panel) en de apparatenlijst
  werkt. Geen wijzigingen aan `~/.config/lxqt/` of de autostart.
- **Klaar wanneer:** gehaald — zowel de LXQt-widget als de nieuwe balk openen
  dezelfde Bluetooth-popup; tray-iconen verschijnen in de balk.

### Stap 5 — Weer Eindhoven en updatetracker
**Resultaat:** compacte weerwidget en updatebadge met popups.

- Bestanden: `scripts/simter-update-check`, `Weather.qml`, `Updates.qml`.
- Weer: Open-Meteo, 51.4416/5.4697, tijdzone Europa/Amsterdam, 15 min
  verversen, cache/offline-fallback.
- Updates: apt-count + security-count + pakketlijst; 30 min verversen.
  “Updaten” opent qterminal met
  `sudo apt update && sudo apt full-upgrade`.
- **Test:** script-uitvoer met `head -c`; weer-JSON via curl; balk toont
  waarden; offline geeft geen crash.
- **Klaar wanneer:** beide widgets zonder netwerk netjes degraderen.

**Uitgevoerd 2026-12-02:**

- `scripts/simter-update-check` toegevoegd: leest met
  `apt-get -s upgrade` de lokale apt-lijsten (geen root/netwerk), parseert
  `Inst`-regels naar naam, nieuwe versie en of de origin “security” bevat, en
  schrijft compacte JSON (`timestamp`, `count`, `security`, `packages`,
  `error`). `--count` geeft `totaal security`; bij een apt-fout blijft de JSON
  geldig en eindigt het script met 0.
- `bar/Weather.qml` toegevoegd: compacte balkweergave (icoon + temperatuur) en
  een popup met conditie, gevoelstemperatuur, min/max, wind, vochtigheid en
  neerslag. Open-Meteo met de coördinaten uit `Config.weather`, tijdzone
  `Europe/Amsterdam`, verversing elke `refreshMinutes` (15). De laatste goede
  respons staat in `~/.cache/simterlinux/weather.json`; bij een netwerkfout
  blijven die waarden staan met “Offline · cache van HH:mm”. Zonder cache
  toont de balk `--°` en de popup een nette melding. `SIMTER_WEATHER_URL`
  forceert een andere URL voor offline-tests.
- `bar/Updates.qml` toegevoegd: balkbadge met icoon en aantal, popup met
  aantal, security-aantal, pakketlijst en de knoppen “Vernieuwen” en
  “Updaten”. “Updaten” start qterminal met
  `sudo apt update && sudo apt full-upgrade`. Het script wordt gevonden via
  `SIMTER_UPDATE_SCRIPT`, anders het repo-pad (ook via de symlink onder
  `~/.config`) en daarna `~/.local/bin`; ontbreekt het of is de uitvoer
  ongeldig, dan blijft de widget staan met een foutmelding.
- `bar/Bar.qml`: weer en updates in de rechtergroep, één gedeelde
  popupgroep voor Bluetooth/weer/updates, en functies voor openen, sluiten en
  verversen. `bar/shell.qml` kreeg IPC-functies `toggleWeather`,
  `refreshWeather`, `toggleUpdates`, `refreshUpdates`, `weatherInfo` en
  `updatesInfo` (de info-functies loggen hun JSON voor tests).
- **Test:** script met echte apt-lijsten gaf `0 0` en geldige JSON; met een
  nep-`apt-get` (3 pakketten, 1 security) gaf het script `3 1` en de juiste
  pakketlijst. Open-Meteo via curl gaf geldige JSON; de balk logde
  “9°, Bewolkt”. De popups maten 504×486 px (weer) en 570×630 px (updates) op
  150%; de gedeelde groep sloot de weerpopup toen updates opende. Offline met
  cache: waarden bleven staan met `stale=true` en status “Offline · cache van
  15:24”; offline zonder cache: `hasData=false`, `--°`, geen crash. Een
  script met ongeldige uitvoer gaf `error="Kon de update-status niet lezen"`
  zonder crash. Ook `quickshell -c simter-bar` vond het repo-script via de
  symlink. Logs: `~/.local/state/simterlinux/stap-5*.log`.
- **Klaar wanneer:** gehaald — beide widgets werken met data en degraderen
  zonder netwerk of geldige update-uitvoer naar een leesbare melding.

### Stap 6 — Volume, netwerk en powermenu
**Resultaat:** PipeWire-volume, netwerkstatus en power-popup.

- Bestanden: `Volume.qml`, `Network.qml`, `PowerMenu.qml`.
- Volume via Quickshell Pipewire, met `wpctl` als fallback.
- Netwerk via Quickshell Networking, met `nmcli`/`ip` als fallback.
- Power: vergrendelen (`hyprlock`/`i3lock`), slaapstand, afmelden
  (`hyprctl dispatch exit`/`bspc quit`), herstarten, afsluiten.
  Bevestiging bij de laatste drie.
- **Test:** volume wijzigen, netwerkicoon, popup openen; destructieve acties
  alleen met testvlag.
- **Klaar wanneer:** de drie widgets werken zonder UPower-afhankelijkheid.

**Uitgevoerd 2026-12-02:**

- `bar/Volume.qml` toegevoegd: icoon en percentage in de balk, popup met
  schuifregelaar en mute-knop, scrollen op het icoon past 5% aan. Primair
  Quickshell `Pipewire.defaultAudioSink`; als die node geen eigen volume
  meldt (de bluetooth-route meldt 0 terwijl WirePlumber 44% kent), gebruikt de
  widget automatisch `wpctl get-volume`/`set-volume`/`set-mute`. De
  wpctl-opdrachten lopen via een wachtrij en verouderde uitlezingen mogen een
  net gezette waarde niet overschrijven.
- `bar/Network.qml` toegevoegd: icoon voor wifi, bekabeld of offline, popup
  met status, type, interface, netwerk, IP en (bij wifi) signaal. Primair
  `Quickshell.Networking`; omdat die module hier geen apparaten ziet en
  NetworkManager `enp4s0` als unmanaged meldt, valt de widget terug op
  `nmcli` + `ip -brief -4 addr` (elke 5 s). Daarmee toont hij de echte
  bekabelde verbinding en `192.168.1.145`.
- `bar/PowerMenu.qml` toegevoegd: vergrendelen, slaapstand, afmelden,
  herstarten en afsluiten. De laatste drie vragen om bevestiging in de popup.
  Commando's per sessie: `hyprlock`/`hyprctl dispatch exit` onder Hyprland,
  `i3lock`/`bspc quit` onder BSPWM, `lxqt-leave --logout` zonder WM, en
  `systemctl suspend|reboot|poweroff`. In testmodus worden acties geweigerd;
  `SIMTER_ALLOW_POWER=1` heft dat op en `SIMTER_POWER_DRYRUN=1` logt alleen de
  commando-regel.
- `bar/Bar.qml`: volume en netwerk in de rechtergroep, powermenu helemaal
  rechts; de tijdelijke “Simterlinux”-plaatsaanduiding is weg. Nieuwe functies
  voor openen/sluiten, volume, netwerk en power. `bar/shell.qml` kreeg IPC voor
  `toggleVolume`, `setVolumePercent`, `toggleMute`, `refreshNetwork`,
  `toggleNetwork`, `togglePower`, `powerAction`, `volumeInfo`,
  `networkInfo` en `powerInfo`; de balk krijgt nu ook `sessionKind`.
- **Test:** volume 44% → 60% → 44% en mute aan/uit via IPC, telkens
  gecontroleerd met `wpctl get-volume`; twee snelle wijzigingen (60%, 40%)
  eindigden correct op 40%. Popups maten 510×336 px (volume), 540×450 px
  (netwerk) en 480×516 px (power) op 150%; de gedeelde popupgroep sloot de
  vorige popup. Netwerk meldde `ethernet · Bekabeld · 192.168.1.145`. De
  power-bevestiging zette `pending=shutdown` en voerde pas na bevestiging uit;
  in testmodus werd “Afsluiten geweigerd” gelogd. Met
  `SIMTER_ALLOW_POWER=1 SIMTER_POWER_DRYRUN=1` zijn de commando's voor BSPWM
  (`i3lock`, `bspc quit`) en Hyprland (`hyprlock`, `hyprctl dispatch exit`)
  gecontroleerd zonder ze uit te voeren. Ook `quickshell -c simter-bar` werkt;
  geen QML-fouten. Logs: `~/.local/state/simterlinux/stap-6*.log`.
- **Klaar wanneer:** gehaald — de drie widgets werken zonder UPower of een
  actieve WM en degraderen naar wpctl, nmcli/ip of een geblokkeerde actie.

### Stap 7 — Wallpaper/palette-engine en instellingen Thema/Balk
**Resultaat:** kleuren uit wallpaper, wallpaperkeuze en de eerste twee
instellingentabs.

**Uitgevoerd 2026-12-02:**

- `lib/Palette.qml` toegevoegd als singleton. Het leest
  `Config.wallpaper`; zonder keuze zoekt het de standaard Debian-wallpaper
  (`ceratopsian`) via `find`/`realpath`. `ColorQuantizer` (diepte 4,
  rescale 96) bepaalt de dominante kleuren. Daaruit worden achtergrond,
  surfaces, randen, tekst en een accent met voldoende contrast afgeleid.
  Het resultaat gaat meteen naar `Theme.applyPalette()` en wordt als
  `~/.config/simterlinux/palette.json` bewaard.
- `Theme.qml` kreeg `applyPalette()`. De bestandswatcher bleek na een
  atomische vervanging van `palette.json` niet betrouwbaar af te gaan;
  daarom geeft `Palette` het nieuwe palet direct door. De statische
  fallback blijft werken als er geen bruikbaar palet is.
- `bar/SettingsPopup.qml` toegevoegd: instellingenknop in de balk en een
  popup met een zijbalk en de tabs **Thema** en **Balk**.
  - Thema: wallpaper-thumbnails uit `/usr/share/wallpapers`,
    `/usr/share/desktop-base/*-theme/wallpaper` en
    `~/Pictures`/`~/Afbeeldingen`/`~/Wallpapers`/`~/.local/share/wallpapers`;
    “Bladeren…” opent zenity; keuze markeren; accent uit wallpaper aan/uit;
    fallbackaccent uit zes kleuren; paletvoorbeeld en “Palet opnieuw”.
  - Balk: boven/onder, zwevend, hoogte 24–64 px, marge 0–32 px,
    doorzichtigheid 40–100% en widgets aan/uit (behalve de
    instellingenknop zelf, zodat die bereikbaar blijft).
- `scripts/set-wallpaper` toegevoegd: `--list` geeft één geschikte
  afbeelding per thema (grootste liggende resolutie, incl. SVG),
  `--default` geeft de Debian-standaard en een pad past de wallpaper toe.
  Onder X11 gebruikt het `feh --bg-fill --no-fehbg`, onder Hyprland
  `hyprpaper`. Het script schrijft nooit naar `~/.config/lxqt` of
  `~/.config/pcmanfm-qt`; `SIMTER_WALLPAPER_DRYRUN=1` logt alleen.
- `bar/Bar.qml`: boven/onder-positie, zwevend/niet-zwevend, tray- en
  instellingenzichtbaarheid via `Config`; de instellingenknop staat naast
  de powermenu. `bar/shell.qml` kreeg IPC voor `toggleSettings`,
  `setWallpaper(path)` en `settingsInfo`.
- **Test:** `Palette` las de 2520×1080-ceratopsian-SVG en schreef een
  palet (accent `#509ecd`); na een klik op de emerald-thumbnail veranderde
  `settings.json` naar het emerald-pad en werd het accent `#2acbf4`, na
  homeworld `#4158dd`. Met “Accent uit wallpaper” uit werd
  `fallbackAccent` gebruikt; een groene swatch gaf `#4caf7d` en daarna
  weer het wallpaperaccent. “Balk” wijzigde positie (boven/onder),
  zwevend, hoogte 34→42→34 px en de weer-widget aan/uit, telkens direct
  zichtbaar en in `settings.json`. “Bladeren…” opende zenity. Zowel
  `quickshell -p config/quickshell/bar` als `quickshell -c simter-bar`
  werken; geen QML-fouten. Logs: `~/.local/state/simterlinux/stap-7*.log`
  en `~/.local/state/simterlinux/wallpaper.log`.
- **Klaar wanneer:** gehaald — de balk en alle popups nemen direct de
  kleuren van de gekozen wallpaper over; wallpaper, thema en balk zijn
  vanuit de instellingenwidget te wijzigen.

### Stap 8 — Hyprland-configuratie
**Resultaat:** volledige Hyprland-config.

- Bestanden: `config/hypr/hyprland.lua`, `config/hypr/conf.d/*.lua`,
  `hyprpaper.conf`, `hypridle.conf`, `hyprlock.conf`; de runtime-bestanden
  `generated/theme.lua` en `generated/monitor.lua` (niet in Git).
- 150%-monitor, NVIDIA-env, gaps, ronding, blur, sneltoetsen, autostart van
  balk/hyprpaper/hypridle/hyprlock/hyprpolkitagent/fnott/cliphist.
- **Test:** config-syntax/`Hyprland --verify-config`; echte test in stap 12.
- **Klaar wanneer:** de config statisch valide is en de NVIDIA-vereisten
  gedocumenteerd zijn.

**Uitgevoerd 2026-12-02:**

- Eerst de reboot-verificatie afgerond: `nvidia_drm.modeset=Y`,
  `nvidia_drm.fbdev=N`, `nvidia-smi` 620.70.10 en `glxinfo -B` met
  “4.6.0 NVIDIA 620.70.10”. De 620-driver werkt.
- **Lua in plaats van hyprlang:** Hyprland 0.57.2 verkiest `hyprland.lua`
  boven `hyprland.conf` (sinds 0.55; de oude syntax verdwijnt na enkele
  releases). De config is daarom in Lua geschreven. `hyprland.lua` bepaalt
  de configmap uit het pad van het bestand zelf en laadt daarna
  `generated/theme.lua`, `generated/monitor.lua` en `conf.d/*.lua`.
- `conf.d/environment.lua`: Wayland/Qt-variabelen (geen `QT_SCALE_FACTOR`,
  want de monitor schaalt al 150%) en NVIDIA-variabelen
  (`LIBVA_DRIVER_NAME`, `__GLX_VENDOR_LIBRARY_NAME`, `GBM_BACKEND`,
  `NVD_BACKEND`).
- `hyprland.lua` schaalt elke monitor met een catch-all
  `preferred/auto/1.5`, zodat ook zonder `generated/monitor.lua` alles op
  150% staat; de NVIDIA-connector heet in sysfs `HDMI-A-3`, maar een vaste
  naam volgt in stap 10/12 na `hyprctl monitors`.
- De standaardwaarden voor accent, randen, gaps en rounding (gelijk aan het
  donkere Theme-palet) staan in `hyprland.lua`; `generated/theme.lua` is
  optioneel en wordt door stap 10 geschreven.
- `conf.d/general.lua`: gaps 5/12, rand 2 px, rounding 8, gradient-rand in
  het accent, blur, schaduw, dwindle en korte animaties.
- `conf.d/input.lua`: `us`-layout (gelijk aan de X11-instelling), touchpad
  met tap-to-click en een drietingergebaar voor werkbladen.
- `conf.d/binds.lua`: Super+Enter/qterminal, Super+E/pcmanfm-qt,
  Super+R/wofi, vensteracties, focus/verplaatsen, werkbladen 1–10,
  scrollen, speciaal werkblad, muis-drag/resize, Print en Super+Shift+S
  voor schermafdrukken naar het klembord, Super+L vergrendelen,
  Super+Shift+R herladen en de volumetoetsen via wpctl. Destructieve acties
  blijven in het powermenu van de balk.
- `conf.d/rules.lua`: maximaliseren negeren, XWayland-sleepfix,
  hyprland-run en zwevende dialoogvensters (pavucontrol,
  nm-connection-editor, blueman).
- `conf.d/autostart.lua`: hyprpaper, hypridle, hyprpolkitagent, fnott, twee
  cliphist-watchers en `quickshell -c simter-bar`.
- `hyprpaper.conf` met de Debian-standaardwallpaper als startwaarde,
  `hypridle.conf` (lock na 5 min, DPMS uit na 5,5 min, slaapstand na 30
  min) en `hyprlock.conf` in de donkere Simterlinux-kleuren.
- `docs/hyprland.md` beschrijft de Lua-keuze, bestandsopbouw,
  verificatiecommando, monitor/scaling, NVIDIA-vereisten, autostart,
  sneltoetsen en de rol van stap 10/11.
- `docs/architecture.md` bijgewerkt: gegenereerde Hyprland-bestanden heten
  nu `theme.lua` en `monitor.lua`.
- **Test:** `Hyprland --verify-config -c config/hypr/hyprland.lua` geeft
  `config ok` (exit 0), zowel vanuit de repo, met een absoluut pad als via
  een nagebootste `~/.config/hypr`-symlink. Een fout pad in een
  `conf.d`-bestand werd door de loader netjes als Lua-fout gemeld; een
  ontbrekend `generated`-bestand is niet fataal. `hypridle -c` leest de
  config en registreert de drie listeners (300/330/1800 s) voordat het
  zonder Wayland stopt. `hyprlock` en `hyprpaper` hebben een draaiende
  compositor nodig; die controle volgt in stap 12.
- **Klaar wanneer:** gehaald — de config is statisch valide en de
  NVIDIA-vereisten staan in `docs/hyprland.md` en `docs/nvidia-status.md`.

### Stap 9 — BSPWM-configuratie
**Resultaat:** volledige BSPWM-desktop.

- Bestanden: `config/bspwm/bspwmrc`, `config/bspwm/sxhkdrc`,
  `config/picom/picom.conf`, `config/bspwm/Xresources`,
  `config/bspwm/simterlinux-session`.
- 10 desktops, gaps, borders, floating-regels, autostart, paddings voor de
  zwevende balk.
- Dezelfde sneltoetsen als Hyprland, vertaald naar `bspc`.
- **Test:** `sh -n`, `sxhkd -c` syntax, picom-config; echte test in stap 12.
- **Klaar wanneer:** de sessie statisch valide is.

**Uitgevoerd 2026-12-02:**

- `config/bspwm/bspwmrc` toegevoegd: tien desktops (`1`…`10`), gaps,
  randbreedte, focus-/randkleuren, monocle-instellingen, floating-regels
  voor pavucontrol, nm-connection-editor, blueman, de polkit-agent en
  zenity. De buitenmarges worden met `top/right/bottom/left_padding`
  nagebootst; de balkzijde krijgt `balkhoogte + 2×marge + gapsOut` (default
  62 px, boven of onder afhankelijk van `SIMTER_BAR_POSITION`; in stap 12
  gecorrigeerd naar 93 px door de sessieschaal mee te rekenen).
  `generated/theme.sh` wordt optioneel geladen en overschrijft de defaults.
- `config/bspwm/sxhkdrc` toegevoegd met dezelfde indeling als Hyprland:
  applicaties, vensteracties, focus/verplaatsen, tien werkbladen, scrollen,
  muisfocus, schermafdrukken (maim + xclip), vergrendelen/herladen en de
  mediatoetsen. Bewuste verschillen staan in `docs/bspwm.md`: geen Special
  workspace, geen cliphist (Wayland-only) en geen ingebouwde muisdrag.
- `config/bspwm/simterlinux-session` toegevoegd: zet
  `XDG_CURRENT_DESKTOP`/`XDG_SESSION_DESKTOP`, dezelfde 150%-schaal als
  LXQt (`QT_SCALE_FACTOR=1.5`, `GDK_SCALE=2`, `GDK_DPI_SCALE=0.75`) en start
  `bspwm -c config/bspwm/bspwmrc`.
- `config/picom/picom.conf` toegevoegd: glx, schaduw, fade,
  inactive-opacity 0.96, dual_kawase-blur en afgeronde hoeken. `bspwmrc`
  geeft de actuele `SIMTER_ROUNDING` via `picom --corner-radius` mee.
- `config/bspwm/Xresources` toegevoegd: donkere kleuren, `Xft.dpi: 144`
  (in stap 12 naar 96 gecorrigeerd wegens dubbele Qt-schaling),
  cursor en xterm-instellingen; `bspwmrc` laadt dit met `xrdb -merge`.
- Autostart met `pgrep`-guards: picom, sxhkd, dunst,
  lxqt-policykit-agent, xss-lock + i3lock, `quickshell -c simter-bar` en de
  wallpaper uit `settings.json`. `scripts/set-wallpaper` kreeg daarvoor
  `--current` (leest `wallpaper` uit `settings.json`, anders de
  Debian-standaard).
- `docs/bspwm.md` beschrijft bestanden, sessiestart, werkbladen, paddings,
  de gegenereerde `theme.sh`-variabelen, sneltoetsen, verschillen met
  Hyprland, autostart, testcommando’s en de rol van stap 10/11.
- **Test:** `sh -n config/bspwm/bspwmrc`, `bash -n simterlinux-session` en
  `bash -n scripts/set-wallpaper` slagen; `xrdb -n -merge` verwerkt de
  X-resources zonder fouten; `picom --config … --diagnostics` eindigt met
  exit 0 en leest de config; `sxhkd -c …` blijft draaien tot de timeout
  (alleen “already grabbed”-meldingen door de actieve LXQt-sessie);
  `scripts/set-wallpaper --current` kiest met lege instellingen de
  ceratopsian-default. Met stub-`bspc` gaf `bspwmrc` de verwachte waarden:
  `window_gap 5`, `border_width 2`, `top_padding 62`, `right/bottom/left
  padding 12` en `--corner-radius 8`; met een tijdelijke `theme.sh`
  (gaps 8/16, rand 3, rounding 12, balk 40/10) werd dat `top_padding 76`
  en `--corner-radius 12`.
- **Klaar wanneer:** gehaald — de BSPWM-sessie is statisch valide; de echte
  test volgt in stap 12.

### Stap 10 — Instellingen voor BSPWM en Hyprland — **klaar**
**Resultaat:** de overige instellingentabs en generated configs.

- [x] `SettingsPopup.qml` heeft naast **Thema** en **Balk** nu de tabs
  **BSPWM**, **Hyprland** en **Systeem**.
- [x] `scripts/simter-wm-settings` leest `settings.json` en `palette.json` en
  schrijft:
  - `config/hypr/generated/theme.lua` (accent, muted accent, randen, gaps,
    randbreedte en rounding);
  - `config/hypr/generated/monitor.lua` (optionele connector, modus, positie
    en schaal; leeg = commentaarregel en de catch-all blijft actief);
  - `config/bspwm/generated/theme.sh` (dezelfde waarden plus balkhoogte,
    balkmarge, balkpositie, tien desktops en `SIMTER_SCALING`).
- [x] De widget start het script gedebounced na iedere `settings.json`-
  wijziging en na een nieuw paletteaccent. Zo lopen de WM-kleuren mee met de
  wallpaper.
- [x] Live toepassen: `hyprctl eval` met `hl.config` voor gaps, randen,
  kleuren en rounding, en — als de connector aangesloten is — de monitorregel
  via `hl.monitor`; `bspc config` voor gaps, randen, kleuren en paddings.
  Zonder actieve WM worden de bestanden alleen voor de volgende login bewaard.
- [x] `simterlinux-session` leest `SIMTER_SCALING` uit `theme.sh` en zet
  `QT_SCALE_FACTOR`, `GDK_SCALE` en `GDK_DPI_SCALE`; de tab **Systeem**
  bewerkt die schaal en de verversingsintervallen van weer en updates.
- [x] `Config.qml` heeft defaults en validatie voor `wm.hyprland`
  (`output`, `mode`, `position`, `scale`).
- [x] IPC uitgebreid met `wmInfo`, `applyWmSettings`, `setIntSetting` en
  `setStringSetting` voor tests.
- **Test:** `Hyprland --verify-config -c config/hypr/hyprland.lua` geeft
  `config ok` met en zonder gevulde `monitor.lua`; `sh -n bspwmrc` en
  `bash -n simterlinux-session` slagen. Vanuit de testbalk (IPC) gaps 7/18,
  rand 3, rounding 12, balk 40 px onderaan, schaal 1,25 en monitor
  `HDMI-A-1` gezet: `theme.lua`, `monitor.lua` en `theme.sh` bevatten exact
  die waarden. Stub-`bspwmrc` gaf `top_padding 18`, `bottom_padding 74` en
  `--corner-radius`-invoer 12; de sessiewrapper gaf `QT=1.25 GDK=2
  GDK_DPI=0.625`. Stub-`bspc` en stub-`hyprctl` bevestigden de live
  commando’s (12 respectievelijk 7 regels). Daarna zijn de oorspronkelijke
  instellingen hersteld en de bestanden opnieuw gegenereerd.
- **Klaar wanneer:** gehaald — beide WM’s zijn via de widget in te stellen;
  de echte sessietest volgt in stap 12.

### Stap 11 — Installer, sessiekeuze en LXQt-behoud — **klaar**
**Resultaat:** definitieve `install.sh` en `uninstall.sh`.

- [x] `install.sh` in de repo: symlinks (standaard) of kopieën (`--copy`)
  naar `~/.config/{quickshell/simter-bar,quickshell/lib,quickshell/bluetooth,
  hypr,bspwm,picom}`.
- [x] Scripts als `~/.local/bin/simter-{set-wallpaper,wm-settings,
  update-check,bspwm-session,hyprland-session}`.
- [x] `bspwm-simterlinux.desktop` en `hyprland-simterlinux.desktop`, met
  `--system` naar `/usr/local/share/{xsessions,wayland-sessions}` en anders
  naar de gebruikersmap.
- [x] Nieuwe wrapper `config/hypr/simterlinux-session`; de BSPWM-wrapper
  bestond al. Beide zetten de sessie-identiteit; Hyprland schaalt via de
  compositor, BSPWM via `QT_SCALE_FACTOR`/`GDK_SCALE`.
- [x] `bspwmrc` zet dezelfde 150%-schaal als de sessie via het standaard
  `bspwm.desktop` start, zodat ook dat SDDM-item bruikbaar blijft.
- [x] Back-ups en een manifest in
  `~/.local/state/simterlinux/install/`; bestaande, correcte links krijgen
  `kept` en worden niet verwijderd.
- [x] `uninstall.sh` draait terug, inclusief `--system` en optioneel
  `--purge`; zonder manifest verwijdert het alleen herkenbare symlinks en
  sessiebestanden.
- [x] LXQt blijft intact: `~/.config/lxqt`, `~/.config/pcmanfm-qt` en
  `~/.config/autostart/quickshell-bluetooth.desktop` worden nooit
  geschreven.
- [x] `docs/install.md` toegevoegd; `docs/bspwm.md` en `docs/hyprland.md`
  bijgewerkt.
- **Test:** `bash -n` voor beide scripts en de wrappers, `sh -n` voor
  `bspwmrc`; dry-run op de echte home. In tijdelijke HOME’s: symlink- en
  kopieerinstallatie, herinstallatie zonder extra back-ups of
  manifestwijziging, en `uninstall.sh` met herstel van een bestaande
  `~/.config/hypr` en byte-for-byte gelijke LXQt-bestanden. Met een
  user-namespace en bind-mount op `/usr/local/share` zijn `--system` en
  `uninstall.sh --system` getest. Daarna echt geïnstalleerd: alle links,
  scripts en sessiebestanden aanwezig; `Hyprland --verify-config` geeft
  `config ok`, `picom --diagnostics` exit 0, de balk laadt via
  `quickshell -c simter-bar` en de LXQt-Bluetooth-host via
  `quickshell -c bluetooth`. De standaard-BSPWM-start geeft via `bspwmrc`
  `QT_SCALE_FACTOR=1.5`, `GDK_SCALE=2`, `GDK_DPI_SCALE=0.75`.
- **Klaar wanneer:** gehaald — installeren en terugdraaien werken zonder
  handwerk. De sessiebestanden staan na de gebruikersinstallatie in
  `~/.local/share/...`; `sudo ./install.sh --system` zet ze in
  `/usr/local/share/...` voor SDDM. De bestaande distributie-items werken
  intussen ook met de geïnstalleerde configuratie.

### Stap 12 — Eindtest en documentatie
**Resultaat:** bewezen desktop op X11, BSPWM en Hyprland + README.

- Test in huidige LXQt (balk los), daarna uitloggen → BSPWM → Hyprland.
- Checklist: 150%-scaling, geen overlap, klok, werkbladen, tray, Bluetooth,
  updates, weer, volume, netwerk, power, wallpaper/palette, instellingen,
  sneltoetsen.
- Problemen per stuk oplossen en committen.
- README met gebruik, sneltoetsen, probleemoplossing en rollback.
- **Klaar wanneer:** alle drie de sessies bruikbaar zijn en de rollback werkt.

**Stand op 2026-12-02:**

- [x] LXQt-testbalk: 4 tray-iconen, weer, 0 updates (na `apt full-upgrade`),
  volume 28%, netwerk `enp4s0`, klok, werkbladen en wallpaper/palet.
- [x] BSPWM in Xephyr (1920×1080, 150%): tien werkbladen, balk 1920×75,
  `top_padding=93`, `window_gap=8`, `border_width=3`, wallpaper, tray,
  qterminal met 18 px buitenmarge en geen overlap; werkbladwissel
  (1 → 3 → 5) volgt in de balk. Zonder en met picom gecontroleerd.
- [x] Opgelost: dubbele Qt-schaling door `Xft.dpi: 144` (nu 96); BSPWM
  schaalt gaps, randen, rounding en balkpadding nu met `SIMTER_SCALING`;
  ongeldige `presel_*_border_color`/`urgent_border_color` vervangen door
  `presel_feedback_color` (BSPWM 0.9.12).
- [x] `README.md` met gebruik, balk, instellingen, sneltoetsen,
  probleemoplossing, paden en rollback.
- [x] `Hyprland --verify-config` → `config ok`; de journal toont een
  Hyprland-start met `xdg-desktop-portal-hyprland` en de balk.
- [x] `hyprland-guiutils` geïnstalleerd (0.2.2-1+b2).
- [ ] Echte Hyprland-login visueel afwerken (balk, tray, Bluetooth,
  wallpaper, sneltoetsen) en zo nodig picom-alternatief controleren.

Logs en bewijs: `~/.local/state/simterlinux/stap-12-lxqt-bar2.log`,
`~/.local/state/simterlinux/wm-settings.log` en de tijdelijke screenshots
`/tmp/opencode/stap12-bspwm-*.png` (Xephyr).

### Stap 13 — Donker GTK- en Qt-thema — **klaar**
**Resultaat:** één donker palet voor de balk, GTK3/GTK4 en Qt.

- `scripts/simter-theme` leest `palette.json` en schrijft
  `~/.config/gtk-{3,4}.0/generated/simterlinux.css`. De statische
  `gtk.css` importeert dat bestand; `settings.ini` kiest Adwaita-dark en
  Papirus-Dark.
- De CSS definieert de klassieke GTK-kleurnamen én de libadwaita-namen,
  plus regels voor vensters, titelbalken, knoppen, invoervelden, lijsten,
  menu's, tabbladen, schuifbalken, schakelaars, selectievakjes,
  voortgangsbalken, tooltips, kalenders en zijbalken.
- Qt gebruikt `QT_QPA_PLATFORMTHEME=gtk3` en `QT_STYLE_OVERRIDE=Fusion` in
  BSPWM en Hyprland. Daardoor werkt dezelfde brug voor Qt5 én Qt6; de
  plugin leest dezelfde GTK-kleuren.
- `Palette.qml` start de generator na het schrijven van `palette.json`,
  met één uitgestelde run als er al een run bezig is. De installer
  installeert de GTK-mappen en het script en genereert de CSS meteen.
- `install.sh`, `uninstall.sh`, `packages.txt`, README, architectuur,
  installatiedocumentatie en [`docs/theming.md`](docs/theming.md) zijn
  bijgewerkt.

**Getest op 2026-12-02:**

- [x] `python3 -m py_compile`, `--paths`, `--dry-run`, echte run,
  idempotente tweede run (`Ongewijzigd`) en fallback zonder palette.json.
- [x] GTK3-CSS laadt met `Gtk.CssProvider` zonder parsefouten; een
  widgetproef met venster, titelbalk, knop, invoerveld, switch, selectie,
  voortgang en slider toont de verwachte donkere vlakken en het accent.
- [x] `gtk4-query-settings` laadt de GTK4-CSS zonder parsefouten; een
  `gtk4-builder-tool render` van dezelfde bedieningselementen toont
  hetzelfde donkere beeld.
- [x] Qt6 (PyQt6) met `gtk3` + `Fusion`: `Window #111215`,
  `Text #ececef`, `Highlight #5c77c1` bij het actuele palet; de widgetproef
  toont een donker venster met lichte invoervelden en knoppen.
- [x] QML-balk laadt met de nieuwe `Palette`-Process en schrijft bij een
  paletwissel de generated CSS; `simter-theme` verschijnt in
  `~/.local/state/simterlinux/theme.log`.
- [x] `install.sh --dry-run` toont de GTK-links en `simter-theme`; `bash -n`,
  `sh -n` en de bestaande QML-test blijven groen.

## Belangrijke risico’s

- **Hyprland + NVIDIA 620:** KMS/modeset moet kloppen. Gebruik
  `nvidia_drm.modeset=1 nvidia_drm.fbdev=0`; `fbdev=1` was onder 550 de
  crashbron en de 620-driver zet die optie standaard aan
  (zwart scherm, zie `docs/nvidia-status.md`). Let ook op de GLX-symlink
  `libglxserver_nvidia.so`; zonder die link start Xorg met Mesa-GLX en blijft
  het scherm zwart met alleen een cursor. Bij problemen: GRUB-regel
  tijdelijk aanpassen (beide `nvidia_drm.*` weghalen) of de
  Timeshift-snapshot van `@` terugzetten; `@home` blijft daarbij intact.
- **Hyprland 0.55+ gebruikt Lua:** `hyprland.lua` heeft voorrang op
  `hyprland.conf`; de oude hyprlang-syntax verdwijnt na enkele releases.
  Controleer een wijziging altijd met
  `Hyprland --verify-config -c config/hypr/hyprland.lua`. De config laadt
  `conf.d/*.lua` en `generated/*.lua` via het pad van `hyprland.lua` zelf.
- **hyprpaper en SVG:** de Debian-standaardwallpaper is een SVG.
  `scripts/set-wallpaper` geeft hem onder Hyprland aan hyprpaper.
  `hyprpaper` 0.8.5 is tegen `librsvg-2` gelinkt, dus SVG-rendering is
  ondersteund; de visuele bevestiging in een echte Hyprland-login staat nog
  open. Zo nodig converteert de installer of het script de wallpaper naar
  PNG.
- **Tray:** Quickshell ondersteunt SNI; heel oude XEmbed-only tray-apps
  verschijnen mogelijk niet. Menu’s lopen via `QsMenuAnchor` en hebben een
  werkende DBusMenu-implementatie van de app nodig.
- **Popups op X11:** `PopupWindow` kreeg geen toetsenbordfocus. Sinds stap 4 is
  `PopupBase` daarom een focusbare `PanelWindow` met eigen positie en
  expliciete sluitlogica (✕, toggle, Escape/focusverlies). Of Escape en
  klik-buiten werken blijft afhankelijk van de focus die de windowmanager
  geeft; de ✕-knop en het balkicoon werken altijd.
- **X11-struts:** BSPWM krijgt expliciete padding; niet vertrouwen op EWMH.
- **Wallpaper als SVG:** in stap 7 getest met de Debian-SVG’s; `ColorQuantizer`
  leest ze en levert bruikbare kleuren. Bij een onleesbaar bestand valt
  `Palette` na 5 s terug op het donkere palet met `fallbackAccent`.
- **Wallpaper onder LXQt:** de balk gebruikt `feh` en laat de
  pcmanfm-qt-config bewust met rust; bij een volgende LXQt-start kan het
  bureaublad zijn eigen wallpaper herstellen. Het palet in de balk volgt
  altijd de keuze in `settings.json`.
- **GTK-thema is gebruikersbreed:** `~/.config/gtk-{3,4}.0/gtk.css` geldt
  ook voor GTK-apps in LXQt. De LXQt-paneel- en Qt-configuratie blijven
  ongewijzigd; Qt-apps volgen het GTK-thema alleen in de BSPWM- en
  Hyprland-sessies via `QT_QPA_PLATFORMTHEME=gtk3`. Bij een handmatige
  GTK-themakeuze in LXQt kan de generated CSS die kleuren alsnog donker
  maken; verwijder dan tijdelijk de import of draai `uninstall.sh`.
- **Updates:** de teller gebruikt de apt-lijsten; zonder recente
  `apt update` kan hij 0 tonen. Daarom is er een verversknop.
- **Weer:** Open-Meteo kan onbereikbaar of traag zijn; de widget valt terug op
  `~/.cache/simterlinux/weather.json` en toont “Offline”. Zonder cache blijft
  `--°` staan. De widget probeert het na het verversingsinterval opnieuw.
- **Power:** lock/reboot/shutdown vereisen de juiste polkit/logind-rechten en
  een bevestiging in de UI.
- **Picom op NVIDIA:** de config is met `picom --diagnostics` gevalideerd
  (glx, dual_kawase), maar echte compositie volgt in stap 12. Bij flikkering
  of hoge latency: `backend = "xrender"` proberen of picom tijdelijk niet
  autostarten; BSPWM en de balk werken ook zonder compositor.
- **BSPWM-sneltoetsen in de testmodus:** sxhkd kan in de actieve LXQt-sessie
  “already grabbed”-meldingen geven. Dat is een botsing met LXQt, geen
  configuratiefout; in de echte BSPWM-sessie is sxhkd de enige grabber.

## Handige paden

- Project: `/home/simon/projecten/Simterlinux`
- Installer: `install.sh` / `uninstall.sh` (uitleg: `docs/install.md`)
- Quickshell-bron: `config/quickshell/bar`
- Gedeelde QML: `config/quickshell/lib`
- Bestaande Bluetooth-widget: `~/.config/quickshell/bluetooth`
- Hyprland: `~/.config/hypr`
- BSPWM: `~/.config/bspwm`
- Picom: `~/.config/picom`
- GTK3/GTK4: `~/.config/gtk-3.0`, `~/.config/gtk-4.0`
- Gegenereerde GTK-CSS: `~/.config/gtk-{3,4}.0/generated/simterlinux.css`
- Logs: `~/.local/state/simterlinux/` (o.a. `theme.log`)
- Installatiemanifest: `~/.local/state/simterlinux/install/manifest.tsv`
- Back-ups: `~/.config/simterlinux/backup-<datum>/`

## Herstartprompt

```text
Lees alleen PROGRESS.md en voer de eerstvolgende open stap uit.
Raak alleen de bestanden van die stap aan.
Stop na de verificatie, commit en werk PROGRESS.md bij.
```

## Wijzigingen

- 2026-12-01: `PROGRESS.md` aangemaakt; stap 0 gestart.
- 2026-12-01: stap 0 afgerond. Back-ups in
  `~/.config/simterlinux/backup-2026-12-01/`; Git-repo gestart; mappenstructuur,
  `docs/architecture.md`, `scripts/dev-link.sh` en `.gitignore` toegevoegd;
  commit `0d08e5b` — “stap 0: veilige basis”. LXQt-config ongewijzigd.
- 2026-12-01: stap 1 afgerond. `packages.txt` + `scripts/install-packages.sh`;
  24 pakketten geïnstalleerd via polkit. NVIDIA `modeset=0` geconstateerd en
  via GRUB opgelost (`nvidia_drm.modeset=1 nvidia_drm.fbdev=1`), initramfs en
  GRUB bijgewerkt; reboot nog open. Details in `docs/nvidia-status.md`.
- 2026-12-01: **incident + herstel.** De reboot met `fbdev=1` gaf een zwart
  scherm door een kernel-oops in de nvidia-drm-fbdev-console. Root-subvolume
  teruggezet uit Timeshift (`/home` intact); stap 0 gecontroleerd en stap 1
  opnieuw uitgevoerd (24/24 pakketten). Analyse in `docs/nvidia-status.md`;
  veilige fix `scripts/enable-nvidia-modeset.sh` toegevoegd (alleen
  `nvidia_drm.modeset=1`, dry-run getest). Fix nog niet toegepast.
- 2026-12-01: stap 2 afgerond. QML-fundament in `config/quickshell/lib` en
  `config/quickshell/bar`; `bar/lib`-symlink voor de importbeperking van
  Quickshell 0.3.2; testmodus op X11 gecontroleerd (3840×75 px, geen
  QML-fouten, LXQt ongewijzigd); `scripts/dev-link.sh` echt uitgevoerd.
- 2026-12-01: stap 3 afgerond. `Bar.qml`, `Clock.qml`, `Workspaces.qml` en de
  BSPWM-/Hyprland-backends; backendkeuze via sessie-detectie met
  `SIMTER_WM`-override; X11-test in testmodus (3840×75 px, klok loopt,
  werkbladklik en beide backends crashen niet). Kalenderpopup uitgesteld
  omdat `PopupWindow` op X11 geen focus krijgt; `PopupBase` wordt in stap 4
  herzien.
- 2026-12-01: stap 4 afgerond. `bar/Tray.qml` met SNI-iconen, activeren,
  menu (`QsMenuAnchor`) en scrollen; gedeelde `lib/BluetoothPopup.qml` met
  statusicoon; `PopupBase` omgebouwd naar focusbare `PanelWindow`; balk bevat
  tray + Bluetooth rechts. `bluetooth/shell.qml` is nu een dunne host voor
  dezelfde popup en `scripts/dev-link.sh` koppelt ook de bluetooth-map.
  Getest: 4 tray-iconen, popup opent onder de balk, zoeken geeft
  `Discovering: yes` en 6 apparaten, sluiten werkt; LXQt-paneelknop opent
  dezelfde popup (540×468 px op 150%). Back-up van de oude bluetooth-map:
  `~/.config/simterlinux/backup-dev-link-20261201-222944/`.
- 2026-12-02: stap 5 afgerond. `scripts/simter-update-check` (apt-simulatie
  naar JSON), `bar/Weather.qml` (Open-Meteo, 15 min, cache/offline-fallback)
  en `bar/Updates.qml` (apt-teller, security, pakketlijst, qterminal-updater);
  weer en updates in de rechtergroep met één gedeelde popupgroep. Getest met
  echte en nep-apt-lijsten, online weer, offline met en zonder cache, een
  ongeldige scriptuitvoer en `quickshell -c simter-bar`. Logs:
  `~/.local/state/simterlinux/stap-5*.log`; tijdelijke screenshots in
  `/tmp/opencode/stap5-*.png`.
- 2026-12-02: stap 6 afgerond. `bar/Volume.qml` (PipeWire + wpctl-terugval,
  slider/mute/scroll), `bar/Network.qml` (Quickshell Networking + nmcli/ip) en
  `bar/PowerMenu.qml` (vijf acties, bevestiging, testmodus/dry-run); balk en
  IPC uitgebreid, tijdelijke plaatsaanduiding verwijderd. Getest: volume
  wijzigen/muten, netwerkdetails, popupgroep, bevestigingsflow en commando's
  voor BSPWM/Hyprland. Logs: `~/.local/state/simterlinux/stap-6*.log`.
- 2026-12-02: NVIDIA-driver bijgewerkt van 550.163.01 naar **620.70.10-1**
  via NVIDIA's CUDA-repository (Debian sid levert alleen 550). Open
  kernelmodule via DKMS voor kernel 7.3.6 én 6.12; `nvidia-driver-cuda`
  toegevoegd voor `nvidia-smi`. GRUB staat op
  `nvidia_drm.modeset=1 nvidia_drm.fbdev=0`; modules-load en nouveau-blacklist
  hersteld; initramfs/GRUB bijgewerkt. Timeshift-snapshot
  `2026-12-02_16-27-00` en back-up
  `/var/backups/simterlinux/nvidia-20261202-162657/`. **Reboot nog open**;
  daarna `modeset=Y`, `fbdev=N`, `nvidia-smi` 620 controleren.
- 2026-12-02: **incident 620-boot.** De eerste boot met 620 gaf een zwart
  scherm met cursor; Xorg kon `glxserver_nvidia` niet laden omdat de symlink
  `libglxserver_nvidia.so` in `@` ontbrak. De LXQt-sessie liep wel. De symlink
  is hersteld; `scripts/install-nvidia-driver.sh` controleert hem nu. De
  reboot-verificatie staat nog open; de snapshot `2026-12-02_16-27-00` is als
  terugval gebruikt en blijft beschikbaar.
- 2026-12-02: **reboot-verificatie geslaagd.** `nvidia_drm.modeset=Y`,
  `nvidia_drm.fbdev=N`; `nvidia-smi` en `glxinfo -B` melden 620.70.10. De
  zwarte-schermoorzaak van de eerste 620-boot (ontbrekende GLX-symlink) is
  daarmee definitief afgedicht.
- 2026-12-02: stap 8 afgerond. Hyprland-config in **Lua** (0.57.2 verkiest
  `hyprland.lua`): `hyprland.lua` + `conf.d/{environment,general,input,binds,
  rules,autostart}.lua` + `generated/{theme,monitor}.lua`; `hyprpaper.conf`,
  `hypridle.conf` en `hyprlock.conf`; NVIDIA-env, 150%-monitor, gaps,
  blur, sneltoetsen en autostart van balk/hyprpaper/hypridle/polkit/fnott/
  cliphist. `Hyprland --verify-config` geeft `config ok` vanuit de repo,
  met absoluut pad en via een nagebootste `~/.config/hypr`. Documentatie:
  `docs/hyprland.md`; architecture bijgewerkt naar `.lua`-generated-bestanden.
- 2026-12-02: stap 9 afgerond. BSPWM-sessie met `bspwmrc` (tien desktops,
  paddings voor de zwevende balk, kleuren, floating-regels en autostart),
  `sxhkdrc` (zelfde indeling als Hyprland), `simterlinux-session`
  (150%-schaal), `Xresources` en `picom.conf`. `scripts/set-wallpaper` kreeg
  `--current` voor de wallpaper uit `settings.json`. Statisch getest met
  `sh -n`/`bash -n`, `xrdb -n`, `picom --diagnostics`, `sxhkd -c` en een
  stub-`bspc`-run (top_padding 62/76, corner-radius 8/12). Documentatie:
  `docs/bspwm.md`.
- 2026-12-02: stap 10 afgerond. `SettingsPopup.qml` kreeg de tabs **BSPWM**,
  **Hyprland** en **Systeem**; `scripts/simter-wm-settings` schrijft
  `generated/theme.lua`, `generated/monitor.lua` en `theme.sh` uit
  `settings.json` + `palette.json` en past draaiende WM’s live aan met
  `hyprctl`/`bspc`. `Config.qml` kreeg `wm.hyprland`; de BSPWM-sessie leest
  `SIMTER_SCALING`. Getest via IPC in de testbalk, stub-WM’s,
  `Hyprland --verify-config`, `sh -n`/`bash -n` en een stub-`bspwmrc`
  (top 18, bottom 74, radius 12). Documentatie bijgewerkt.
- 2026-12-02: stap 11 afgerond. `install.sh` (symlinks of `--copy`,
  `--dry-run`, `--system`) en `uninstall.sh` (manifest, back-ups, `--system`,
  `--purge`) toegevoegd; nieuwe Hyprland-wrapper
  `config/hypr/simterlinux-session`; `bspwmrc` zet de 150%-schaal ook bij
  het standaard-SDDM-item. Sessiebestanden voor BSPWM en Hyprland, scripts in
  `~/.local/bin`, manifest in `~/.local/state/simterlinux/install/`.
  Getest: dry-run, symlink- en kopieerinstallatie, idempotente herinstallatie,
  rollback met herstel van bestaande config, LXQt-bestanden ongewijzigd,
  `--system` in een user-namespace, `Hyprland --verify-config`,
  `picom --diagnostics`, balk en Bluetooth-host. Documentatie:
  `docs/install.md`, `docs/bspwm.md`, `docs/hyprland.md`.
  De gebruikerssessies staan in `~/.local/share`; voor SDDM is eenmalig
  `sudo ./install.sh --system` nodig. De bestaande `bspwm.desktop` en
  `hyprland.desktop` werken al met de geïnstalleerde configuratie.
- 2026-12-02: `hyprland-guiutils` aan `packages.txt` toegevoegd. Hyprland
  0.57.2 waarschuwt bij het starten dat dit pakket ontbreekt; het is een
  runtime-afhankelijkheid voor sommige dialogen. `docs/hyprland.md`
  beschrijft de waarschuwing en de optie `misc.disable_hyprland_guiutils_check`.
  Installeren: `pkexec ./scripts/install-packages.sh` of
  `sudo apt install hyprland-guiutils`.
- 2026-12-02: stap 12 grotendeels afgerond. `README.md` toegevoegd (gebruik,
  balk, instellingen, sneltoetsen, probleemoplossing, paden, rollback).
  LXQt-testbalk opnieuw gecontroleerd (4 tray-iconen, weer, updates, volume,
  netwerk, werkbladen, wallpaper/palet). BSPWM in Xephyr bewezen op 150%:
  balk 1920×75, `top_padding=93`, `window_gap=8`, `border_width=3`, tien
  werkbladen, tray en qterminal zonder overlap; desktopwissel volgt in de
  balk. Drie fouten opgelost: `Xft.dpi` van 144 naar 96 (dubbele
  Qt-schaling), BSPWM-gaps/paddings/rounding worden nu met `SIMTER_SCALING`
  geschaald, en de niet-bestaande BSPWM-instellingen
  `presel_focus_border_color`, `presel_border_color` en
  `urgent_border_color` zijn vervangen door `presel_feedback_color`.
  Documentatie bijgewerkt in `docs/bspwm.md` en `docs/architecture.md`.
  `Hyprland --verify-config` blijft `config ok`; de echte Hyprland-login en
  de installatie van `hyprland-guiutils` staan nog open.
- 2026-12-02: `hyprland-guiutils` 0.2.2-1+b2 geïnstalleerd; de
  Hyprland-waarschuwing bij het starten is daarmee weg. Een teststart zonder
  DRM-master bevestigde de connector `HDMI-A-3` (3840×2160@60, schaal 1,5)
  en een gereserveerde balkzone van 75 px; de echte presentatie moet via een
  SDDM-login. De visuele Hyprland-checklist blijft het laatste open punt van
  stap 12.
- 2026-12-02: Vibe Typer in de autostart van beide WM-sessies gezet.
  `scripts/simter-vibetyper` zoekt de AppImage (of `SIMTER_VIBETYPER`/PATH),
  start hem met `--autostart` en voorkomt een tweede exemplaar; `bspwmrc`
  start de wrapper na de polkit/lock-blokken en `conf.d/autostart.lua` doet
  hetzelfde bij `hyprland.start`. `install.sh` installeert de wrapper in
  `~/.local/bin`. Getest met `bash -n`, `sh -n`, `--print` (vond
  `~/Appimages/VibeTyper.AppImage`) en `Hyprland --verify-config`
  (`config ok`).
- 2026-12-02: wallpaperwissel onder Hyprland gerepareerd. `hyprpaper` 0.8.5
  kent `listloaded`/`preload`/`unload` niet meer; `scripts/set-wallpaper`
  controleert de IPC nu met `listactive` en zet de afbeelding met
  `hyprctl hyprpaper wallpaper ",<pad>,cover"`. `conf.d/autostart.lua` past
  na het starten van hyprpaper de keuze uit `settings.json` toe, zodat de
  wallpaper ook na een nieuwe login behouden blijft. Daarna bleek het scherm
  nog zwart: hyprpaper 0.8.5 kan SVG's niet laden (maat 0×0 vóór de
  lay-out). `scripts/set-wallpaper` rendert SVG's nu één keer naar PNG in
  `~/.cache/simterlinux/wallpapers/` via GdkPixbuf/librsvg en geeft die PNG
  aan hyprpaper. Getest in de draaiende Hyprland-sessie: `listactive` volgt
  elke wissel, de PNG's verschijnen echt op een leeg werkblad,
  `wallpaper.log` logt de conversie en `Hyprland --verify-config` geeft
  `config ok`.
- 2026-12-02: balkiconen gelijk uitgelijnd. `config/quickshell/bar/Module.qml`
  geeft elk balkitem nu minstens `iconSize + 2 × spacing` (34 px). Daardoor
  staan de iconen van weer, updates, volume, netwerk en power niet meer hoger
  dan die van tray, Bluetooth en instellingen. Getest met
  `SIMTER_TEST=1`: alle icooncentra op dezelfde hoogte.
- 2026-12-02: Vibe Typer-luisterindicator onder Hyprland gerepareerd.
  Vibe Typer 1.6.5 zet zijn indicator via de oude hyprlang-IPC zwevend
  (`hyprctl keyword windowrule` en `dispatch movewindowpixel`), maar
  Hyprland 0.57.2 draait de Lua-config en antwoordt met `unknown request`.
  De indicator werd daardoor een tegelvenster van 1259×1362 dat de focus
  overnam. `config/hypr/conf.d/rules.lua` heeft nu de regel
  `simter-float-vibetyper-indicator` voor class `vibe-typer` en titel
  `Recording Indicator`: zwevend, gepind, zonder focus, blur, schaduw,
  animatie en rand, en met `move` onderin het midden (64 px boven de
  onderrand). Live getest met een virtueel toetsenbord op `/dev/uinput`: de
  indicator blijft 425×150 en staat op 2560×1440 op x 1068, y 1226 (bottom
  1376); qterminal houdt de focus. `Hyprland --verify-config` geeft
  `config ok`. `docs/hyprland.md` beschrijft de regel en wanneer hij kan
  vervallen.
- 2026-12-02: wallpaperrotatie toegevoegd aan het tabblad **Thema**.
  `settings.json` kreeg `wallpaperRotation.enabled` en
  `wallpaperRotation.minutes` (1–1440, standaard 30). `SettingsPopup.qml`
  wisselt met een `Timer` door de geladen lijst, past de volgende wallpaper
  via hetzelfde pad als een thumbnail toe en laat `Palette.qml` het palet
  opnieuw berekenen. Een handmatige keuze herstart het interval; met minder
  dan twee kandidaten staat de rotatie stil. Getest met een tijdelijke
  config en een nepscript op een interval van één minuut: `settings.json`
  kreeg de volgende wallpaper, het scriptlog de bijbehorende aanroep en
  `palette.json` een nieuw palet. De balk laadt zonder QML-fouten.
- 2026-12-02: stap 13 afgerond. `scripts/simter-theme` genereert donkere
  GTK3- en GTK4/libadwaita-CSS uit `palette.json`; Qt volgt in BSPWM en
  Hyprland via `QT_QPA_PLATFORMTHEME=gtk3` en `QT_STYLE_OVERRIDE=Fusion`.
  `Palette.qml` start de generator na het schrijven van het palet.
  GTK3/GTK4-CSS parseerde zonder fouten; Qt6 (PyQt6) las dezelfde
  achtergrond-, tekst- en accentkleuren. Documentatie: `docs/theming.md`;
  installer en uninstaller kennen de nieuwe mappen en het script.
- 2026-12-02: Kitty als standaardterminal en een fastfetch-configuratie
  toegevoegd. `config/kitty/kitty.conf` gebruikt Hack 16 pt, het
  Simter-palet en `background_opacity 0.88` met dynamische opacity; picom
  (X11) en Hyprland blurren erachter en de tekst blijft volledig dekkend.
  Super+Return start in BSPWM en Hyprland nu kitty; de updateknop in de
  balk gebruikt kitty en de qtxdg-standaardterminal staat voor LXQt, BSPWM
  en Hyprland op `kitty.desktop` (pcmanfm-qt kreeg `Terminal=kitty`).
  Fastfetch leest `config/fastfetch/config.jsonc`: een Debian-geïnspireerd
  logo in Simter-blauw en de OS-regel "Simter Linux (Debian forky/sid)".
  Getest met een echte kitty-start (geen onbekende configsleutels),
  `fastfetch` via de geïnstalleerde config, `bash -n install.sh` en
  `qtxdg-mat def-terminal` in alle drie de desktops. De systeembrede
  `x-terminal-emulator`-alternative staat nog op qterminal; die wijzigen
  vraagt root.
- 2026-12-02: stap 14 afgerond. Rofi vervangt wofi als menusysteem in LXQt,
  BSPWM en Hyprland. `scripts/simter-theme` schrijft nu ook
  `config/rofi/generated/simter.rasi` uit `palette.json`; de wrapper
  `scripts/simter-rofi` biedt apps, vensters, uitvoeren, SSH, combi, het
  hoofdmenu, energie met bevestiging, systeem, schermafdrukken en
  cliphist-dmenu. `config/rofi/config.rasi` regelt fuzzy zoeken,
  Papirus-Dark en Hack; het thema gebruikt dezelfde surface-, border-,
  tekst- en accentkleuren als de balk, met maten in `em` en DPI 144 op X11.
  Sneltoetsen: `Super+R` apps, `Super+Tab` vensters en `Super+D` hoofdmenu;
  Hyprlands `Super+Shift+V` gebruikt nu `simter-rofi clipboard`.
  `config/rofi/simter-menu.desktop` verschijnt in LXQt; install.sh,
  uninstall.sh, packages.txt (rofi + libnotify-bin) en de documentatie zijn
  bijgewerkt. Getest: rasi parseert zonder fouten, het menu en de
  vensterwisselaar zijn visueel gecontroleerd op X11 (1232×539 respectievelijk
  1232×194), submenu-navigatie en `ROFI_INFO`-acties werken, en
  `SIMTER_POWER_DRYRUN=1` logt zonder uit te voeren. De Hyprland-login
  blijft onderdeel van de openstaande stap 12.
- 2026-12-02: sneltoetseneditor toegevoegd. Het nieuwe tabblad
  **Sneltoetsen** in de balk toont één overzicht voor BSPWM, Hyprland en
  LXQt, met zoeken, filteren per desktop, aan/uit-schakelaars en een
  formulier om toetsen te wijzigen of eigen opdrachten toe te voegen.
  `scripts/simter-keybinds` bewaart de keuzes in
  `~/.config/simterlinux/keybinds.json` en schrijft
  `hypr/generated/keybinds.lua` en `bspwm/generated/sxhkdrc`;
  `conf.d/binds.lua` en `bspwmrc` gebruiken die bestanden als ze bestaan en
  vallen anders terug op de statische config. Een draaiende BSPWM/Hyprland
  wordt herladen (`SIGUSR1`/`hyprctl reload`). LXQt-systeemsneltoetsen worden
  gelezen en alleen getoond; de knop **LXQt-editor openen** start daarvoor de
  oorspronkelijke editor. Eigen LXQt-toetsen komen met
  `Comment=Simterlinux:` in `globalkeyshortcuts.conf` en worden via D-Bus
  live bijgewerkt. `uninstall.sh` ruimt alleen die eigen regels op.
  Getest met `scripts/simter-keybinds --json`, `--save`, `--write`,
  `--dry-run`, `--run` en `--clean-lxqt` in tijdelijke configs;
  `Hyprland --verify-config` geeft `config ok`, `sxhkd` parseert de
  generated config, een tijdelijke LXQt-daemon leest de beheerde sectie en
  `--clean-lxqt` herstelt de originele LXQt-config byte-for-byte. De balk
  laadt met `SIMTER_TEST=1`; het nieuwe tabblad en het toevoegformulier zijn
  visueel gecontroleerd. Documentatie bijgewerkt in `README.md`,
  `docs/architecture.md`, `docs/bspwm.md`, `docs/hyprland.md` en
  `docs/install.md`.
- 2026-12-02: Google Chrome kreeg de standaardsneltoets `Super+B` in alle
  drie sessies. `scripts/simter-keybinds` heeft een nieuwe standaard
  `app-browser` (`google-chrome-stable`, doelen BSPWM, Hyprland en LXQt);
  de statische terugvalbestanden `config/bspwm/sxhkdrc` en
  `config/hypr/conf.d/binds.lua` hebben dezelfde toets. BSPWM-letters
  worden nu als kleine keysym geschreven, omdat `B` in X11 Shift+B betekent.
  De LXQt-sectie blijft gemarkeerd met `Comment=Simterlinux:` en laat alle
  bestaande LXQt-regels staan; installatie- en uninstallatieteksten en de
  documentatie zijn daarop aangepast. Live toegepast in de draaiende
  Hyprland-sessie: `hyprctl configerrors` is leeg, `hyprctl binds` toont
  `SUPER + B`, `Hyprland --verify-config` geeft met en zonder generated
  bestand `config ok`, `bash -n install.sh uninstall.sh` en
  `install.sh --dry-run` slagen, en een tijdelijke `--save`/
  `--clean-lxqt`-roundtrip herstelt de LXQt-config byte-for-byte.
- 2026-12-03: afmelden onder Hyprland gerepareerd. Hyprland 0.57.2 leest de
  Lua-config, waardoor `hyprctl dispatch exit` als Lua wordt geëvalueerd en
  met een syntaxfout stopt. `bar/PowerMenu.qml` en `scripts/simter-rofi`
  gebruiken nu `hyprctl dispatch 'hl.dsp.exit()'`. Dezelfde fout trof de
  werkbladklikken in de balk: `Hyprland.dispatch("workspace N")` is vervangen
  door `Hyprland.dispatch("hl.dsp.focus({ workspace = N })")`. Ook
  `scripts/simter-wm-settings` past uiterlijk en monitor nu live toe met
  `hyprctl eval` en `hl.config`/`hl.monitor`; de oude `hyprctl keyword`-vorm
  antwoordt onder de Lua-config met `unknown request` (exitcode 0) en deed
  niets. Getest: `SIMTER_POWER_DRYRUN=1 scripts/simter-rofi _power logout`
  logt de nieuwe regel, een tijdelijke Quickshell-config schakelde via
  `HyprlandBackend.activate()` naar werkblad 2 en daarna terug, het powermenu
  logde in testmodus `hyprctl dispatch hl.dsp.exit()`, en `live_hyprland` zette
  gaps 7/14, rand 3 en rounding 12 live om daarna de oorspronkelijke waarden
  te herstellen. `hyprctl configerrors` is leeg en `Hyprland --verify-config`
  geeft `config ok`.
- 2026-12-05: de volumewidget kan nu ook de audiobron kiezen, zowel voor
  afspelen (sink) als opnemen (source). De popup heeft tabbladen
  **Afspelen** en **Opnemen** met per richting een volumeschuif, mute-knop en
  apparatenlijst. `lib/AudioChannel.qml` bundelt de PipeWire/wpctl-logica per
  richting; `bar/Volume.qml` toont de lijst uit `Pipewire.nodes` en zet de
  standaard via `preferredDefaultAudioSink`/`preferredDefaultAudioSource`.
  De balkknop blijft het uitvoervolume tonen en scrollen regelt nog steeds
  de uitvoer. IPC kreeg `selectAudioDevice`, `setVolumeTab`,
  `setInputVolumePercent` en `toggleInputMute`; `volumeInfo` meldt nu beide
  richtingen en apparaat-ID's. Getest in de draaiende Hyprland-sessie:
  wisselen naar de EDIFIER-sink en de C01U-microfoonbron wijzigde
  `pactl get-default-sink`/`-source` direct, volumewijzigingen en mute op de
  bron werkten via `wpctl`, de popup toonde 4 uitvoer- en 3 invoerapparaten
  zonder QML-fouten en de oorspronkelijke standaardapparaten en volumes zijn
  daarna hersteld. README en `docs/architecture.md` zijn bijgewerkt.
- 2026-12-05: Rofi kon het gegenereerde thema niet lezen (`Toegang
  geweigerd`). Oorzaak: `config/{gtk-3.0,gtk-4.0,rofi}/generated/` bevatte
  root:root-bestanden met mode 600, waarschijnlijk van een eerdere run als
  root; dezelfde oorzaak gaf de GTK-waarschuwing over
  `simterlinux.css`. De bestanden zijn verwijderd en als gebruiker opnieuw
  gegenereerd. `scripts/simter-rofi` controleert nu op leesbaarheid in plaats
  van alleen op een niet-lege file, zodat een onleesbaar thema automatisch
  opnieuw wordt gemaakt. `scripts/simter-theme` en
  `scripts/simter-wm-settings` zetten hun tijdelijke bestanden vóór
  `os.replace` op mode 644, zodat een toekomstige root-run geen onleesbare
  configs meer oplevert. Ook de root-owned `keybinds.lua` en `sxhkdrc` zijn
  opnieuw gegenereerd. Getest: `rofi -dump-theme` en `simter-rofi apps`
  werken zonder fouten; een opzettelijk op mode 000 gezette
  `simter.rasi` werd door `simter-rofi` automatisch hersteld naar 644.
  `docs/rofi.md` en `docs/theming.md` hebben een probleemoplossingsnotitie.
- 2026-12-06: de updateteller in de balk telt nu ook Flatpak-updates.
  `scripts/simter-update-check` leest met
  `flatpak remote-ls --updates --cached` zowel de gebruikers- als de
  systeeminstallatie (geen root of netwerk), dedupliceert refs en neemt per
  pakket een `source` (`apt` of `flatpak`) op; de JSON kreeg daarnaast de
  velden `apt` en `flatpak`. `bar/Updates.qml` toont de bron in de popup,
  vermeldt de verdeling in de samenvatting en start bij “Updaten” naast
  `apt update && apt full-upgrade` ook `flatpak update --user` en
  `sudo flatpak update --system`. `bar/Bar.qml` meldt beide tellingen via
  `updatesInfo`. Getest met de echte lijsten (0/0, geldige JSON) en met
  nep-`apt-get`/`flatpak` (2 apt + 3 Flatpak, security 1, dedupe en
  runtime-versiefallback), plus een Quickshell-testinstantie met
  `SIMTER_TEST=1` en een nep-updatescript (3 updates, geen QML-fouten).
  README en `docs/architecture.md` zijn bijgewerkt.
