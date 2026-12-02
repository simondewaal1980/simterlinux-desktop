# Simterlinux — architectuur

Dit document beschrijft de opbouw van de Quickshell-desktop: welke
QML-componenten er komen, welke kleurrollen en configuratiesleutels er zijn,
hoe de vensterbeheer-backends eruitzien en welke bestanden tijdens gebruik
worden gegenereerd.

Uitgangspunt is de bestaande machine: Debian sid, X11, LXQt 2.4.2 en
Quickshell 0.3.2 in `~/.local/opt/quickshell`. LXQt blijft volledig intact;
Simterlinux voegt een losse balk toe en later de BSPWM- en
Hyprland-sessies.

## 1. Uitgangspunten

- **Eén balk, drie sessies.** Dezelfde QML-balk werkt onder BSPWM (X11),
  Hyprland (Wayland) en in de testmodus naast LXQt.
- **X11 is de veilige basis.** QML die alleen op Wayland werkt, wordt
  geïsoleerd in een eigen bestand en pas geladen als de betreffende
  backend actief is.
- **Geen wijzigingen aan de LXQt-panelconfig.** De balk is een aparte
  Quickshell-shell. `~/.config/lxqt/panel.conf` wordt nooit door
  Simterlinux geschreven.
- **Alles is terug te draaien.** Back-ups staan buiten de repo in
  `~/.config/simterlinux/backup-<datum>/`; de installer uit stap 11 kan
  alles verwijderen.
- **Eén bron van waarheid voor instellingen.** De instellingenwidget schrijft
  `settings.json`; alle widgets lezen daaruit. Thema- en WM-bestanden worden
  daaruit afgeleid.

## 2. Mappenstructuur in de repo

```text
Simterlinux/
├── config/
│   ├── quickshell/
│   │   ├── bar/            # balk-shell: instappunt en widgets
│   │   ├── lib/            # gedeelde QML: thema, config, bouwstenen
│   │   └── bluetooth/      # bestaande Bluetooth-widget (gedeeld)
│   ├── hypr/               # Hyprland-config (Lua) + generated/
│   ├── bspwm/              # BSPWM-config + generated/
│   ├── picom/              # picom-config voor BSPWM
│   └── gtk-3.0/            # GTK-thema-koppeling (donker)
├── scripts/                # dev-link, update-check, set-wallpaper, wm-settings
├── docs/                   # architectuur, installatie, BSPWM en Hyprland
├── README.md               # gebruik, sneltoetsen, probleemoplossing, rollback
└── PROGRESS.md             # voortgang en afspraken
```

Tijdens ontwikkeling worden alleen de Quickshell-mappen naar
`~/.config/quickshell/` gesymlinkt (zie `scripts/dev-link.sh`). De overige
configs worden pas in stap 11 geïnstalleerd.

Quickshell 0.3.2 staat geen imports toe buiten de config-root
(`qs-blackhole`). Daarom bevatten `bar/` en `bluetooth/` de relatieve symlink
`lib -> ../lib` en importeren ze die map als `"lib"`. Zo blijft de gedeelde map
binnen de config-root, zowel bij `-p config/quickshell/bar` als bij
`quickshell -c simter-bar` en de losse Bluetooth-widget.

## 3. QML-componenten

### Instappunt en balk

| Bestand | Verantwoordelijkheid |
| --- | --- |
| `bar/shell.qml` | `ShellRoot`; leest `SIMTER_TEST`, maakt de balk en popups, koppelt de actieve WM-backend. |
| `bar/Bar.qml` | Zwevende balk boven: links/midden/rechts-groepen, achtergrond, marge, exclusieve zone (behalve in testmodus). |
| `bar/Module.qml` | Container voor een widgetgroep: padding, hover-achtergrond, klikafhandeling. |
| `lib/Divider.qml` | Dunne scheidingslijn tussen widgetgroepen. |
| `lib/IconButton.qml` | Icoonknop met hover-, actief- en tooltipstatus. |
| `lib/PopupBase.qml` | Basis voor popups: focusbare `PanelWindow` die onder het balkitem ankert, sluit op Escape/focusverlies en één popup tegelijk openhoudt. Op X11 bleek `PopupWindow` geen toetsenbordfocus te krijgen; sinds stap 4 is dit een `PanelWindow`. |

