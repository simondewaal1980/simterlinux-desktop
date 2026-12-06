# Simterlinux — architectuur

Dit document beschrijft de opbouw van de Quickshell-desktop: welke
QML-componenten er komen, welke kleurrollen en configuratiesleutels er zijn,
hoe de vensterbeheer-backends eruitzien en welke bestanden tijdens gebruik
worden gegenereerd.

Uitgangspunt is de bestaande machine: Debian sid, X11, LXQt 2.4.2 en
Quickshell 0.3.2 in `~/.local/opt/quickshell`. LXQt blijft intact;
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
  Simterlinux geschreven. De generated GTK-CSS is wel gebruikersbreed;
  Qt-apps in LXQt blijven het LXQt-thema volgen. Alleen voor de standaard
  Chrome-sneltoets en voor eigen LXQt-sneltoetsen uit de sneltoetseneditor
  schrijft `simter-keybinds` één gemarkeerde sectie in
  `globalkeyshortcuts.conf`.
- **Alles is terug te draaien.** Back-ups staan buiten de repo in
  `~/.config/simterlinux/backup-<datum>/`; de installer uit stap 11 kan
  alles verwijderen.
- **Eén bron van waarheid voor instellingen.** De instellingenwidget schrijft
  `settings.json`; alle widgets lezen daaruit. Sneltoetsen hebben een eigen
  beheerbestand (`keybinds.json`), zodat het script ze kan valideren en
  genereren. Thema- en WM-bestanden worden uit `settings.json` afgeleid.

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
│   ├── gtk-3.0/            # GTK3-basis + generated donker thema
│   ├── gtk-4.0/            # GTK4/libadwaita-basis + generated thema
│   └── rofi/               # Rofi-config, menu-item en generated thema
├── scripts/                # dev-link, wallpaper, wm-settings, keybinds, theme, rofi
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
| `bar/Updates.qml` | Aantal apt- en Flatpak-updates plus security-updates; popup met pakketlijst en bron per regel. |
| `bar/Volume.qml` | Volume, mute en apparaatkeuze voor afspelen en opnemen via `Quickshell.Services.Pipewire`, fallback `wpctl`. |
| `bar/Network.qml` | Netwerkstatus via `Quickshell.Networking`, fallback `nmcli`/`ip`. |
| `bar/PowerMenu.qml` | Popup met lock/suspend/logout/reboot/shutdown, met bevestiging. |
| `bar/SettingsPopup.qml` | Instellingen in tabs: Thema, Balk, Sneltoetsen, BSPWM, Hyprland, Systeem. |
| `bar/KeybindsTab.qml` | Sneltoetsenoverzicht en bewerkvenster; roept `simter-keybinds` aan. |

Fallbacks: `Volume` gebruikt PipeWire en schakelt per sink/source over op
`wpctl` als de node geen eigen volume meldt (zoals bluetooth-routes); de
apparatenlijst en standaardkeuze komen uit `Pipewire.nodes` en
`preferredDefaultAudioSink`/`preferredDefaultAudioSource`. `Network`
gebruikt `Quickshell.Networking` en valt terug op `nmcli` + `ip`; `PowerMenu`
weigert acties in testmodus en kan met `SIMTER_POWER_DRYRUN=1` alleen loggen.

### Gedeelde lib

| Bestand | Verantwoordelijkheid |
| --- | --- |
| `lib/Theme.qml` | Singleton met kleurrollen, afstanden, radius en typografie. Leest `palette.json`, valt terug op het statische donkere palet. |
| `lib/Config.qml` | Singleton die `settings.json` leest/schrijft, waarden valideert en wijzigingen signaleert. |
| `lib/Palette.qml` | Leidt met `ColorQuantizer` een palet af uit de wallpaper en schrijft `palette.json`. |
| `lib/AudioChannel.qml` | Volume/mute voor één audiorichting (sink of source), met `wpctl`-terugval. |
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

### GTK en Qt

`scripts/simter-theme` leest `palette.json` en schrijft drie gegenereerde
bestanden:

- `~/.config/gtk-3.0/generated/simterlinux.css`;
- `~/.config/gtk-4.0/generated/simterlinux.css`;
- `~/.config/rofi/generated/simter.rasi`.

De statische `gtk.css` in beide mappen importeert alleen dat bestand, zodat
de import stabiel blijft. De CSS definieert zowel de klassieke GTK-namen
(`theme_bg_color`, `theme_selected_bg_color`, `borders`, …) als de
libadwaita-namen (`window_bg_color`, `accent_bg_color`, …). Daardoor krijgen
GTK3, GTK4 en libadwaita-apps dezelfde donkere vlakken, tekst, randen en
hetzelfde accent. `settings.ini` kiest Adwaita-dark en Papirus-Dark als
basis.

