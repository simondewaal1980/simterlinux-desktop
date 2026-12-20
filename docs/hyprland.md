# Hyprland-configuratie

Deze map bevat de volledige configuratie voor de Hyprland-sessie van
Simterlinux. Hyprland **0.57.2** is de geteste versie.

## Lua in plaats van hyprlang

Sinds Hyprland 0.55 wordt een `hyprland.lua` automatisch verkozen boven
`hyprland.conf`. De oude hyprlang-syntax wordt nog enkele releases
ondersteund en verdwijnt daarna. Simterlinux gebruikt daarom meteen de
Lua-variant:

```text
config/hypr/
├── hyprland.lua              # instappunt; laadt de onderdelen hieronder
├── conf.d/
│   ├── environment.lua       # Wayland-, GTK/Qt- en NVIDIA-variabelen
│   ├── general.lua           # gaps, randen, blur, schaduw, animaties
│   ├── input.lua             # toetsenbord, muis, touchpad, gestures
│   ├── binds.lua             # sneltoetsen
│   ├── rules.lua             # vensterregels
│   └── autostart.lua         # balk, wallpaper, meldingen, klembord
├── generated/                # runtime, niet in Git (stap 10)
│   ├── theme.lua             # kleuren en afmetingen (optioneel)
│   ├── monitor.lua           # monitorregels (optioneel)
│   └── keybinds.lua          # sneltoetsen uit de editor (optioneel)
├── hyprpaper.conf
├── hypridle.conf
└── hyprlock.conf
```

`hyprland.lua` bepaalt de configmap uit het pad van het bestand zelf. De
config werkt daardoor zowel vanuit de repo als na installatie in
`~/.config/hypr/`.

De map `generated/` staat bewust in `.gitignore`: de instellingenwidget
schrijft die bestanden tijdens gebruik via `scripts/simter-wm-settings`.
Ontbreken ze, dan gelden de standaardwaarden uit `hyprland.lua` en
`conf.d/general.lua`. Het script schrijft minimaal:

```lua
-- generated/theme.lua
simter = simter or {}
simter.accent = "rgba(509ecdee)"
simter.accentMuted = "rgba(376b8baa)"
simter.inactiveBorder = "rgba(343e44aa)"
simter.gapsIn = 5
simter.gapsOut = 12
simter.borderWidth = 2
simter.rounding = 8
```

De kleuren komen uit `palette.json` (dus uit de wallpaper) en de
afmetingen uit `settings.json`. Zo lopen de vensterranden gelijk met de
balk.

```lua
-- generated/monitor.lua (optioneel; komt na de 150%-catch-all)
hl.monitor({
    output = "HDMI-A-3",
    mode = "3840x2160@60",
    position = "0x0",
    scale = 1.5,
})
```

Staat de connector leeg in de widget, dan bevat `monitor.lua` alleen een
commentaarregel en blijft de catch-all actief. Een vaste regel wordt bij de
volgende login toegepast; de overige uiterlijke instellingen past het
script live toe met `hyprctl eval` en `hl.config`/`hl.monitor`.

## Runtime-afhankelijkheid

Hyprland 0.57 waarschuwt bij het starten wanneer `hyprland-guiutils`
ontbreekt. Dat pakket levert de GUI-dialogen die Hyprland voor sommige
meldingen en toestemmingsvragen gebruikt. Het staat in `packages.txt` en
wordt door `scripts/install-packages.sh` meegeïnstalleerd. De controle kan
desnoods worden uitgezet met `misc.disable_hyprland_guiutils_check`, maar
dat verbergt alleen de waarschuwing; de dialogen blijven dan ontbreken.

## Statisch controleren

```sh
Hyprland --verify-config -c config/hypr/hyprland.lua
```

Verwacht: `config ok` en exitcode 0. Onbekende opties, verkeerde
dispatcher-argumenten en Lua-fouten worden hier gemeld. Een echte
sessietest volgt in stap 12.

## Monitor en schaal

`hyprland.lua` schaalt elke monitor met een catch-all naar **150%**:

```lua
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1.5 })
```

