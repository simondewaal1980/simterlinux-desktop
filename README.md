# Simterlinux

Simterlinux is een donkere, compacte Linux-desktop voor deze machine: Debian
sid met een eigen Quickshell-balk en twee extra sessies naast de bestaande
LXQt-desktop. Je kiest bij het inloggen voor **LXQt**, **BSPWM** of
**Hyprland**; alle drie gebruiken dezelfde balk, dezelfde instellingen en
dezelfde wallpaper/palet-engine.

- **LXQt** blijft volledig intact en is de veilige terugvaloptie.
- **BSPWM** is de X11-sessie met tegelindeling, picom en sxhkd.
- **Hyprland** is de Wayland-sessie met dezelfde indeling en sneltoetsen.
- De **balk** (Quickshell) toont werkbladen, klok, weer, updates, volume,
  netwerk, systeemvak, Bluetooth, instellingen en het powermenu.

De projectdocumentatie staat in [`docs/`](docs/):

| Document | Onderwerp |
| --- | --- |
| [`docs/install.md`](docs/install.md) | installeren, sessiekeuze en terugdraaien |
| [`docs/architecture.md`](docs/architecture.md) | opbouw van de balk en QML |
| [`docs/bspwm.md`](docs/bspwm.md) | BSPWM-sessie, autostart en sneltoetsen |
| [`docs/hyprland.md`](docs/hyprland.md) | Hyprland-config, NVIDIA en autostart |
| [`docs/nvidia-status.md`](docs/nvidia-status.md) | NVIDIA 620, KMS en het zwarte-scherm-incident |
| [`PROGRESS.md`](PROGRESS.md) | voortgang, keuzes en testverslagen |

## Vereisten

De machine draait Debian sid met X11, SDDM en een NVIDIA RTX 3060. Nodig zijn
onder meer:

- Quickshell 0.3.2 in `~/.local/opt/quickshell` (wrapper
  `~/.local/bin/quickshell`);
- BSPWM, sxhkd, picom, feh, qterminal en pcmanfm-qt;
- Hyprland 0.57.2 of nieuwer, hyprpaper, hypridle, hyprlock,
  hyprpolkitagent en hyprland-guiutils (dialoogvensters);
- `wpctl` (PipeWire/WirePlumber), NetworkManager (`nmcli`), een SNI-tray,
  `maim`/`xclip`, `grim`/`slurp`/`wl-clipboard`, `wofi`, `dunst`/`fnott`;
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
- `~/.config/{hypr,bspwm,picom}`;
- `simter-*`-scripts in `~/.local/bin`;
- `bspwm-simterlinux.desktop` en `hyprland-simterlinux.desktop`;
- de gegenereerde `theme.sh`, `theme.lua` en `monitor.lua`.

Met `--system` komen de sessiebestanden in
`/usr/local/share/{xsessions,wayland-sessions}`, waar SDDM ze leest. Zonder
`--system` blijven ze in `~/.local/share/...`; de bestaande
`bspwm.desktop` en `hyprland.desktop` van de distributie werken dan ook,
omdat beide `~/.config/bspwm/bspwmrc` respectievelijk
`~/.config/hypr/hyprland.lua` lezen.

Na de installatie: uitloggen en bij SDDM de gewenste sessie kiezen.
`install.sh` raakt `~/.config/lxqt`, `~/.config/pcmanfm-qt` en de bestaande
Bluetooth-autostart nooit aan.

## De balk

De balk staat standaard **bovenaan**, zwevend, 34 px hoog met 8 px marge en
150%-schaal. Van links naar rechts:

| Onderdeel | Gedrag |
| --- | --- |
| Werkbladen | klik op een nummer om te wisselen; actief werkblad is gemarkeerd |
| Klok | tijd en datum |
| Weer | klik voor details; Eindhoven via Open-Meteo, verversing elke 15 minuten |
| Updates | klik voor de apt-teller en pakketlijst; verversknop en qterminal-updater |
| Volume | klik voor slider/mute, scrollen past het volume aan |
| Netwerk | klik voor verbinding, interface en adres |
| Systeemvak | SNI-iconen; klik om te activeren, rechtsklik voor het menu |
| Bluetooth | gedeelde popup met status, zoeken en apparaten |
| Instellingen | thema, balk, BSPWM, Hyprland en systeem |
| Powermenu | vergrendelen, slaapstand, afmelden, herstarten, afsluiten |

Alle popups delen één groep: er is er hoogstens één tegelijk open. Sluiten
kan met de ✕, met Escape of door buiten de popup te klikken, voor zover de
windowmanager de focus doorgeeft. De ✕ en het balkicoon werken altijd.