Qt gebruikt geen tweede kleurenbestand. De BSPWM- en Hyprland-sessies zetten
`QT_QPA_PLATFORMTHEME=gtk3` en `QT_STYLE_OVERRIDE=Fusion`; de GTK3-
platformthema-plugin leest dezelfde GTK-kleuren, Fusion zorgt voor een
voorspelbare widgetvorm op Qt5 én Qt6. De plugin gebruikt voor vensters en
knoppen `insensitive_bg_color` en voor invoervelden `theme_bg_color`; die
twee namen zijn daarom bewust gekoppeld aan het donkere venster- en
surfaceniveau. Zie [`theming.md`](theming.md) voor de volledige werking.

Rofi gebruikt hetzelfde palet via `config/rofi/generated/simter.rasi`. De
wrapper `scripts/simter-rofi` opent de menu's en controleert vooraf of dat
bestand nieuwer is dan `palette.json` en `simter-theme`; zo niet, dan draait
hij de generator. Daardoor werken de menu's in LXQt, BSPWM en Hyprland met
dezelfde kleuren, ook als de balk niet draait. Zie
[`rofi.md`](rofi.md).

`Palette.qml` start de generator pas nadat `palette.json` is weggeschreven.
Een nieuwe wallpaper of een ander fallbackaccent werkt daardoor door naar
alle drie de oppervlakken.

## 5. Configuratie (`settings.json`)

Locatie: `~/.config/simterlinux/settings.json`. `Config.qml` is de enige
schrijver; ontbrekende sleutels krijgen de hieronder genoemde default.