`generated/monitor.lua` wordt daarna geladen en kan dit per connector
overschrijven.

De 4K-monitor hangt aan de NVIDIA-kaart. De connectornaam kan per driver
verschillen (`HDMI-A-1` … `HDMI-A-3`); de catch-all voorkomt dat een
verkeerde naam de sessie onbruikbaar maakt. Wil je een vaste regel, lees dan
in de echte sessie `hyprctl monitors` uit en schrijf de naam in
`generated/monitor.lua`.

Zet in de sessie **geen** `QT_SCALE_FACTOR` of `GDK_SCALE`: de compositor
schaalt al op 150% en dubbele scaling maakt apps veel te groot.

`conf.d/environment.lua` zet `GTK_THEME=Adwaita:dark`,
`QT_QPA_PLATFORMTHEME=gtk3` en `QT_STYLE_OVERRIDE=Fusion`. Daardoor lezen
GTK- en Qt-apps hetzelfde gegenereerde donkere thema als de balk; zie
[`theming.md`](theming.md).

## Kleurdiepte bij fullscreen video

Hyprland 0.57 heeft `render:cm_auto_hdr = 1` als standaard: een
fullscreen-app die HDR-content meldt (bijvoorbeeld een video in Chrome)
laat de compositor de monitor automatisch naar HDR/10-bit (wide gamut)
omschakelen. De iiyama PL3294UH ondersteunt die kleurmodus niet en valt
daarom weg of toont een onbruikbaar beeld.

`conf.d/general.lua` zet daarom `render.cm_auto_hdr = 0`:

```lua
hl.config({
    render = {
        cm_auto_hdr = 0,
    },
})
```

De monitor blijft daardoor in de werkende sRGB/8-bit-modus
(`currentFormat: XRGB8888`); HDR-video wordt door Hyprland naar SDR
getonemapt. Controleer in de sessie met:

```sh
hyprctl getoption render:cm_auto_hdr     # int: 0
hyprctl monitors | grep currentFormat    # XRGB8888
```

Wil je later een monitor gebruiken die HDR wél echt ondersteunt, zet de
optie dan terug op `1` (of `2` voor `hdredid`).

## NVIDIA-vereisten

De config is afgestemd op driver **620.70.10** en de eerder herstelde
KMS-instellingen:

- GRUB: `nvidia_drm.modeset=1 nvidia_drm.fbdev=0`.
  `fbdev=1` veroorzaakte onder driver 550 een kernel-oops (zwart scherm);
  de 620-driver zet `fbdev` standaard aan, daarom staat hij expliciet uit.
- Modules `nvidia`, `nvidia-modeset` en `nvidia-drm` worden via
  `/etc/modules-load.d/simterlinux-nvidia.conf` geladen.
- De GLX-symlink `libglxserver_nvidia.so -> libglxserver_nvidia.so.620.70.10`
  moet in de drivermap aanwezig zijn; zonder die link start Xorg met
  Mesa-GLX en blijft het scherm zwart met alleen een cursor.
- `environment.lua` zet `LIBVA_DRIVER_NAME=nvidia`,
  `__GLX_VENDOR_LIBRARY_NAME=nvidia`, `GBM_BACKEND=nvidia-drm` en
  `NVD_BACKEND=direct`.

Controleer vóór de eerste Hyprland-login:

```sh
cat /sys/module/nvidia_drm/parameters/modeset   # Y
cat /sys/module/nvidia_drm/parameters/fbdev     # N
nvidia-smi --query-gpu=driver_version --format=csv,noheader
glxinfo -B | grep 'OpenGL version'              # 620.70.10
```

Bij een zwart scherm: wissel naar een TTY, bekijk
`~/.local/share/hyprland/hyprland.log` of `hyprctl rollinglog` en zet
zo nodig tijdelijk beide `nvidia_drm.*`-parameters uit in GRUB. De
Timeshift-snapshot van `@` blijft de terugvaloptic; `@home` blijft intact.

## Autostart

`conf.d/autostart.lua` start bij `hyprland.start`:

- `hyprpaper` (wallpaper) en `hypridle` (idle/lock);
- `/usr/libexec/hyprpolkitagent` (GUI-authenticatie);
- `fnott` (meldingen);
- twee `cliphist`-watchers voor tekst en afbeeldingen;
- Vibe Typer via `simter-vibetyper` (alleen als de AppImage gevonden wordt);
- `quickshell -c simter-bar` (de balk).

De balk-symlink wordt in stap 11 door de installer gemaakt. Zonder die
symlink faalt alleen de balk; de rest van de sessie blijft werken.

## Vensterregels

`conf.d/rules.lua` houdt de regels bewust klein: alleen bekende
hulpvensters en dialoogvensters worden zwevend of ongemoeid gelaten.

Eén uitzondering is de luisterindicator van Vibe Typer. Vibe Typer 1.6.5
probeert die zelf via de oude hyprlang-IPC (`hyprctl keyword windowrule`
en `dispatch movewindowpixel`) zwevend te maken. Hyprland 0.57 leest deze
config in Lua en antwoordt daarop met `unknown request`. Zonder ingrijpen
wordt de indicator een tegelvenster dat het halve scherm vult en de focus
steelt. De regel `simter-float-vibetyper-indicator` vangt dat op met de
klasse `vibe-typer` en titel `Recording Indicator`: zwevend, vastgezet,
zonder focus, blur, schaduw, animatie of rand, en onderin het midden van
het scherm. De indicator blijft klein en de focus blijft in de app waarin
je dicteert. Zodra een nieuwe Vibe Typer de Lua-IPC ondersteunt, kan deze
regel vervallen.

## Sneltoetsen

Hoofdmodifier is **Super**. `conf.d/binds.lua` laadt
`generated/keybinds.lua` als dat bestaat; dat bestand wordt door
`scripts/simter-keybinds` geschreven vanuit het tabblad **Sneltoetsen**.
Ontbreekt het, dan gelden de standaardwaarden in `binds.lua`. Na opslaan
herlaadt het script Hyprland met `hyprctl reload`.

| Toets | Actie |
| --- | --- |
| Super + Enter | kitty |
| Super + E | pcmanfm-qt |
| Super + B | Google Chrome |
| Super + R | Rofi-applicatiemenu |
| Super + Tab | Rofi-vensterwisselaar |
| Super + D | Simterlinux-menu (Rofi) |
| Super + Q | venster sluiten |
| Super + V | zwevend aan/uit |
| Super + Shift + V | klembordgeschiedenis (Rofi) |
| Super + F | volledig scherm |
| Super + P | pseudo-tegel |
| Super + O | vastzetten |
| Super + J | splitsing wisselen |
| Super + pijlen | focus verplaatsen |
| Super + Shift + pijlen | venster verplaatsen |
| Super + 1…0 | werkblad 1…10 |
| Super + Shift + 1…0 | venster naar werkblad |
| Super + scrollen | volgend/vorig werkblad |
| Super + ` | speciaal werkblad |
| Super + Shift + ` | venster naar speciaal werkblad |
| Super + muis slepen | venster verplaatsen |
| Super + rechtermuissleep | formaat wijzigen |
| Super + L | vergrendelen |
| Super + Shift + R | config herladen |
| Print | schermafdruk naar klembord |
| Super + Shift + S | gebied kiezen en naar klembord |
| Super + F9 | OBS-opname starten/stoppen |
| Super + F10 | OBS-opname pauzeren/hervatten |

De OBS-toetsen gebruiken de lokale WebSocket-server van OBS. Zet die één
keer aan via **Extra → WebSocket-serverinstellingen**; het wachtwoord leest
`simter-obs-record` zelf uit de OBS-configuratie. De toetsen werken vanuit
elke applicatie zolang OBS draait.

Uitloggen, herstarten en afsluiten verlopen via het powermenu in de balk of
`simter-rofi power`, met bevestiging. Er is bewust geen directe sneltoets
voor destructieve acties.

