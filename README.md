# Simterlinux

Simterlinux is een donkere, compacte Linux-desktop voor deze machine: Debian
sid met een eigen Quickshell-balk en twee extra sessies naast de bestaande
LXQt-desktop. Je kiest bij het inloggen voor **LXQt**, **BSPWM** of
**Hyprland**; alle drie gebruiken dezelfde balk, dezelfde instellingen en
dezelfde wallpaper/palet-engine.

- **LXQt** blijft intact en is de veilige terugvaloptie. Alleen de
  gemarkeerde Simterlinux-sneltoetsen (standaard `Super+B` voor Chrome)
  worden toegevoegd.
- **BSPWM** is de X11-sessie met tegelindeling, picom en sxhkd.
- **Hyprland** is de Wayland-sessie met dezelfde indeling en sneltoetsen.
- De **balk** (Quickshell) toont werkbladen, klok, weer, updates, volume
  (afspelen en opnemen), netwerk, systeemvak, Bluetooth, instellingen en het
  powermenu.
- **GTK en Qt** delen hetzelfde donkere thema: de balk, GTK3/GTK4-apps en
  Qt-apps nemen de kleuren uit de wallpaper over.

De projectdocumentatie staat in [`docs/`](docs/):

| Document | Onderwerp |
| --- | --- |
| [`docs/install.md`](docs/install.md) | installeren, sessiekeuze en terugdraaien |
| [`docs/architecture.md`](docs/architecture.md) | opbouw van de balk en QML |
| [`docs/theming.md`](docs/theming.md) | één donker thema voor GTK, Qt en de balk |
| [`docs/bspwm.md`](docs/bspwm.md) | BSPWM-sessie, autostart en sneltoetsen |
| [`docs/hyprland.md`](docs/hyprland.md) | Hyprland-config, NVIDIA en autostart |
| [`docs/nvidia-status.md`](docs/nvidia-status.md) | NVIDIA 620, KMS en het zwarte-scherm-incident |
| [`docs/Simterlinux-handleiding.pdf`](docs/Simterlinux-handleiding.pdf) | uitgebreide handleiding als PDF |
| [`PROGRESS.md`](PROGRESS.md) | voortgang, keuzes en testverslagen |

## Vereisten

De machine draait Debian sid met X11, SDDM en een NVIDIA RTX 3060. Nodig zijn
onder meer:

- Quickshell 0.3.2 in `~/.local/opt/quickshell` (wrapper
  `~/.local/bin/quickshell`);
- BSPWM, sxhkd, picom, feh, kitty en pcmanfm-qt (qterminal blijft als
  terugval geïnstalleerd);
- Hyprland 0.57.2 of nieuwer, hyprpaper, hypridle, hyprlock,
  hyprpolkitagent en hyprland-guiutils (dialoogvensters);
- `wpctl` (PipeWire/WirePlumber), NetworkManager (`nmcli`), een SNI-tray,
  `maim`/`xclip`, `grim`/`slurp`/`wl-clipboard`, **Rofi 2.0 of nieuwer**
  (X11 én Wayland), `libnotify-bin`, `dunst`/`fnott`;
- voor het donkere thema: Adwaita-dark (`gnome-themes-extra`),
  Papirus-Dark en de Qt-GTK3-platformthema's (`qt5-gtk-platformtheme`,
  `qt6-gtk-platformtheme`);
- voor Hyprland: NVIDIA-driver 620.70.10 met
  `nvidia_drm.modeset=1 nvidia_drm.fbdev=0`.

De pakketlijst staat in [`packages.txt`](packages.txt); installeren kan met:

```sh
pkexec ./scripts/install-packages.sh
```

Controleer vóór de eerste Hyprland-login:

```sh
cat /sys/module/nvidia_drm/parameters/modeset   # Y
cat /sys/module/nvidia_drm/parameters/fbdev     # N
nvidia-smi --query-gpu=driver_version --format=csv,noheader
```

## Installeren

```sh
cd ~/projecten/Simterlinux

./install.sh --dry-run     # tonen wat er gebeurt
./install.sh               # symlinks naar de repo, sessies in ~/.local/share
sudo ./install.sh --system # sessiebestanden systeembreed voor SDDM
```

Standaard maakt de installer **symlinks**. Een wijziging in de repo is dan
meteen actief. Wil je een zelfstandige kopie (bijvoorbeeld omdat de repo gaat
verhuizen), gebruik dan `./install.sh --copy`.

De installer plaatst:

