# Simterlinux — BSPWM-sessie

De BSPWM-sessie is de X11-tegenhanger van de Hyprland-desktop. Dezelfde
Quickshell-balk, dezelfde werkbladen en zoveel mogelijk dezelfde sneltoetsen.
BSPWM is bewust een aparte sessie: de bestaande LXQt-sessie blijft volledig
intact en kiesbaar in SDDM.

## Bestanden

| Bestand | Doel |
| --- | --- |
| `config/bspwm/simterlinux-session` | Sessiewrapper: schaal, desktop-identiteit en `exec bspwm`. |
| `config/bspwm/bspwmrc` | Werkbladen, gaps, randen, regels, autostart en wallpaper. |
| `config/bspwm/sxhkdrc` | Statische sneltoetsen; fallback als er nog geen generated-bestand is. |
| `config/bspwm/generated/sxhkdrc` | Door `simter-keybinds` geschreven sneltoetsen; leidend zodra het bestaat. |
| `config/bspwm/Xresources` | Donkere X11-kleuren, DPI en cursor. |
| `config/picom/picom.conf` | Schaduw, blur, fade en afgeronde hoeken. |
| `config/bspwm/generated/theme.sh` | Optioneel, door stap 10 geschreven; overschrijft de defaults. |

Handmatig starten (vanuit een X-sessie of VT met `startx`):

```sh
cd ~/projecten/Simterlinux
config/bspwm/simterlinux-session
```

## Sessie en schaling

`simterlinux-session` zet:

- `XDG_CURRENT_DESKTOP=BSPWM:Simterlinux`
- `XDG_SESSION_DESKTOP=bspwm`
- `DESKTOP_SESSION=bspwm`
- `QT_SCALE_FACTOR` en `GDK_SCALE`/`GDK_DPI_SCALE` uit
  `generated/theme.sh`

Dat is standaard dezelfde effectieve 150% als de bestaande LXQt-sessie op de
4K-monitor. De schaal is via het tabblad **Systeem** van de instellingenwidget
aan te passen en geldt bij de volgende login. De wrapper start daarna
`bspwm -c config/bspwm/bspwmrc`.

`simterlinux-session` en `bspwmrc` zetten daarnaast
`GTK_THEME=Adwaita:dark`, `QT_QPA_PLATFORMTHEME=gtk3` en
`QT_STYLE_OVERRIDE=Fusion` (alleen als ze nog niet gezet zijn). De wrapper
dekt ook processen die niet rechtstreeks door `bspwmrc` worden gestart;
`bspwmrc` zorgt voor het standaard-BSPWM-item van SDDM. Zo gebruiken GTK- en
Qt-apps hetzelfde gegenereerde donkere thema als de balk. Zie
[`theming.md`](theming.md).

## Werkbladen en balk

`bspwmrc` maakt tien desktops met de namen `1` … `10`, precies wat
`BspwmBackend.qml` verwacht. De Quickshell-balk is een zwevend paneel.

Onder X11 vertrouwt de config niet op EWMH-struts. De vrije ruimte wordt met
BSPWM-paddings gereserveerd. De instellingen zijn logische eenheden (zoals in
`settings.json` en bij Hyprland); BSPWM zelf rekent in fysieke pixels. Daarom
vermenigvuldigt `bspwmrc` gaps, randen, rounding en de balkmaat met
`SIMTER_SCALING`:

```text
top_padding    = (barHoogte + 2 × barMarge + gapsOut) × schaal   (balk boven)
bottom_padding = (barHoogte + 2 × barMarge + gapsOut) × schaal   (balk onder)
overige zijden = gapsOut × schaal
window_gap     = gapsIn × schaal
border_width   = borderWidth × schaal
```

Met de defaults (34 px balk, 8 px marge, gapsOut 12) en 150% is de balkzijde
dus 93 px: 75 px voor de balk inclusief marges en 18 px buitenruimte. De balk
blijft daardoor vrij van vensters, ook als de compositor geen strut doorgeeft,
en de gaps vallen visueel samen met Hyprland.