### Widgets

| Bestand | Verantwoordelijkheid |
| --- | --- |
| `bar/Clock.qml` | Tijd en datum; een kalenderpopup volgt bij de popup-herziening. |
| `bar/Workspaces.qml` | Tien werkbladen; gebruikt de actieve backend. |
| `bar/Tray.qml` | System tray via SNI (`Quickshell.Services.SystemTray`), met activeren, menu en scrollen. |
| `bar/Weather.qml` | Compact weer voor Eindhoven; Open-Meteo met cache. |
| `bar/Updates.qml` | Aantal apt-updates en security-updates; popup met pakketlijst. |
| `bar/Volume.qml` | PipeWire-volume via `Quickshell.Services.Pipewire`, fallback `wpctl`. |
| `bar/Network.qml` | Netwerkstatus via `Quickshell.Networking`, fallback `nmcli`/`ip`. |
| `bar/PowerMenu.qml` | Popup met lock/suspend/logout/reboot/shutdown, met bevestiging. |
| `bar/SettingsPopup.qml` | Instellingen in tabs: Thema, Balk, BSPWM, Hyprland, Systeem. |

Fallbacks: `Volume` gebruikt PipeWire en schakelt per sink over op `wpctl`
als de node geen eigen volume meldt (zoals bluetooth-routes); `Network`
gebruikt `Quickshell.Networking` en valt terug op `nmcli` + `ip`; `PowerMenu`
weigert acties in testmodus en kan met `SIMTER_POWER_DRYRUN=1` alleen loggen.

### Gedeelde lib

| Bestand | Verantwoordelijkheid |
| --- | --- |
| `lib/Theme.qml` | Singleton met kleurrollen, afstanden, radius en typografie. Leest `palette.json`, valt terug op het statische donkere palet. |
| `lib/Config.qml` | Singleton die `settings.json` leest/schrijft, waarden valideert en wijzigingen signaleert. |
| `lib/Palette.qml` | Leidt met `ColorQuantizer` een palet af uit de wallpaper en schrijft `palette.json`. |
| `lib/BluetoothPopup.qml` | Gedeelde versie van de bestaande Bluetooth-widget, gebruikt door de balk én de losse LXQt-host. |

### Backends

| Bestand | Verantwoordelijkheid |
| --- | --- |
| `lib/WorkspaceBackend.qml` | Documenteert/implementeert het gemeenschappelijke contract (zie §6). |
| `lib/BspwmBackend.qml` | BSPWM via `bspc subscribe` en `bspc query`; alleen geladen onder BSPWM. |
| `lib/HyprlandBackend.qml` | Hyprland via `Quickshell.Hyprland`; enige bestand met een Hyprland-import. |

De Hyprland-import staat bewust in één bestand. `shell.qml` laadt dat
bestand alleen als Hyprland daadwerkelijk draait, zodat de X11-sessie nooit
een Wayland-module importeert.

## 4. Theme-kleurrollen

`Theme` is een QML-singleton. Elke rol heeft een vaste fallbackwaarde; bij
een wallpaper-palet worden de accentrollen overschreven.

| Rol | Fallback (donker) | Gebruik |
| --- | --- | --- |
| `background` | `#08141a` | balkachtergrond, popup-achtergrond |
| `surface` | `#0e1d26` | verhoogde vlakken, popupkaarten |
| `surfaceAlt` | `#142833` | hover, invoervelden, lijsten |
| `overlay` | `#08141a` @ 92% | zwevende balk met transparantie |
| `border` | `#1e3440` | randen, scheidingslijnen |
| `text` | `#e6eef2` | primaire tekst |
| `textMuted` | `#8fa3ad` | secundaire tekst, inactieve iconen |
| `accent` | `#3c8ce6` | actieve workspace, accenten, focus |
| `accentMuted` | `#2b6db3` | accent zonder focus |
| `onAccent` | `#ffffff` | tekst/icoon op accent |
| `danger` | `#e05a5a` | fouten, shutdown/reboot |
| `warning` | `#e0a83c` | updates, urgente workspace |
| `success` | `#4caf7d` | verbonden, up-to-date |
| `shadow` | `#000000` | slagschaduw (met alpha) |