- `~/.config/quickshell/{simter-bar,lib,bluetooth}`;
- `~/.config/{hypr,bspwm,picom,kitty,fastfetch,rofi}`;
- `~/.config/gtk-3.0` en `~/.config/gtk-4.0`;
- `simter-*`-scripts in `~/.local/bin`;
- `bspwm-simterlinux.desktop`, `hyprland-simterlinux.desktop` en
  `simter-menu.desktop` (in `~/.local/share/applications`);
- de gegenereerde `theme.sh`, `theme.lua`, `monitor.lua`, GTK-CSS en het
  Rofi-thema.

Met `--system` komen de sessiebestanden in
`/usr/local/share/{xsessions,wayland-sessions}`, waar SDDM ze leest. Zonder
`--system` blijven ze in `~/.local/share/...`; de bestaande
`bspwm.desktop` en `hyprland.desktop` van de distributie werken dan ook,
omdat beide `~/.config/bspwm/bspwmrc` respectievelijk
`~/.config/hypr/hyprland.lua` lezen.

Na de installatie: uitloggen en bij SDDM de gewenste sessie kiezen.
`install.sh` laat de bestaande LXQt-instellingen intact. Alleen de
gemarkeerde Simterlinux-sneltoets voor Google Chrome (`Super+B`) wordt aan
`~/.config/lxqt/globalkeyshortcuts.conf` toegevoegd;
`~/.config/pcmanfm-qt` en de bestaande Bluetooth-autostart blijven
ongewijzigd.

## Terminal en systeeminfo

**Kitty** is de standaardterminal in BSPWM en Hyprland (`Super+Return`). De
configuratie staat in `config/kitty/kitty.conf`: Hack 16 pt, een
halfdoorzichtige donkere achtergrond (88%, met picom/Hyprland-blur) en het
Simter-palet. De letters blijven volledig dekkend; `Ctrl+Shift+A`, `M` en
`Ctrl+Shift+A`, `L` maken de achtergrond tijdelijk meer of minder
doorzichtig.
In de LXQt-sessie is kitty op deze machine via QtXDG de standaardterminal
(`XDG_CURRENT_DESKTOP=LXQt qtxdg-mat def-terminal -s kitty.desktop`);
qterminal blijft als terugval geïnstalleerd en de LXQt-sneltoets
`Ctrl+Alt+T` start daar ook kitty. Alleen de systeembrede
`x-terminal-emulator`-alternative staat nog op qterminal; zet die met
`sudo update-alternatives --set x-terminal-emulator /usr/bin/kitty`.

**fastfetch** gebruikt `config/fastfetch/config.jsonc`. De uitvoer is
geïnspireerd op Debian, toont de distro als **Simter Linux** en gebruikt
hetzelfde blauwe accent en dezelfde donkere achtergrond als de rest van de
desktop:

```sh
fastfetch
```

## De balk

De balk staat standaard **bovenaan**, zwevend, 34 px hoog met 8 px marge en
150%-schaal. Van links naar rechts:

| Onderdeel | Gedrag |
| --- | --- |
| Werkbladen | klik op een nummer om te wisselen; actief werkblad is gemarkeerd |
| Klok | tijd en datum |
| Weer | klik voor details; Eindhoven via Open-Meteo, verversing elke 15 minuten |
| Updates | klik voor apt- en Flatpak-teller plus pakketlijst; verversknop en kitty-updater |
| Volume | klik voor volume, mute en apparaatkeuze (afspelen/opnemen); scrollen past het uitvoervolume aan |
| Netwerk | klik voor verbinding, interface en adres |
| Systeemvak | SNI-iconen; klik om te activeren, rechtsklik voor het menu |
| Bluetooth | gedeelde popup met status, zoeken en apparaten |
| Instellingen | thema, balk, sneltoetsen, BSPWM, Hyprland en systeem |
| Powermenu | vergrendelen, slaapstand, afmelden, herstarten, afsluiten |

Alle popups delen één groep: er is er hoogstens één tegelijk open. Sluiten
kan met de ✕, met Escape of door buiten de popup te klikken, voor zover de
windowmanager de focus doorgeeft. De ✕ en het balkicoon werken altijd. De
instellingen-popup blijft bewust open wanneer het sneltoetsenvenster focus
krijgt.

In de LXQt-sessie kan de balk los worden gestart zonder het paneel te
verstoren:

```sh
SIMTER_TEST=1 quickshell -c simter-bar
```

In testmodus reserveert de balk geen ruimte en weigert het powermenu acties.
Een wallpaper- of themawijziging werkt wel gewoon.

