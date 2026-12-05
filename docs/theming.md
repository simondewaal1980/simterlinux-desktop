# Simterlinux — één donker thema voor de balk, GTK, Qt en Rofi

Simterlinux gebruikt één kleurbron voor de hele desktop: het palet dat
`Palette.qml` uit de wallpaper haalt. De Quickshell-balk leest dat palet
rechtstreeks; `simter-theme` zet het om naar GTK3- en GTK4-CSS en naar een
Rofi-thema. Qt-apps gebruiken dezelfde GTK-kleuren via de
GTK3-platformthema-plugin. Zo krijgen de balk, GTK-apps, Qt-apps en de
Rofi-menu's dezelfde achtergrond, tekst, randen en accenten zonder vier
losse thema's te onderhouden.

## Gegevensstroom

```text
wallpaper
   │
   ▼
Palette.qml (ColorQuantizer)
   │
   ├──► Theme.qml ───────────────► Quickshell-balk en popups
   │
   └──► palette.json
             │
             ▼
        simter-theme
             │
             ├──► ~/.config/gtk-3.0/generated/simterlinux.css
             ├──► ~/.config/gtk-4.0/generated/simterlinux.css
             ├──► ~/.config/rofi/generated/simter.rasi
             │
             └──► Qt (via QT_QPA_PLATFORMTHEME=gtk3 + Fusion)
```

`Palette.qml` start `simter-theme` pas nadat `palette.json` echt is
geschreven. Een snelle wallpaperwissel tijdens een lopende run wordt één keer
uitgesteld, zodat het laatste palet wint. De generator slaat bestanden met
dezelfde inhoud over; hij veroorzaakt dus geen onnodige schrijfacties.

## Gegenereerde bestanden

| Pad | Geschreven door | Gelezen door |
| --- | --- | --- |
| `~/.config/simterlinux/palette.json` | `Palette.qml` | `Theme.qml`, `simter-theme` |
| `~/.config/gtk-3.0/generated/simterlinux.css` | `simter-theme` | GTK3-apps |
| `~/.config/gtk-4.0/generated/simterlinux.css` | `simter-theme` | GTK4- en libadwaita-apps |
| `~/.config/rofi/generated/simter.rasi` | `simter-theme` | Rofi-menu's via `simter-rofi` |
| `~/.config/gtk-3.0/gtk.css` | installer (statisch) | GTK3; importeert het generated-bestand |
| `~/.config/gtk-4.0/gtk.css` | installer (statisch) | GTK4; importeert het generated-bestand |
| `~/.config/gtk-3.0/settings.ini` | installer (statisch) | GTK3; kiest Adwaita-dark en Papirus-Dark |
| `~/.config/gtk-4.0/settings.ini` | installer (statisch) | GTK4; kiest Adwaita-dark en Papirus-Dark |

De statische `gtk.css` bestaat alleen uit een `@import` van het
generated-bestand. Daardoor blijft de import stabiel als het palet verandert.
De `generated/`-mappen worden niet in Git opgenomen en blijven bij een
herinstallatie in kopieermodus bewaard.

## GTK

De kleuren staan als `@define-color`-namen in de generated CSS:

- `theme_bg_color` en `theme_base_color` voor verhoogde vlakken;
- `insensitive_bg_color` voor het donkere venster- en knopvlak;
- `theme_selected_bg_color` / `theme_selected_fg_color` voor selecties;
- `theme_fg_color`, `theme_text_color` en `insensitive_fg_color` voor tekst;
- `borders`, `unfocused_borders`, `warning_color`, `error_color` en
  `success_color` voor randen en statuskleuren.

Daarnaast definieert de generator libadwaita-namen zoals `window_bg_color`,
`view_bg_color`, `headerbar_bg_color`, `card_bg_color`, `popover_bg_color`,
`accent_bg_color` en `destructive_bg_color`. Widgets die geen eigen kleur
krijgen, vallen terug op Adwaita-dark. De regels in de CSS geven vensters,
titelbalken, knoppen, invoervelden, lijsten, menu's, tabbladen, schuifbalken,
schakelaars, selectievakjes, voortgangsbalken, tooltips, kalenders en
zijbalken dezelfde donkere afwerking met 8px-hoeken en het wallpaperaccent.