`Xft.dpi` staat bewust op **96**. Qt schaalt via `QT_SCALE_FACTOR` en GTK via
`GDK_SCALE`/`GDK_DPI_SCALE`; een `Xft.dpi` van 144 zou Qt dubbel schalen
(1,5 × 1,5) en de balk en vensters veel te groot maken.

## Gegenereerde instellingen (stap 10)

`bspwmrc` leest `config/bspwm/generated/theme.sh` als dat bestaat. Stap 10
schrijft hierin de waarden uit de instellingenwidget. De volgende variabelen
worden ondersteund; ontbrekende variabelen vallen terug op de default:

```sh
SIMTER_GAPS_IN=5
SIMTER_GAPS_OUT=12
SIMTER_BORDER_WIDTH=2
SIMTER_ROUNDING=8
SIMTER_ACCENT='#3c8ce6'
SIMTER_ACCENT_MUTED='#2b6db3'
SIMTER_INACTIVE_BORDER='#1e3440'
SIMTER_WARNING='#e0a83c'
SIMTER_BAR_HEIGHT=34
SIMTER_BAR_MARGIN=8
SIMTER_BAR_POSITION='top'
SIMTER_DESKTOPS='1 2 3 4 5 6 7 8 9 10'
SIMTER_SCALING=1.50
```

`SIMTER_ROUNDING` gaat via `picom --corner-radius` naar de compositor; de rest
gaat rechtstreeks naar `bspc config`. Zo komen gaps, randen, accent en
rounding uit dezelfde bron als bij Hyprland. `SIMTER_SCALING` wordt door
`simterlinux-session` omgezet naar `QT_SCALE_FACTOR`, `GDK_SCALE` en
`GDK_DPI_SCALE`.

De instellingenwidget start `scripts/simter-wm-settings` na elke wijziging.
Dat script schrijft `theme.sh` en past draaiende BSPWM live aan met
`bspc config`. De kleuren komen uit `palette.json`, zodat de vensterranden
meelopen met de wallpaper. Picom leest de nieuwe hoekradius bij de volgende
login; de overige waarden werken direct.

## Sneltoetsen

De indeling volgt `config/hypr/conf.d/binds.lua`. De sneltoetseneditor in de
balk schrijft `generated/sxhkdrc` via `scripts/simter-keybinds`; `bspwmrc`
gebruikt dat bestand als het bestaat en valt anders terug op
`config/bspwm/sxhkdrc`. Na opslaan herlaadt het script een draaiende `sxhkd`
met `SIGUSR1`, of herstart hem als hij nog met de statische config draait.

| Toets | Actie |
| --- | --- |
| `Super+Return` | kitty |
| `Super+E` | pcmanfm-qt |
| `Super+B` | Google Chrome |
| `Super+R` | Rofi-applicatiemenu |
| `Super+Tab` | Rofi-vensterwisselaar |
| `Super+D` | Simterlinux-menu (Rofi) |
| `Super+Q` | venster sluiten |
| `Super+V` | zwevend/tiled wisselen |
| `Super+F` | volledig scherm |
| `Super+P` | pseudo-tiled |
| `Super+O` | sticky (vergelijkbaar met pin) |
| `Super+J` | focus sibling (togglesplit-benadering) |
| `Super+pijlen` | focus in richting |
| `Super+Shift+pijlen` | venster verplaatsen |
| `Super+1` … `Super+0` | werkblad 1 … 10 |
| `Super+Shift+1` … `0` | venster naar werkblad 1 … 10 |
| `Super+scroll` | vorig/volgend werkblad |
| `Super+linkermuisknop` | venster onder cursor focussen |
| `Print` | schermafdruk naar klembord |
| `Super+Shift+S` | selectie naar klembord |
| `Super+L` | vergrendelen |
| `Super+Shift+R` | BSPWM herladen |
| `XF86Audio*` | volume/mute via `wpctl` |

De Rofi-menu's gebruiken hetzelfde thema als de balk en werken ook in LXQt.
Zie [`rofi.md`](rofi.md) voor het hoofdmenu, de schermafdrukken en de
beschikbare commando's.

