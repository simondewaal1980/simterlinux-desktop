# Rofi-menusysteem

Simterlinux gebruikt **Rofi** als menu in alle drie de desktopsessies:
LXQt, BSPWM en Hyprland. Het menu gebruikt hetzelfde donkere palet als de
Quickshell-balk, GTK en Qt; het accent komt uit de wallpaper. De wrapper
`simter-rofi` kiest het juiste menu, werkt het thema bij als dat nodig is en
regelt de verschillen tussen X11 en Wayland.

Rofi 2.0 of nieuwer is nodig. De Debian-versie ondersteunt zowel X11 als
Wayland (layer-shell). Onder Hyprland gebruikt de vensterwisselaar het
`wlr-foreign-toplevel-management`-protocol.

## Menu's en sneltoetsen

| Sneltoets | Commando | Menu |
| --- | --- | --- |
| `Super+R` | `simter-rofi apps` | applicaties starten (`drun`) |
| `Super+Tab` | `simter-rofi windows` | vensterwisselaar |
| `Super+D` | `simter-rofi menu` | hoofdmenu met categorieën |
| — | `simter-rofi run` | commando uit `$PATH` |
| — | `simter-rofi ssh` | hosts uit de SSH-configuratie |
| — | `simter-rofi combi` | apps, vensters en commando's in één lijst |
| — | `simter-rofi power` | vergrendelen, slaapstand, afmelden, herstarten, afsluiten |
| — | `simter-rofi system` | instellingen, thema herladen, systeeminfo |
| — | `simter-rofi screenshot` | schermafdruk naar klembord of bestand |
| — | `simter-rofi clipboard` | klembordgeschiedenis (Hyprland) |
| — | `simter-rofi dmenu` | stdin als Rofi-dmenu |

Het hoofdmenu (`Super+D`) bevat de categorieën **Applicaties**,
**Vensters**, **Opdracht**, **Systeem**, **Schermafdruk**, op Hyprland ook
**Klembord**, en **Energie**. Elke categorie opent in dezelfde Rofi-stijl.
Met `Esc` sluit je een menu; met **Terug** ga je naar het hoofdmenu.

In de hyprland-sessie opent `Super+Shift+V` dezelfde klembordgeschiedenis
als `simter-rofi clipboard`: `cliphist` levert de fragmenten, Rofi toont ze
en `wl-copy` zet de keuze terug op het klembord.

### Energie

Vergrendelen en slaapstand gaan direct. Afmelden, herstarten en afsluiten
vragen eerst om bevestiging in een tweede Rofi-lijst. De commando's hangen
van de sessie af:

| Actie | Hyprland | BSPWM | LXQt/overig |
| --- | --- | --- | --- |
| Vergrendelen | `hyprlock` | `i3lock -c <palette-achtergrond>` | `lxqt-leave --lockscreen` |
| Afmelden | `hyprctl dispatch 'hl.dsp.exit()'` | `bspc quit` | `lxqt-leave --logout` |
| Herstarten | `systemctl reboot` | `systemctl reboot` | `systemctl reboot` |
| Afsluiten | `systemctl poweroff` | `systemctl poweroff` | `systemctl poweroff` |

In testmodus (`SIMTER_TEST=1`) worden energie-acties geblokkeerd, net als in
het powermenu van de balk. Met `SIMTER_ALLOW_POWER=1` zijn ze toch toe te
staan. `SIMTER_POWER_DRYRUN=1` logt het commando zonder het uit te voeren.
Alle acties komen in `~/.local/state/simterlinux/rofi.log`.

### Schermafdrukken

Rofi kiest automatisch de juiste hulpmiddelen:

- Hyprland: `grim`, `slurp` en `wl-copy`;
- X11 (LXQt/BSPWM): `maim` en `xclip`;
- **Naar bestand** bewaart een PNG in de map `Screenshots` onder de
  geconfigureerde afbeeldingenmap (meestal `~/Pictures/Screenshots`).

## Thema

Het thema wordt niet met de hand onderhouden. De keten is dezelfde als bij
GTK en Qt:

```text
wallpaper
   │
   ▼
Palette.qml (ColorQuantizer)
   │
   ├──► Theme.qml ───────────────► balk en popups
   │
   └──► palette.json
             │
             ▼
        simter-theme
             │
             ├──► ~/.config/gtk-{3,4}.0/generated/simterlinux.css
             └──► ~/.config/rofi/generated/simter.rasi
```

`config/rofi/config.rasi` importeert `generated/simter.rasi` en regelt
gedrag: fuzzy zoeken, Papirus-Dark-iconen, Hack 12, de vensterindeling en
de prompten. Het gegenereerde thema bevat:

- achtergrond `surface`, invoerveld `surfaceAlt` en randen `border`;
- tekst `text` en `textMuted`, accent `accent` en waarschuwing `danger`;
- een geselecteerde rij als transparant accent over de achtergrond;
- afmetingen in `em`, zodat 150% scaling dezelfde verhoudingen houdt;
- een hoekradius die aansluit bij de balk en de popups.

`simter-rofi` controleert vóór elk menu of `simter.rasi` bestaat en nieuwer
is dan `palette.json`. Zo niet, dan draait het een keer `simter-theme
--quiet`. Daardoor klopt het thema ook meteen na een wallpaperwissel, en
werkt het in LXQt zonder dat de balk of `Palette.qml` draait.