De `settings.ini` kiest `Adwaita-dark` als basis en `Papirus-Dark` als
icoonthema. De gegenereerde CSS komt daar als gebruikersprovider bovenop;
daardoor blijven ook onderdelen die niet expliciet gestyled zijn donker.

## Qt

Qt heeft geen eigen kleurenbestand nodig. De Simterlinux-sessies zetten:

```sh
QT_QPA_PLATFORMTHEME=gtk3
QT_STYLE_OVERRIDE=Fusion
```

De GTK3-platformthema-plugin leest dezelfde GTK-kleuren als GTK-apps. Fusion
zorgt voor een voorspelbare widgetvorm op zowel Qt5 als Qt6. Dat is bewust
één instelling voor beide Qt-versies: `qt5ct` werkt alleen voor Qt5 en
`qt6ct` alleen voor Qt6, waardoor je in één sessie altijd één van beide
ongestijld laat. De GTK3-brug werkt voor allebei.

De plugin leest voor vensters, knoppen en invoervelden bewust
`insensitive_bg_color` respectievelijk `theme_bg_color`. Daarom staan die
twee standaardkleuren in de GTK-CSS op het donkere venster- en surfaceniveau.
Zo krijgt een Qt-venster dezelfde achtergrond als de balk en krijgen
invoervelden hetzelfde verhoogde vlak als GTK-invoervelden.

De omgevingsvariabelen staan in:

- `config/bspwm/simterlinux-session` (de sessiewrapper);
- `config/bspwm/bspwmrc` (geldt ook voor het standaard-BSPWM-item van SDDM);
- `config/hypr/conf.d/environment.lua`.

Ze worden alleen gezet als de gebruiker ze niet al zelf heeft overschreven
(BSPWM) of als onderdeel van de Hyprland-sessie. In de LXQt-sessie blijven
Qt-apps het LXQt-thema volgen; de GTK-CSS is wel gebruikersbreed en maakt
GTK-apps ook daar donker. De LXQt-configuratie zelf wordt niet gewijzigd.

## Rofi

`config/rofi/config.rasi` importeert `generated/simter.rasi`. De generator
schrijft daarin dezelfde kleurrollen als hierboven, plus transparante
accenttinten voor de geselecteerde rij. De maten staan in `em`, zodat Rofi
bij 150% dezelfde verhoudingen houdt als de balk. De wrapper `simter-rofi`
controleert vóór elk menu of het Rofi-thema nieuwer is dan `palette.json` en
draait zo nodig `simter-theme --quiet`. Zo werkt het thema in alle drie de
sessies, ook in LXQt zonder draaiende balk. Details en alle menu's staan in
[`rofi.md`](rofi.md).

## Gebruiken

```sh
simter-theme                 # CSS en Rofi-thema opnieuw genereren
simter-theme --dry-run       # volledige inhoud tonen zonder te schrijven
simter-theme --paths         # gebruikte paden als JSON
simter-theme --quiet         # geen succesmelding (voor autostart)
```

Na een wallpaper- of accentwissel doet de balk dit automatisch. Handmatig
draaien is nuttig na het aanpassen van `palette.json` of om te controleren
welke bestanden gebruikt worden.

Tijdens de ontwikkeling, vóór de installer, schrijft het script naar
`config/gtk-{3,4}.0/generated/` en `config/rofi/generated/` in de repo. Na de
installatie wijzen `~/.config/gtk-{3,4}.0` en `~/.config/rofi` naar de repo
(symlinkmodus) of naar de geïnstalleerde kopie. De omgevingvariabelen
`SIMTER_GTK3_CONFIG`, `SIMTER_GTK4_CONFIG`, `SIMTER_ROFI_CONFIG` en
`SIMTER_PALETTE` overschrijven de paden voor tests.

## Controleren