Bewuste verschillen met Hyprland:

- **Speciale workspace:** Hyprland heeft `special:magic`; BSPWM heeft geen
  verborgen extra desktop. `Super+grave` blijft daarom vrij.
- **Klembordgeschiedenis:** `cliphist` is Wayland-only. Onder X11 is er nog
  geen geschikte history-tool geïnstalleerd; `Super+Shift+V` blijft vrij.
- **Slepen/formaat wijzigen met de muis:** BSPWM heeft geen ingebouwde
  pointer-drag zoals Hyprland. Gebruik de richtingstoetsen of de vensterrand.
- **Uitloggen/herstarten:** via het powermenu in de balk of
  `simter-rofi power`, met bevestiging.

## Autostart

`bspwmrc` start, met een `pgrep`-guard zodat herladen geen dubbele processen
oplevert:

- `picom` met `config/picom/picom.conf` en de actuele hoekradius;
- `sxhkd` met `generated/sxhkdrc` als dat bestaat, anders met
  `config/bspwm/sxhkdrc`;
- `dunst` voor meldingen;
- `lxqt-policykit-agent` voor polkit-authenticatie;
- `xss-lock` + `i3lock` voor vergrendelen bij schermbeveiliging/suspend;
- `quickshell -c simter-bar`;
- Vibe Typer via `simter-vibetyper` (alleen als de AppImage gevonden wordt);
- de wallpaper uit `settings.json` via `scripts/set-wallpaper --current`
  (of de Debian-standaard als er geen keuze is).

Daarnaast zet `bspwmrc` `xset s 300 300` en
`xset dpms 330 330 1800`: lock na 5 minuten, scherm uit na 5,5 minuten en
slaapstand na 30 minuten.

## Statisch testen

```sh
cd ~/projecten/Simterlinux

sh -n config/bspwm/bspwmrc
bash -n config/bspwm/simterlinux-session
xrdb -n -merge config/bspwm/Xresources
scripts/simter-wm-settings --dry-run
scripts/simter-keybinds --dry-run
SIMTER_WALLPAPER_DRYRUN=1 scripts/set-wallpaper --current
picom --config config/picom/picom.conf --diagnostics
timeout 2 sxhkd -c config/bspwm/sxhkdrc
```

`sh -n`, `bash -n`, `xrdb -n` en `picom --diagnostics` horen zonder fouten af
te ronden. `sxhkd` hoort te blijven draaien tot de timeout; in de actieve
LXQt-sessie kan het “combination is already grabbed”-meldingen geven omdat
LXQt dezelfde toetsen al gebruikt. Dat is geen syntaxfout.

De echte sessietest (inloggen in BSPWM, vensters, balk, tray, wallpaper en
sneltoetsen) volgt in stap 12, samen met Hyprland en LXQt.

## Stap 11 en verder

De installer van stap 11 (`install.sh` / `uninstall.sh` in de repo) doet het
installatiewerk:

- koppelt of kopieert `config/bspwm` naar `~/.config/bspwm` en
  `config/picom/picom.conf` naar `~/.config/picom/picom.conf`;
- plaatst de scripts als `~/.local/bin/simter-*`;
- maakt `bspwm-simterlinux.desktop`, dat `simter-bspwm-session` start;
- zet de wallpaper- en WM-scripts vindbaar, zodat `SIMTER_SET_WALLPAPER`
  niet nodig is;
- schrijft meteen de gegenereerde `theme.sh`.

Zonder `--system` komen de sessiebestanden in `~/.local/share/xsessions`;
SDDM leest die map standaard niet. `sudo ./install.sh --system` zet ze in
`/usr/local/share/xsessions`. Het bestaande `bspwm.desktop` blijft werken:
BSPWM leest `~/.config/bspwm/bspwmrc`, en dat bestand zet nu ook zelf de
150%-schaal als de sessie niet via `simterlinux-session` is gestart. Details
en de terugdraai-instructies staan in `docs/install.md`.

De instellingenwidget van stap 10 schrijft `generated/theme.sh` en past
draaiende BSPWM live aan met `bspc config`.