## Rofi-menu

Rofi is het menu in alle drie de desktopsessies. Het uiterlijk komt uit
hetzelfde `palette.json` als de balk, GTK en Qt: `simter-theme` schrijft
`~/.config/rofi/generated/simter.rasi`, met dezelfde achtergrond, randen,
tekstkleuren, hoekradius en hetzelfde wallpaperaccent. Een wallpaperwissel
werkt de menu's dus meteen bij. In LXQt werkt Rofi ook zonder dat de
Quickshell-balk draait.

| Sneltoets / commando | Menu |
| --- | --- |
| `Super+R` | applicaties starten (`simter-rofi apps`) |
| `Super+Tab` | vensterwisselaar (`simter-rofi windows`) |
| `Super+D` | hoofdmenu (`simter-rofi menu`) |
| `simter-rofi power` | vergrendelen, slaapstand, afmelden, herstarten, afsluiten |
| `simter-rofi screenshot` | schermafdruk naar klembord of PNG |
| `simter-rofi dmenu` | stdin als Rofi-dmenu |

Het hoofdmenu bevat **Applicaties**, **Vensters**, **Opdracht**,
**Systeem**, **Schermafdruk**, eventueel **Klembord** (Hyprland) en
**Energie**. Afmelden, herstarten en afsluiten vragen eerst om bevestiging.
In LXQt staat hetzelfde menu als **Simterlinux-menu** in het
applicatiemenu. De volledige uitleg staat in [`docs/rofi.md`](docs/rofi.md).

## Thema

De balk, GTK3/GTK4-apps, Qt-apps en Rofi gebruiken hetzelfde donkere palet.
`Palette.qml` haalt het accent en de tinten uit de wallpaper en schrijft
`~/.config/simterlinux/palette.json`. Daarna genereert `simter-theme` de
GTK-CSS voor `~/.config/gtk-3.0` en `~/.config/gtk-4.0` én het Rofi-thema.
Qt-apps volgen dezelfde kleuren via `QT_QPA_PLATFORMTHEME=gtk3` en de
Fusion-widgetstijl; dat werkt voor zowel Qt5 als Qt6.

De gebruikersbrede GTK-CSS maakt ook GTK-apps in de LXQt-sessie donker. De
LXQt-paneel- en Qt-configuratie zelf blijven ongewijzigd. Details, het
kleurenoverzicht en probleemoplossing staan in
[`docs/theming.md`](docs/theming.md).

## Instellingen

Klik op het tandwiel. De widget schrijft naar
`~/.config/simterlinux/settings.json`; alle widgets lezen daaruit.

| Tab | Wat je instelt |
| --- | --- |
| **Thema** | wallpaper kiezen (of bladeren), automatisch wisselen met een interval in minuten, accent uit de wallpaper, donker palet |
| **Balk** | positie, zwevend, hoogte, marge, transparantie en zichtbare widgets |
| **Sneltoetsen** | overzicht voor BSPWM, Hyprland en LXQt; toetsen aanpassen, toevoegen, uitschakelen en herstellen |
| **BSPWM** | gaps, randbreedte, afgeronde hoeken |
| **Hyprland** | idem, plus connector, modus, positie en monitorschaal |
| **Systeem** | interface-schaal voor de volgende BSPWM-login |

Een wallpaperwissel werkt de balk meteen bij: `Palette.qml` leest de kleuren
met `ColorQuantizer` en schrijft `~/.config/simterlinux/palette.json`. Met
**Automatisch wisselen** aan kiest de instellingenwidget na het ingestelde
aantal minuten de volgende wallpaper uit de lijst; dat gebeurt ook buiten de
geopende popup. De WM-widget schrijft daaruit `config/{bspwm,hypr}/generated/`
en past een draaiende BSPWM of Hyprland live aan met `bspc`/`hyprctl`.
Hetzelfde palet gaat via `simter-theme` naar de GTK-CSS, zodat balk, GTK en
Qt bij een wissel dezelfde kleuren houden. De wallpaper zelf gaat via
`simter-set-wallpaper` naar `feh` (X11) of `hyprpaper` (Wayland).