In de LXQt-sessie kan de balk los worden gestart zonder het paneel te
verstoren:

```sh
SIMTER_TEST=1 quickshell -c simter-bar
```

In testmodus reserveert de balk geen ruimte en weigert het powermenu acties.
Een wallpaper- of themawijziging werkt wel gewoon.

## Instellingen

Klik op het tandwiel. De widget schrijft naar
`~/.config/simterlinux/settings.json`; alle widgets lezen daaruit.

| Tab | Wat je instelt |
| --- | --- |
| **Thema** | wallpaper kiezen (of bladeren), accent uit de wallpaper, donker palet |
| **Balk** | positie, zwevend, hoogte, marge, transparantie en zichtbare widgets |
| **BSPWM** | gaps, randbreedte, afgeronde hoeken |
| **Hyprland** | idem, plus connector, modus, positie en monitorschaal |
| **Systeem** | interface-schaal voor de volgende BSPWM-login |

Een wallpaperwissel werkt de balk meteen bij: `Palette.qml` leest de kleuren
met `ColorQuantizer` en schrijft `~/.config/simterlinux/palette.json`. De
WM-widget schrijft daaruit `config/{bspwm,hypr}/generated/` en past een
draaiende BSPWM of Hyprland live aan met `bspc`/`hyprctl`. De wallpaper zelf
gaat via `simter-set-wallpaper` naar `feh` (X11) of `hyprpaper` (Wayland).

## Sneltoetsen

Hoofdmodifier is **Super**. De indeling is in beide sessies zoveel mogelijk
gelijk.

| Toets | Actie |
| --- | --- |
| `Super+Return` | qterminal |
| `Super+E` | pcmanfm-qt |
| `Super+R` | applicatiemenu (wofi) |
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

Alleen Hyprland:

| Toets | Actie |
| --- | --- |
| `Super+\`` | speciaal (scratchpad-)werkblad |
| `Super+Shift+\`` | venster naar speciaal werkblad |
| `Super+Shift+V` | klembordgeschiedenis (`cliphist`) |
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
| `scripts/set-wallpaper` | wallpaper kiezen en toepassen |
| `scripts/simter-update-check` | apt-updates als JSON |
| `scripts/simter-wm-settings` | WM-instellingen genereren en live toepassen |
| `~/.config/simterlinux/settings.json` | gebruikersinstellingen |
| `~/.config/simterlinux/palette.json` | palet uit de wallpaper |
| `~/.local/state/simterlinux/` | logs, waaronder `wallpaper.log` |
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

**Wallpaper wordt niet toegepast.** Test het script:

```sh
simter-set-wallpaper --current
simter-set-wallpaper --list
```

Onder X11 is `feh` nodig, onder Hyprland `hyprpaper`. De Debian-SVG werkt:
hyprpaper 0.8.5 is tegen librsvg gelinkt. Controleer
`~/.local/state/simterlinux/wallpaper.log`.

**Tray-iconen ontbreken.** Quickshell toont SNI-iconen. Heel oude
XEmbed-only trays verschijnen niet; start die app opnieuw of gebruik de
LXQt-sessie. Een menu werkt alleen als de app een DBusMenu implementeert.

**Popups sluiten niet met Escape.** Op X11 hangt dat af van de focus die de
windowmanager geeft. Gebruik de ✕ of klik op het balkicoon; dat werkt altijd.

**Updates blijven op 0.** De teller leest de apt-lijsten. Draai `apt update`
of gebruik de verversknop in de update-popup.

**Weer toont “Offline” of `--°`.** Open-Meteo is niet bereikbaar; de widget
gebruikt `~/.cache/simterlinux/weather.json` en probeert het later opnieuw.

**Powermenu doet niets.** Lock/reboot/shutdown vragen de juiste
polkit/logind-rechten. In testmodus (`SIMTER_TEST=1`) weigert het menu alles;
met `SIMTER_POWER_DRYRUN=1` worden alleen de commando's gelogd.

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
./uninstall.sh --purge          # ook settings.json, palette.json en cache
```

De installer bewaart vervangen bestanden in
`~/.local/state/simterlinux/install/backup-<datum>/` en legt alles vast in
`manifest.tsv`. `uninstall.sh` zet die back-up terug en verwijdert alleen wat
Simterlinux zelf plaatste; de LXQt-configuratie blijft byte-for-byte gelijk.
De back-upmap blijft na het terugdraaien staan.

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
```

De balk heeft een IPC-interface voor tests:

```sh
quickshell ipc -c simter-bar show
quickshell ipc -c simter-bar call simter weatherInfo
quickshell ipc -c simter-bar call simter closePopups
```

Werk na elke stap `PROGRESS.md` bij en commit de wijziging.