```json
{
  "version": 1,
  "wallpaper": "",
  "wallpaperRotation": {
    "enabled": false,
    "minutes": 30
  },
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
| `wallpaperRotation` | `enabled`, `minutes` | Automatisch door de wallpaperlijst wisselen. `minutes` is het interval (1–1440, standaard 30); iedere wissel past ook het palet opnieuw toe. |
| `appearance` | `theme`, `accentFromWallpaper`, `fallbackAccent`, `scaling` | Donker thema, accent uit wallpaper of vaste kleur, UI-schaal (150%). |
| `bar` | `position`, `floating`, `height`, `margin`, `opacity`, `widgets` | Plaatsing, zwevend uiterlijk, afmetingen en zichtbaarheid per widget. |
| `wm` | `gapsIn`, `gapsOut`, `borderWidth`, `rounding`, `hyprland` | Gedeelde vensteropmaak voor BSPWM en Hyprland; `hyprland` bevat de optionele vaste monitorregel (`output`, `mode`, `position`, `scale`). |
| `weather` | `latitude`, `longitude`, `timezone`, `refreshMinutes` | Open-Meteo-locatie en verversingsinterval. |
| `updates` | `refreshMinutes` | Interval voor de apt- en Flatpak-telling. |

Het tabblad **Sneltoetsen** bewerkt de keybindings los van `settings.json`:
de beheerliste staat in `~/.config/simterlinux/keybinds.json` en wordt
uitgevoerd door `scripts/simter-keybinds`. Zo kan het script de invoer
valideren, de generated configs schrijven en BSPWM/Hyprland live herladen
zonder dat een ongeldige tussenstand in `settings.json` belandt. De
LXQt-systeemsneltoetsen worden uit `~/.config/lxqt/globalkeyshortcuts.conf`
gelezen en alleen getoond; de standaard Chrome-sneltoets en eigen
LXQt-sneltoetsen worden met het label `Simterlinux:` aan dat bestand
toegevoegd. Het bewerkformulier is een
`FloatingWindow`, omdat de balkpopup op X11 een dock is en geen
toetsenbordfocus krijgt; BSPWM/Hyprland zetten dat venster via een
vensterregel zwevend en gecentreerd.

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
  `Hyprland.dispatch("hl.dsp.focus({ workspace = " + (index + 1) + " })")`.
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
| `~/.config/simterlinux/keybinds.json` | `scripts/simter-keybinds` | `settings`-tab Sneltoetsen |
| `~/.config/simterlinux/palette.json` | `Palette.qml` | `Theme.qml`, `scripts/simter-theme` |
| `~/.cache/simterlinux/weather.json` | `Weather.qml` | `Weather.qml` (offline-fallback) |
| `~/.config/hypr/generated/theme.lua` | `scripts/simter-wm-settings` | `hyprland.lua` |
| `~/.config/hypr/generated/monitor.lua` | `scripts/simter-wm-settings` | `hyprland.lua` |
| `~/.config/hypr/generated/keybinds.lua` | `scripts/simter-keybinds` | `conf.d/binds.lua` |
| `~/.config/bspwm/generated/theme.sh` | `scripts/simter-wm-settings` | `bspwmrc` |
| `~/.config/bspwm/generated/sxhkdrc` | `scripts/simter-keybinds` | `bspwmrc` / `sxhkd` |
| `~/.config/lxqt/globalkeyshortcuts.conf` (alleen `Simterlinux:`-secties) | `scripts/simter-keybinds` | `lxqt-globalkeysd` |
| `~/.config/gtk-3.0/generated/simterlinux.css` | `scripts/simter-theme` | GTK3-apps |
| `~/.config/gtk-4.0/generated/simterlinux.css` | `scripts/simter-theme` | GTK4/libadwaita-apps |
| `~/.config/rofi/generated/simter.rasi` | `scripts/simter-theme` | `scripts/simter-rofi` |
| `~/.local/state/simterlinux/*.log` | scripts en Quickshell | diagnose door gebruiker |

`scripts/simter-theme` is de enige schrijver van de gegenereerde GTK-CSS en
het Rofi-thema.
Het script slaat ongewijzigde inhoud over en kan met `--dry-run` en
`--paths` worden gecontroleerd. De statische `gtk.css`-bestanden en
`settings.ini` komen uit `config/gtk-3.0` en `config/gtk-4.0`; de generated
CSS staat daarnaast en wordt bij een kopieerinstallatie bewaard.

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

`scripts/simter-keybinds` is de enige schrijver van de generated
sneltoetsbestanden. Het leest `keybinds.json` (of de ingebouwde defaults),
schrijft `keybinds.lua` en `generated/sxhkdrc`, en herlaadt `sxhkd` met
`SIGUSR1` of start hem opnieuw als hij nog met de statische config draait.
Hyprland wordt met `hyprctl reload` herladen. LXQt-secties met
`Comment=Simterlinux:` worden vervangen; alle andere secties en opties in
`globalkeyshortcuts.conf` blijven staan. Draait `lxqt-globalkeysd`, dan
worden alleen die eigen acties via D-Bus verwijderd en opnieuw toegevoegd.
`--dry-run` toont de generated inhoud zonder te schrijven.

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

Met `wallpaperRotation.enabled` aan loopt een `Timer` in `SettingsPopup.qml`
de geladen lijst rond: na het ingestelde aantal minuten kiest hij de volgende
wallpaper, past die toe via hetzelfde pad als een klik op een thumbnail en
laat `Palette.qml` opnieuw het palet berekenen. Een handmatige keuze herstart
de interval. Met minder dan twee kandidaten staat de rotatie stil.

## 8. Gegevensstroom

```text
wallpaper ──► Palette.qml ──► palette.json ──► Theme ──► balk + popups
                                   │
                                   ├──► scripts/simter-theme ──► gtk-3.0/generated/*.css ─► GTK3
                                   │                         ├──► gtk-4.0/generated/*.css ─► GTK4
                                   │                         └──► rofi/generated/*.rasi ─► Rofi
                                   │                                      │
                                   │                                      └──► Qt (GTK3-platformthema + Fusion)
                                   │
                                   ▲
settings.json ──► Config.qml ──────┘
       │
       ├──► scripts/simter-wm-settings ──► hypr/generated/theme.lua ───► Hyprland
       │                                ├──► hypr/generated/monitor.lua ─► Hyprland
       │                                └──► bspwm/generated/theme.sh  ──► BSPWM
       │
keybinds.json ──► scripts/simter-keybinds ──► hypr/generated/keybinds.lua ─► Hyprland
                                            ├──► bspwm/generated/sxhkdrc  ─► sxhkd
                                            └──► lxqt/globalkeyshortcuts.conf (eigen)
```

- Een wallpaperwissel start `Palette.qml`; daarna herleest `Theme` het palet
  en verversen alle widgets hun kleuren.
- Een instellingenwijziging schrijft eerst `settings.json`, dan de
  gegenereerde WM-bestanden. Draait de WM, dan wordt live toegepast via
  `hyprctl` of `bspc`; anders geldt de wijziging bij de volgende login.
- Een sneltoetswijziging gaat via `simter-keybinds` naar `keybinds.json` én
  de generated bestanden. De editor wacht op de uitvoer van het script; bij
  een dubbele of ongeldige combinatie blijft de oude configuratie intact.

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
5. Kleuren komen uit `Theme` of uit `palette.json` via `simter-theme`,
   nooit hardcoded in widgets of gegenereerde bestanden.
6. Nieuwe instellingen krijgen een default in `Config.qml` en een regel in
   dit document.