Het tabblad **Sneltoetsen** toont alle sneltoetsen van BSPWM, Hyprland en
LXQt in één lijst. De standaardsneltoetsen van BSPWM en Hyprland kun je
aanpassen, uitschakelen of herstellen; de Chrome-standaard geldt voor alle
drie de desktops. Met **Toevoegen** maak je een eigen sneltoets voor een van
de drie desktops. Het bewerkformulier opent een
apart venster, omdat de balk-popup op X11 geen toetsenbordfocus krijgt. De
keuzes staan in `~/.config/simterlinux/keybinds.json`;
`scripts/simter-keybinds` schrijft daaruit `hypr/generated/keybinds.lua` en
`bspwm/generated/sxhkdrc` en herlaadt een draaiende BSPWM of Hyprland.
LXQt-systeemsneltoetsen worden alleen getoond; met **LXQt-editor openen**
bewerk je ze in LXQt zelf. De standaard Chrome-toets en eigen LXQt-toetsen
worden aan de LXQt-config toegevoegd.

## Sneltoetsen

Hoofdmodifier is **Super**. De indeling van BSPWM en Hyprland is zoveel
mogelijk gelijk. Dit zijn de standaardwaarden; pas ze aan via
**Instellingen → Sneltoetsen**.

| Toets | Actie |
| --- | --- |
| `Super+Return` | kitty |
| `Super+E` | pcmanfm-qt |
| `Super+B` | Google Chrome (BSPWM, Hyprland en LXQt) |
| `Super+R` | applicatiemenu (Rofi) |
| `Super+Tab` | vensterwisselaar (Rofi) |
| `Super+D` | Simterlinux-menu (Rofi) |
| `Super+Q` | venster sluiten |
| `Super+V` | zwevend aan/uit |
| `Super+F` | volledig scherm |
| `Super+P` | pseudo-tegel |
| `Super+O` | vastzetten/sticky |
| `Super+J` | splitsing wisselen (Hyprland) / focus sibling (BSPWM) |
| `Super+pijlen` | focus verplaatsen |
| `Super+Shift+pijlen` | venster verplaatsen |
| `Super+1` … `Super+0` | werkblad 1 … 10 |
| `Super+Shift+1` … `0` | venster naar werkblad 1 … 10 |
| `Super+scrollen` | volgend/vorig werkblad |
| `Super+L` | vergrendelen |
| `Super+Shift+R` | WM-config herladen |
| `Print` | schermafdruk naar klembord |
| `Super+Shift+S` | gebied kiezen en naar klembord |
| `XF86Audio*` | volume en mute via `wpctl` |

`Super+B` start Google Chrome in alle drie de sessies. In BSPWM en Hyprland
komt de toets uit de gedeelde sneltoetsenlijst; in LXQt voegt
`simter-keybinds` hem als eigen LXQt-sneltoets toe.

Alleen Hyprland:

| Toets | Actie |
| --- | --- |
| `Super+\`` | speciaal (scratchpad-)werkblad |
| `Super+Shift+\`` | venster naar speciaal werkblad |
| `Super+Shift+V` | klembordgeschiedenis (`cliphist` + Rofi) |
| `Super+muis slepen` | venster verplaatsen |
| `Super+rechtermuissleep` | formaat wijzigen |

Alleen BSPWM:

| Toets | Actie |
| --- | --- |
| `Super+linkermuisknop` | venster onder de cursor focussen |

Uitloggen, herstarten en afsluiten gaan bewust via het powermenu met
bevestiging; er is geen destructieve sneltoets.

## Bestanden en paden

| Pad | Doel |
| --- | --- |
| `config/quickshell/bar` | balk-shell en widgets |
| `config/quickshell/lib` | gedeelde QML: thema, config, palet, popups |
| `config/quickshell/bluetooth` | host voor de bestaande LXQt-Bluetooth-widget |
| `config/hypr` | Hyprland-config (Lua) en hulpmiddelen |
| `config/bspwm` | BSPWM, sxhkd en sessiewrapper |
| `config/picom` | compositor-config voor BSPWM |
| `config/gtk-3.0`, `config/gtk-4.0` | basis en generated donker GTK-thema |
| `config/rofi` | Rofi-config, menu-item en generated thema |
| `scripts/set-wallpaper` | wallpaper kiezen en toepassen |
| `scripts/simter-update-check` | apt- en Flatpak-updates als JSON |
| `scripts/simter-wm-settings` | WM-instellingen genereren en live toepassen |
| `scripts/simter-keybinds` | sneltoetsen beheren, genereren en live herladen |
| `scripts/simter-theme` | GTK3/GTK4- en Rofi-thema uit `palette.json` genereren |
| `scripts/simter-rofi` | menu's, vensterwisselaar, energie en schermafdrukken |
| `scripts/simter-vibetyper` | Vibe Typer-AppImage vinden en autostarten |
| `~/.config/simterlinux/settings.json` | gebruikersinstellingen |
| `~/.config/simterlinux/keybinds.json` | aangepaste en eigen sneltoetsen |
| `~/.config/simterlinux/palette.json` | palet uit de wallpaper |
| `~/.config/hypr/generated/keybinds.lua` | gegenereerde Hyprland-sneltoetsen |
| `~/.config/bspwm/generated/sxhkdrc` | gegenereerde BSPWM-sneltoetsen |
| `~/.config/gtk-{3,4}.0/generated/simterlinux.css` | gegenereerd donker GTK-thema |
| `~/.config/rofi/generated/simter.rasi` | gegenereerd Rofi-thema |
| `~/.local/share/applications/simter-menu.desktop` | Rofi-menu in de applicatiemenu's |
| `~/.local/state/simterlinux/` | logs, waaronder `wallpaper.log`, `rofi.log` en `keybinds.log` |
| `~/.local/state/simterlinux/install/manifest.tsv` | wat de installer plaatste |