Afgeleide helpers:

- `Theme.alpha(color, factor)` — transparantie toepassen.
- `Theme.darken(color, factor)` / `Theme.lighten(color, factor)` — hover- en
  pressed-varianten.
- `Theme.radius`, `Theme.spacing`, `Theme.barHeight` — layoutconstanten.

`Palette.qml` draait `ColorQuantizer` op de gekozen wallpaper (diepte 4,
rescale 96). Het kiest een accent met voldoende saturatie en normaliseert dat
naar een leesbare helderheid; achtergrond en surfaces krijgen dezelfde
kleurtoon maar blijven donker. Het resultaat wordt naar `palette.json`
geschreven én direct via `Theme.applyPalette()` doorgegeven, zodat de balk
niet afhankelijk is van een bestandswatcher. Zonder bruikbare wallpaper of
na 5 s zonder quantizerresultaat blijft het statische donkere palet met
`appearance.fallbackAccent` gelden.

Werkbladen gebruiken dezelfde rollen: actief = `accent`, bezet =
`textMuted`, leeg = `border`, urgent = `warning`.

## 5. Configuratie (`settings.json`)

Locatie: `~/.config/simterlinux/settings.json`. `Config.qml` is de enige
schrijver; ontbrekende sleutels krijgen de hieronder genoemde default.

```json
{
  "version": 1,
  "wallpaper": "",
  "appearance": {
    "theme": "dark",
    "accentFromWallpaper": true,
    "fallbackAccent": "#3c8ce6",
    "scaling": 1.5
  },
  "bar": {
    "position": "top",
    "floating": true,
    "height": 34,
    "margin": 8,
    "opacity": 0.92,
    "widgets": {
      "clock": true,
      "workspaces": true,
      "tray": true,
      "bluetooth": true,
      "weather": true,
      "updates": true,
      "volume": true,
      "network": true,
      "power": true,
      "settings": true
    }
  },
  "wm": {
    "gapsIn": 5,
    "gapsOut": 12,
    "borderWidth": 2,
    "rounding": 8,
    "hyprland": {
      "output": "",
      "mode": "preferred",
      "position": "auto",
      "scale": 1.5
    }
  },
  "weather": {
    "latitude": 51.4416,
    "longitude": 5.4697,
    "timezone": "Europe/Amsterdam",
    "refreshMinutes": 15
  },
  "updates": {
    "refreshMinutes": 30
  }
}
```

| Groep | Sleutels | Betekenis |
| --- | --- | --- |
| `wallpaper` | pad | Absolute pad naar de gekozen wallpaper. Leeg = systeemdefault (Debian `ceratopsian`, via `scripts/set-wallpaper --default`). |
| `appearance` | `theme`, `accentFromWallpaper`, `fallbackAccent`, `scaling` | Donker thema, accent uit wallpaper of vaste kleur, UI-schaal (150%). |
| `bar` | `position`, `floating`, `height`, `margin`, `opacity`, `widgets` | Plaatsing, zwevend uiterlijk, afmetingen en zichtbaarheid per widget. |
| `wm` | `gapsIn`, `gapsOut`, `borderWidth`, `rounding`, `hyprland` | Gedeelde vensteropmaak voor BSPWM en Hyprland; `hyprland` bevat de optionele vaste monitorregel (`output`, `mode`, `position`, `scale`). |
| `weather` | `latitude`, `longitude`, `timezone`, `refreshMinutes` | Open-Meteo-locatie en verversingsinterval. |
| `updates` | `refreshMinutes` | Interval voor de apt-telling. |

De instellingenwidget bewerkt alleen uiterlijk en gedrag. Er is bewust
**geen** keybind-editor; sneltoetsen staan in de WM-configs.

## 6. Backend-interface voor werkbladen

`WorkspaceBackend.qml` legt het contract vast. Elke implementatie biedt:

```qml
readonly property string name      // "bspwm" of "hyprland"
readonly property int count        // 10
readonly property int active       // 0-gebaseerd
readonly property var states       // [{ occupied: bool, urgent: bool }]

signal changed()

function activate(index: int)     // schakel naar werkblad
function next()                    // volgend werkblad
function prev()                    // vorig werkblad
```

De schakelfunctie heet `activate` en niet `focus`, omdat `Item` al een
`focus`-eigenschap heeft; een functie met die naam is dan niet aanroepbaar.

`Workspaces.qml` kent alleen dit contract. Welke implementatie wordt
geladen, bepaalt `shell.qml` op basis van de sessie:

- **BSPWM** (`BspwmBackend.qml`): `bspc query -D --names` voor de namen,
  `bspc query -D -d focused` voor actief en `bspc subscribe report` voor
  updates. Tien desktops met namen `1`…`10`. Schakelen met
  `bspc desktop -f <naam>`.
- **Hyprland** (`HyprlandBackend.qml`): `Quickshell.Hyprland.workspaces` en
  `Hyprland.focusedWorkspace`. Werkbladen 1…10; schakelen met
  `Hyprland.dispatch("workspace " + index)`.
- **Testmodus / LXQt**: een statische backend met tien lege werkbladen, zodat
  de balk niet crasht als er geen WM-backend is.

`shell.qml` herkent de sessie aan `HYPRLAND_INSTANCE_SIGNATURE`,
`BSPWM_SOCKET` en `XDG_CURRENT_DESKTOP`/`XDG_SESSION_DESKTOP`/
`DESKTOP_SESSION`. `SIMTER_WM=bspwm|hyprland` forceert een backend voor
tests. Zonder herkenning of in testmodus blijft de statische terugval in
`Workspaces.qml` actief.

De BSPWM-sessie reserveert de ruimte voor de zwevende balk niet via EWMH,
maar met een `bspc`-padding aan de kant van de balk (balkhoogte + 2×marge +
`gapsOut`) en `left/right/top/bottom_padding` voor de buitenmarges. Omdat
BSPWM in fysieke pixels werkt en de instellingen logisch zijn, worden die
waarden met `SIMTER_SCALING` vermenigvuldigd. `bspwmrc` leest daarvoor
optioneel `~/.config/bspwm/generated/theme.sh`; zonder dat bestand gelden de
donkere defaults. Details en sneltoetsen staan in `docs/bspwm.md`.

## 7. Gegenereerde bestanden

Deze bestanden staan niet in de repo (behalve de statische WM-configs) en
worden tijdens gebruik geschreven.

| Pad | Geschreven door | Gelezen door |
| --- | --- | --- |
| `~/.config/simterlinux/settings.json` | `SettingsPopup.qml` / `Config.qml` | alle widgets |
| `~/.config/simterlinux/palette.json` | `Palette.qml` | `Theme.qml` |
| `~/.cache/simterlinux/weather.json` | `Weather.qml` | `Weather.qml` (offline-fallback) |
| `~/.config/hypr/generated/theme.lua` | `scripts/simter-wm-settings` | `hyprland.lua` |
| `~/.config/hypr/generated/monitor.lua` | `scripts/simter-wm-settings` | `hyprland.lua` |
| `~/.config/bspwm/generated/theme.sh` | `scripts/simter-wm-settings` | `bspwmrc` |
| `~/.local/state/simterlinux/*.log` | scripts en Quickshell | diagnose door gebruiker |

Hyprland 0.57 leest `hyprland.lua` en niet meer `hyprland.conf`; de
gegenereerde bestanden heten daarom `.lua`. Zie `docs/hyprland.md`.
`bspwmrc` leest `generated/theme.sh`, past de paddings en kleuren toe en
start `scripts/set-wallpaper --current` voor de wallpaper uit
`settings.json`. Zie `docs/bspwm.md`.