```sh
# CSS van GTK3 laten parsen (geen uitvoer = geen fouten)
python3 - <<'PY'
import gi
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk
provider = Gtk.CssProvider()
provider.load_from_path(
    "/home/simon/.config/gtk-3.0/generated/simterlinux.css")
print("GTK3-CSS ok")
PY

# GTK4 laten parsen; alleen waarschuwingen zijn interessant
XDG_CONFIG_HOME="$HOME/.config" gtk4-query-settings >/dev/null

# Optioneel: een GTK4-interface naar PNG renderen voor een visuele check
# gtk4-builder-tool render voorbeeld.ui /tmp/gtk4-thema.png

# Qt-palet controleren (PyQt6 is op deze machine aanwezig)
QT_QPA_PLATFORMTHEME=gtk3 QT_STYLE_OVERRIDE=Fusion \
python3 - <<'PY'
from PyQt6.QtWidgets import QApplication
from PyQt6.QtGui import QPalette
app = QApplication([])
for role in ("Window", "WindowText", "Base", "Text", "Highlight"):
    print(role, app.palette().color(getattr(QPalette.ColorRole, role)).name())
PY
```

Bij een correct thema meldt Qt voor `Window` de achtergrondkleur uit
`palette.json`, voor `Text` de tekstkleur en voor `Highlight` het accent.

## Probleemoplossing

**GTK-apps blijven licht.** Controleer of
`~/.config/gtk-3.0/gtk.css` en `~/.config/gtk-4.0/gtk.css` bestaan en of
`generated/simterlinux.css` niet leeg is. Draai `simter-theme` opnieuw en
start de app volledig opnieuw. Bij een GTK4/libadwaita-app kan een lopend
proces de CSS hebben geladen vóór de laatste paletwissel.

**Qt-apps blijven licht.** Controleer in de sessie:

```sh
printf '%s\n' "$QT_QPA_PLATFORMTHEME" "$QT_STYLE_OVERRIDE" "$GTK_THEME"
```

Verwacht: `gtk3`, `Fusion` en `Adwaita:dark`. Ontbreken de plugins, installeer
dan `qt5-gtk-platformtheme` en `qt6-gtk-platformtheme`. Start de app opnieuw;
een draaiend Qt-programma leest de omgevingsvariabelen niet opnieuw.

**Het accent klopt niet.** `palette.json` is de bron. Kies in de
instellingenwidget een andere wallpaper of het fallbackaccent, of draai
`simter-theme` na het aanpassen van het bestand. De balk, de GTK/Qt-thema's
en de Rofi-menu's gebruiken exact dezelfde waarden.

**Rofi gebruikt het oude thema.** Draai `simter-theme` of start het menu via
`simter-rofi`; die wrapper vergelijkt de tijdstempels van `palette.json` en
`generated/simter.rasi` en werkt het thema zo nodig bij. Zie
[`rofi.md`](rofi.md).

**Rofi meldt "Toegang geweigerd" voor het thema.** Het generated-bestand is
niet leesbaar, bijvoorbeeld door een eerdere run als root (mode 600).
`simter-rofi` detecteert dat en genereert het opnieuw; `simter-theme` schrijft
de bestanden nu met mode 644. Handmatig: verwijder
`~/.config/rofi/generated/simter.rasi` en draai `simter-theme`. Zie ook
[`rofi.md`](rofi.md).

**Alles is donker, maar LXQt ziet er anders uit.** Dat is de bedoeling: de
LXQt-paneel- en Qt-configuratie blijven ongemoeid. De gebruikersbrede
GTK-CSS beïnvloedt alleen GTK-apps; Qt-apps in LXQt volgen het LXQt-thema.
Het Rofi-menu gebruikt wel het Simter-palet, ook in LXQt.

**Terugdraaien.** `./uninstall.sh` herstelt de oorspronkelijke
`~/.config/gtk-3.0`, `~/.config/gtk-4.0` en `~/.config/rofi` uit de back-up
en verwijdert de Simterlinux-links. `--purge` verwijdert ook `palette.json`
en de cache; de back-upmap blijft staan.