## Probleemoplossing

**De balk verschijnt niet.** Controleer of de symlinks bestaan
(`ls -l ~/.config/quickshell`) en start handmatig:

```sh
quickshell -c simter-bar
```

Bekijk de meldingen op de terminal of in
`~/.local/state/simterlinux/`. Ontbreekt `~/.local/bin/simter-set-wallpaper`,
dan werkt de balk maar niet de wallpaperwissel; draai `./install.sh` opnieuw.

**Geen BSPWM- of Hyprland-item bij SDDM.** Zonder `--system` staan de
sessiebestanden in `~/.local/share/...`, die SDDM niet leest. Gebruik
`sudo ./install.sh --system`, of kies het bestaande `bspwm`/`Hyprland`-item.

**Zwart scherm met alleen een cursor onder Hyprland.** Dit is het bekende
NVIDIA-probleem. Wissel naar een TTY, bekijk
`~/.local/share/hyprland/hyprland.log` en controleer `modeset=Y`,
`fbdev=N` en de GLX-symlink `libglxserver_nvidia.so`. Zet zo nodig beide
`nvidia_drm.*`-parameters tijdelijk uit in GRUB. Details:
[`docs/nvidia-status.md`](docs/nvidia-status.md).

**Verkeerde schaal.** Hyprland schaalt via de compositor; zet daar géén
`QT_SCALE_FACTOR` of `GDK_SCALE` bij. BSPWM gebruikt de toolkit-schaal uit
`generated/theme.sh` (`SIMTER_SCALING`) en schaalt daarmee ook gaps, randen,
rounding en de balkpadding naar fysieke pixels. `Xft.dpi` blijft 96 om
dubbele Qt-schaling te voorkomen. Pas de schaal aan via **Systeem** en log
opnieuw in.

**GTK- of Qt-apps blijven licht.** Controleer of
`~/.config/gtk-{3,4}.0/generated/simterlinux.css` bestaat en of in de sessie
`QT_QPA_PLATFORMTHEME=gtk3` en `QT_STYLE_OVERRIDE=Fusion` staan. Draai
`simter-theme` opnieuw en start de app volledig opnieuw; een draaiend
programma leest de CSS of omgevingsvariabelen niet altijd opnieuw. Zie
[`docs/theming.md`](docs/theming.md).

**Rofi opent zonder Simterlinux-thema.** Controleer of
`~/.config/rofi/generated/simter.rasi` bestaat en draai daarna
`simter-theme`. Start Rofi via `simter-rofi` in plaats van `rofi`; de
wrapper controleert het thema en werkt het bij als `palette.json` nieuwer
is. Zie [`docs/rofi.md`](docs/rofi.md).

**Een sneltoets werkt niet of een oude toets blijft actief.** Controleer
eerst het overzicht en de gegenereerde bestanden:

```sh
simter-keybinds --json
simter-keybinds --write
```

BSPWM gebruikt `~/.config/bspwm/generated/sxhkdrc` zodra dat bestaat.
Herlaad sxhkd met `pkill -USR1 -x sxhkd` of laat de sneltoetseneditor
opslaan; die herstart sxhkd als het met de oude statische config draait.
Hyprland herlaadt met `hyprctl reload`. Onder LXQt worden alleen de eigen
Simterlinux-sneltoetsen aan `~/.config/lxqt/globalkeyshortcuts.conf`
toegevoegd; de LXQt-systeemsneltoetsen blijven van LXQt zelf. Bij twijfel
staat de oorzaak in `~/.local/state/simterlinux/keybinds.log`. Een nieuwe
balkversie toont het tabblad pas na een herstart van de balk of de sessie.