`scripts/simter-wm-settings` is de enige schrijver van de generated
WM-bestanden. De instellingenwidget start het script gedebounced na iedere
`settings.json`-wijziging en bij een nieuw paletteaccent. Het script leest
naast `settings.json` ook `palette.json`, zodat randen en accenten in BSPWM
en Hyprland gelijk lopen met de balk. Draait de WM, dan past het de waarden
live toe met `hyprctl` of `bspc config`; anders gelden ze bij de volgende
login. De configmap wordt gekozen via `SIMTER_HYPR_CONFIG` /
`SIMTER_BSPWM_CONFIG`, dan `~/.config/<wm>`, en anders de repo tijdens de
ontwikkeling. `--dry-run` toont de inhoud zonder te schrijven.

`palette.json` bevat minimaal:

```json
{
  "source": "/pad/naar/wallpaper",
  "background": "#08141a",
  "surface": "#0e1d26",
  "surfaceAlt": "#142833",
  "text": "#e6eef2",
  "textMuted": "#8fa3ad",
  "accent": "#3c8ce6",
  "accentMuted": "#2b6db3",
  "danger": "#e05a5a",
  "warning": "#e0a83c",
  "success": "#4caf7d"
}
```

Ontbreekt of faalt `palette.json`, dan gebruikt `Theme` het statische
donkere palet uit §4. De balk blijft dus altijd leesbaar.

`scripts/set-wallpaper` levert de kandidatenlijst (`--list`), de
systeemstandaard (`--default`) en past een pad toe. Het kiest per
Debian-themamap de grootste liggende afbeelding (SVG kan) en dedupliceert
symlinks. Toepassen gebeurt met `feh --bg-fill --no-fehbg` op X11 en met
`hyprctl hyprpaper` onder Hyprland. Het script schrijft bewust niet naar
`~/.config/pcmanfm-qt/` of `~/.config/lxqt/`; onder LXQt kan het bureaublad
bij een volgende start zijn eigen wallpaper herstellen, maar het palet van
de balk volgt altijd `settings.json`. Met `SIMTER_WALLPAPER_DRYRUN=1` logt
het script alleen.

`SettingsPopup.qml` zoekt het script via `SIMTER_SET_WALLPAPER`,
`~/.local/bin/simter-set-wallpaper`, het projectpad en
`~/.config/simterlinux/scripts/set-wallpaper`. Stap 11 zet een stabiele
installatielocatie en kan de omgevingsvariabele vastleggen.

## 8. Gegevensstroom

```text
wallpaper ──► Palette.qml ──► palette.json ──► Theme ──► balk + popups
                                   ▲
settings.json ──► Config.qml ──────┘
       │
       ├──► scripts/simter-wm-settings ──► hypr/generated/theme.lua ───► Hyprland
       │                                ├──► hypr/generated/monitor.lua ─► Hyprland
       │                                └──► bspwm/generated/theme.sh  ──► BSPWM
```

- Een wallpaperwissel start `Palette.qml`; daarna herleest `Theme` het palet
  en verversen alle widgets hun kleuren.
- Een instellingenwijziging schrijft eerst `settings.json`, dan de
  gegenereerde WM-bestanden. Draait de WM, dan wordt live toegepast via
  `hyprctl` of `bspc`; anders geldt de wijziging bij de volgende login.

## 9. Testmodus

Met `SIMTER_TEST=1`:

- gebruikt de balk geen exclusieve zone en reserveert dus geen ruimte;
- blijft de LXQt-panel ongewijzigd zichtbaar;
- worden destructieve power-acties geweigerd;
- gebruikt de balk een statische workspace-backend.

Zo kan de balk tijdens de ontwikkeling naast de actieve LXQt-sessie draaien
zonder dat het bureaublad verspringt.

## 10. Ontwerpregels

1. Geen `import Quickshell.Hyprland` buiten `HyprlandBackend.qml`.
2. Geen writes naar `~/.config/lxqt/` of `~/.config/pcmanfm-qt/`.
3. Elke popup erft van `PopupBase`; maximaal één popup tegelijk open.
4. Elke widget degradeert zonder netwerk, DBus-service of WM-backend.
5. Kleuren komen uit `Theme`, nooit hardcoded in widgets.
6. Nieuwe instellingen krijgen een default in `Config.qml` en een regel in
   dit document.