Omdat de config in Lua draait, gebruikt de Hyprland-IPC de Lua-vorm van de
dispatchers. `hyprctl dispatch exit` wordt dan als Lua gelezen en faalt;
gebruik `hyprctl dispatch 'hl.dsp.exit()'`. Werkbladen schakel je op dezelfde
manier met `hl.dsp.focus({ workspace = 2 })`. De balk, `simter-rofi` en
`hypridle` gebruiken deze vorm.

De Rofi-menu's lezen hetzelfde `palette.json` als de balk en pakken onder
Wayland automatisch de juiste monitor-DPI. Zie [`rofi.md`](rofi.md).

## Wallpaper, idle en lock

- `hyprpaper.conf` zet de Debian-standaardwallpaper als startwaarde.
  `conf.d/autostart.lua` start hyprpaper en past daarna, zodra de IPC
  antwoordt, de keuze uit `settings.json` toe met
  `scripts/set-wallpaper --current`. Tijdens de sessie doet de
  instellingenwidget hetzelfde via `hyprctl hyprpaper wallpaper`.
  `hyprpaper` 0.8.5 kent geen `preload`/`unload`/`listloaded` meer; het
  script gebruikt `wallpaper` en controleert de IPC met `listactive`.
  `hyprpaper` 0.8.5 kan de Debian-SVG's ondanks de librsvg-link niet laden:
  de afbeelding wordt vóór de lay-out met maat 0×0 aangemaakt en de fout
  wordt daarna niet opnieuw geprobeerd (het scherm blijft zwart).
  `scripts/set-wallpaper` rendert een SVG daarom één keer naar een PNG in
  `~/.cache/simterlinux/wallpapers/` (via GdkPixbuf/librsvg) en geeft die
  PNG aan hyprpaper. De cache wordt hergebruikt zolang het origineel niet
  is gewijzigd.
- `hypridle.conf` vergrendelt na 5 minuten, zet het scherm na 5,5 minuut
  uit en gaat na 30 minuten in slaapstand. Na ontwaken wordt DPMS weer
  aangezet.
- `hyprlock.conf` gebruikt dezelfde donkere kleuren en het accent als de
  balk. De wallpaper van het moment dient als wazige achtergrond.

## Instellingenwidget (stap 10)

De tabbladen **Hyprland** en **Systeem** in de balk schrijven via
`settings.json` naar `generated/theme.lua` en `generated/monitor.lua`:

- gaps binnen/buiten, randbreedte en afgeronde hoeken;
- optionele connector, modus, positie en monitorschaal;
- interface-schaal voor de toolkit-omgeving (BSPWM gebruikt die bij de
  volgende login).

Draait Hyprland, dan past `scripts/simter-wm-settings` de uiterlijke
waarden meteen toe. De monitorregel wordt alleen live toegepast als de
connector ook echt in `hyprctl monitors` voorkomt; anders wacht hij op de
volgende login. Handmatig controleren:

```sh
scripts/simter-wm-settings --dry-run
scripts/simter-wm-settings --write
scripts/simter-keybinds --dry-run
scripts/simter-keybinds --write
```

Het tabblad **Sneltoetsen** beheert daarnaast `generated/keybinds.lua`.
`binds.lua` laadt dat bestand als het bestaat en gebruikt anders de
statische standaardwaarden. Zie `scripts/simter-keybinds --json` voor het
complete overzicht en `~/.local/state/simterlinux/keybinds.log` bij fouten.

## Installatie (stap 11)

`install.sh` zet deze map (of een kopie) in `~/.config/hypr/` en maakt
`hyprland-simterlinux.desktop`, dat via `~/.local/bin/simter-hyprland-session`
de sessie-identiteit zet en daarna `start-hyprland` start. Zonder `--system`
komt het bestand in `~/.local/share/wayland-sessions`; met
`sudo ./install.sh --system` in `/usr/local/share/wayland-sessions`, waar
SDDM het standaard leest. Het bestaande `hyprland.desktop` blijft ook werken,
omdat Hyprland `~/.config/hypr/hyprland.lua` automatisch leest.

Zie `docs/install.md` voor installeren, kopiëren, back-ups en terugdraaien.
