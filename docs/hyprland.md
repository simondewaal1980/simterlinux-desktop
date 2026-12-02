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
│   ├── environment.lua       # Wayland-, Qt- en NVIDIA-variabelen
│   ├── general.lua           # gaps, randen, blur, schaduw, animaties
│   ├── input.lua             # toetsenbord, muis, touchpad, gestures
│   ├── binds.lua             # sneltoetsen
│   ├── rules.lua             # vensterregels
│   └── autostart.lua         # balk, wallpaper, meldingen, klembord
├── generated/                # runtime, niet in Git (stap 10)
│   ├── theme.lua             # kleuren en afmetingen (optioneel)
│   └── monitor.lua           # monitorregels (optioneel)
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
script live toe met `hyprctl keyword`.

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
- `quickshell -c simter-bar` (de balk).

De balk-symlink wordt in stap 11 door de installer gemaakt. Zonder die
symlink faalt alleen de balk; de rest van de sessie blijft werken.

## Sneltoetsen

Hoofdmodifier is **Super**.

| Toets | Actie |
| --- | --- |
| Super + Enter | qterminal |
| Super + E | pcmanfm-qt |
| Super + R | wofi (applicatiemenu) |
| Super + Q | venster sluiten |
| Super + V | zwevend aan/uit |
| Super + Shift + V | klembordgeschiedenis |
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

Uitloggen, herstarten en afsluiten verlopen via het powermenu in de balk,
met bevestiging. Er is bewust geen directe sneltoets voor destructieve
acties.

## Wallpaper, idle en lock

- `hyprpaper.conf` preloadt de Debian-standaardwallpaper als startwaarde.
  Tijdens de sessie past `scripts/set-wallpaper` de gekozen wallpaper toe
  via `hyprctl hyprpaper`. De keuze zelf staat in `settings.json`.
  `hyprpaper` 0.8.5 is tegen `librsvg-2` gelinkt en kan de Debian-SVG
  rechtstreeks laden; een PNG-conversie is niet nodig.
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
```

## Installatie (stap 11)

`install.sh` zet deze map (of een kopie) in `~/.config/hypr/` en maakt
`hyprland-simterlinux.desktop`, dat via `~/.local/bin/simter-hyprland-session`
de sessie-identiteit zet en daarna `start-hyprland` start. Zonder `--system`
komt het bestand in `~/.local/share/wayland-sessions`; met
`sudo ./install.sh --system` in `/usr/local/share/wayland-sessions`, waar
SDDM het standaard leest. Het bestaande `hyprland.desktop` blijft ook werken,
omdat Hyprland `~/.config/hypr/hyprland.lua` automatisch leest.

Zie `docs/install.md` voor installeren, kopiëren, back-ups en terugdraaien.