Op X11 geeft de wrapper Rofi dezelfde DPI als de rest van de desktop
(96 × `SIMTER_SCALING`, standaard 144). Op Wayland laat hij Rofi's eigen
monitor-DPI-detectie intact. `SIMTER_ROFI_DPI` overschrijft dit; gebruik
bijvoorbeeld `SIMTER_ROFI_DPI=120 simter-rofi apps` voor een groter menu.

## LXQt

Voor Rofi wordt de LXQt-configuratie niet aangepast. De installer plaatst
wel `~/.local/share/applications/simter-menu.desktop`, zodat
**Simterlinux Menu** in het LXQt-applicatiemenu verschijnt. Het item start
`simter-rofi menu`; dat werkt ook als de Quickshell-balk niet draait.

De optie **Systeem → Instellingen** opent de instellingenpopup van de balk
via Quickshell-IPC. Is de balk niet actief, dan verschijnt een melding en
blijft de rest van het menu gewoon werken.

De Rofi-sneltoetsen (`Super+R`, `Super+Tab` en `Super+D`) worden alleen in
BSPWM en Hyprland ingesteld. De LXQt-systeemsneltoetsen blijven ongemoeid;
daar start je het menu via het applicatiemenu of met `simter-rofi menu` in
een terminal.

## Bestanden

| Pad | Doel |
| --- | --- |
| `config/rofi/config.rasi` | Rofi-gedrag en import van het thema |
| `config/rofi/generated/simter.rasi` | gegenereerd kleurenthema (niet in Git) |
| `config/rofi/simter-menu.desktop` | menu-item voor LXQt en Rofi zelf |
| `scripts/simter-rofi` | menu-wrapper en scriptmodus |
| `scripts/simter-theme` | genereert GTK- én Rofi-thema's |
| `~/.config/rofi/generated/simter.rasi` | actief thema na installatie |
| `~/.local/share/applications/simter-menu.desktop` | geïnstalleerd menu-item |
| `~/.local/state/simterlinux/rofi.log` | log van menu-acties |

## Handmatig gebruiken en testen

```sh
simter-rofi                    # hoofdmenu
simter-rofi apps               # applicaties
simter-rofi windows            # vensters
simter-rofi system             # systeem submenu
simter-rofi help               # alle opties

simter-theme                   # thema opnieuw genereren
rofi -config config/rofi/config.rasi -dump-config
rofi -no-config -theme config/rofi/generated/simter.rasi -dump-theme
```

De laatste twee commando's horen zonder fouten af te ronden. `--dry-run`
van `simter-theme` toont de gegenereerde bestanden zonder ze te schrijven.

## Probleemoplossing

**Het menu is licht of ziet er standaard uit.** Het generated-thema
ontbreekt of is ouder dan het palet. Draai `simter-theme` en open het menu
opnieuw via `simter-rofi`. Controleer
`~/.config/rofi/generated/simter.rasi`.

**Rofi meldt "Toegang geweigerd" voor het thema.** Het bestand is dan niet
leesbaar, bijvoorbeeld omdat het ooit als root is gegenereerd (mode 600).
`simter-rofi` controleert de leesbaarheid en genereert het thema opnieuw;
`simter-theme` schrijft generated-bestanden met mode 644. Handmatig herstellen
kan met `rm ~/.config/rofi/generated/simter.rasi && simter-theme`. Is ook de
map niet schrijfbaar, herstel dan eerst de eigenaar met
`sudo chown -R "$USER:$USER" ~/.config/rofi/generated`.

**Rofi start niet onder Hyprland.** Rofi 2.0 heeft layer-shell nodig;
Hyprland ondersteunt dat. Controleer of de Debian-versie echt 2.0 of nieuwer
is (`rofi -version`) en of `WAYLAND_DISPLAY` in de sessie staat. Op oudere
Rofi-versies werkt alleen de X11-backend.

**De vensterwisselaar is leeg.** Rofi gebruikt onder X11 EWMH en onder
Hyprland `wlr-foreign-toplevel-management`. Een venster dat geen titel of
app-id levert, verschijnt niet. Gebruik in dat geval het applicatiemenu of
de balk.

**Verkeerde grootte.** Op X11 rekent de wrapper met `SIMTER_SCALING` uit
`generated/theme.sh`. Controleer die waarde of geef tijdelijk
`SIMTER_ROFI_DPI=144` mee. Op Wayland is de monitor-DPI leidend.

**Een energie-actie gebeurt niets.** Controleer `rofi.log`. In testmodus
(`SIMTER_TEST=1`) zijn de acties geblokkeerd; gebruik
`SIMTER_ALLOW_POWER=1` of start een echte sessie. Lock/reboot/shutdown
hebben dezelfde polkit/logind-rechten nodig als het powermenu van de balk.

**Het menu-item ontbreekt in LXQt.** Draai `./install.sh` opnieuw en
controleer of `~/.local/share/applications/simter-menu.desktop` bestaat.
LXQt leest de applicatiemenu's bij het inloggen; het item kan na een
herstart van het paneel nodig zijn.