**Wallpaper wordt niet toegepast.** Test het script:

```sh
simter-set-wallpaper --current
simter-set-wallpaper --list
```

Onder X11 is `feh` nodig, onder Hyprland `hyprpaper`. Hyprpaper 0.8.5 kan
de Debian-SVG's niet direct laden; het script zet ze daarom om naar PNG in
`~/.cache/simterlinux/wallpapers/`. Controleer
`~/.local/state/simterlinux/wallpaper.log`.

**Tray-iconen ontbreken.** Quickshell toont SNI-iconen. Heel oude
XEmbed-only trays verschijnen niet; start die app opnieuw of gebruik de
LXQt-sessie. Een menu werkt alleen als de app een DBusMenu implementeert.

**Popups sluiten niet met Escape.** Op X11 hangt dat af van de focus die de
windowmanager geeft. Gebruik de ✕ of klik op het balkicoon; dat werkt altijd.

**Updates blijven op 0.** De teller leest de lokale apt-lijsten en de
Flatpak-caches. Draai `apt update`, laat Bazaar of `flatpak update` de
Flatpak-samenvattingen verversen, of gebruik de verversknop in de
update-popup.

**Weer toont “Offline” of `--°`.** Open-Meteo is niet bereikbaar; de widget
gebruikt `~/.cache/simterlinux/weather.json` en probeert het later opnieuw.

**Powermenu doet niets.** Lock/reboot/shutdown vragen de juiste
polkit/logind-rechten. In testmodus (`SIMTER_TEST=1`) weigert het menu alles;
met `SIMTER_POWER_DRYRUN=1` worden alleen de commando's gelogd. Onder
Hyprland 0.55+ met de Lua-config moet het afmeldcommando de Lua-vorm gebruiken
(`hyprctl dispatch 'hl.dsp.exit()'`); de oude vorm `hyprctl dispatch exit`
faalt daar met een Lua-fout.

**Picom flikkert of is traag.** De config gebruikt `glx` en `dual_kawase`.
Probeer `backend = "xrender"` of start picom tijdelijk niet; BSPWM en de balk
werken ook zonder compositor.

**Sxhkd klaagt “combination is already grabbed”.** Dat gebeurt alleen in de
LXQt-sessie, waar LXQt dezelfde toetsen al gebruikt. In de echte BSPWM-sessie
is sxhkd de enige grabber.

## Terugdraaien

```sh
./uninstall.sh --dry-run
./uninstall.sh                  # gebruikersinstallatie terugdraaien
sudo ./uninstall.sh --system    # ook de systeembrede sessiebestanden
./uninstall.sh --purge          # ook settings.json, palette.json, keybinds.json en cache
```

De installer bewaart vervangen bestanden in
`~/.local/state/simterlinux/install/backup-<datum>/` en legt alles vast in
`manifest.tsv`. `uninstall.sh` zet die back-up terug en verwijdert alleen wat
Simterlinux zelf plaatste; de LXQt-configuratie blijft byte-for-byte gelijk,
behalve de door Simterlinux toegevoegde sneltoetsen. De back-upmap blijft na
het terugdraaien staan.

Voor een zwaarder herstel (bijvoorbeeld na een mislukte NVIDIA-update) is er
de Timeshift-snapshot van `@`; `@home` blijft daarbij intact. Zie
[`docs/nvidia-status.md`](docs/nvidia-status.md).

## Ontwikkelen

Tijdens de ontwikkeling kunnen alleen de Quickshell-mappen worden gekoppeld:

```sh
scripts/dev-link.sh
SIMTER_TEST=1 quickshell -c simter-bar
```

Nuttige controles:

```sh
Hyprland --verify-config -c config/hypr/hyprland.lua
sh -n config/bspwm/bspwmrc
bash -n install.sh uninstall.sh config/*/simterlinux-session
picom --config config/picom/picom.conf --diagnostics
scripts/simter-wm-settings --dry-run
scripts/simter-keybinds --dry-run
scripts/simter-keybinds --json
```

De balk heeft een IPC-interface voor tests:

```sh
quickshell ipc -c simter-bar show
quickshell ipc -c simter-bar call simter weatherInfo
quickshell ipc -c simter-bar call simter closePopups
```

Werk na elke stap `PROGRESS.md` bij en commit de wijziging.
