# Installeren en terugdraaien

`install.sh` en `uninstall.sh` in de hoofdmap van de repo zijn de definitieve
installer voor stap 11. Ze werken naast de bestaande LXQt-sessie en laten
`~/.config/lxqt`, `~/.config/pcmanfm-qt` en
`~/.config/autostart/quickshell-bluetooth.desktop` met rust.

## Installeren

```sh
cd ~/projecten/Simterlinux

./install.sh --dry-run          # eerst kijken wat er gebeurt
./install.sh --no-system        # symlinks, sessies in de gebruikersmap
./install.sh                    # idem, maar /usr/local/share als dat kan
sudo ./install.sh --system      # sessiebestanden systeembreed voor SDDM
```

Standaard maakt de installer **symlinks** naar de repo. Dat is handig tijdens
de ontwikkeling: een wijziging in de repo is direct actief. Wil je een
zelfstandige kopie (bijvoorbeeld omdat de repo mag verhuizen), gebruik dan:

```sh
./install.sh --copy
```

In kopieermodus blijven bestaande `generated/`-mappen van Hyprland en BSPWM
bewaard; de rest van de configuratie wordt ververst. Opnieuw installeren is
idempotent: bestaande, correcte symlinks en sessiebestanden worden niet
opnieuw geback-upt.

### Wat wordt geïnstalleerd

| Doel | Bron |
| --- | --- |
| `~/.config/quickshell/simter-bar` | `config/quickshell/bar` |
| `~/.config/quickshell/lib` | `config/quickshell/lib` |
| `~/.config/quickshell/bluetooth` | `config/quickshell/bluetooth` |
| `~/.config/hypr` | `config/hypr` |
| `~/.config/bspwm` | `config/bspwm` |
| `~/.config/picom` | `config/picom` |
| `~/.config/gtk-3.0` | `config/gtk-3.0` |
| `~/.config/gtk-4.0` | `config/gtk-4.0` |
| `~/.config/kitty` | `config/kitty` |
| `~/.config/fastfetch` | `config/fastfetch` |
| `~/.config/rofi` | `config/rofi` |
| `~/.local/bin/simter-set-wallpaper` | `scripts/set-wallpaper` |
| `~/.local/bin/simter-wm-settings` | `scripts/simter-wm-settings` |
| `~/.local/bin/simter-keybinds` | `scripts/simter-keybinds` |
| `~/.local/bin/simter-theme` | `scripts/simter-theme` |
| `~/.local/bin/simter-rofi` | `scripts/simter-rofi` |
| `~/.local/bin/simter-update-check` | `scripts/simter-update-check` |
| `~/.local/bin/simter-vibetyper` | `scripts/simter-vibetyper` |
| `~/.local/bin/simter-bspwm-session` | `~/.config/bspwm/simterlinux-session` |
| `~/.local/bin/simter-hyprland-session` | `~/.config/hypr/simterlinux-session` |
| `~/.local/share/applications/simter-menu.desktop` | `config/rofi/simter-menu.desktop` |

Daarna schrijft `simter-wm-settings --write --no-live` de gegenereerde
`theme.lua`, `monitor.lua` en `theme.sh`, zodat de eerste login meteen de
kleuren en afmetingen uit `settings.json`/`palette.json` gebruikt.
`simter-keybinds --write --no-live` schrijft aansluitend
`hypr/generated/keybinds.lua` en `bspwm/generated/sxhkdrc` met de
sneltoetsen uit `keybinds.json` (of de standaardwaarden); zonder die
bestanden vallen de WM-configs terug op hun statische lijst. `simter-theme --quiet` schrijft de GTK3- en GTK4-CSS en het
Rofi-thema `~/.config/rofi/generated/simter.rasi`. Qt gebruikt diezelfde
kleuren in de BSPWM- en Hyprland-sessies via de GTK3-platformthema-brug en
Fusion; Rofi gebruikt ze in alle drie de desktops. Zie
[`theming.md`](theming.md) en [`rofi.md`](rofi.md).

### Sessiekeuze

De installer maakt twee sessiebestanden:

- `bspwm-simterlinux.desktop` — start `simter-bspwm-session`, dat de
  150%-schaal zet en daarna `bspwm -c ~/.config/bspwm/bspwmrc` start;
- `hyprland-simterlinux.desktop` — start `simter-hyprland-session`, dat
  Hyprland via `start-hyprland` start (of direct `Hyprland` als die launcher
  ontbreekt).

Zonder `--system` belanden ze in `~/.local/share/xsessions` en
`~/.local/share/wayland-sessions`. SDDM leest die mappen standaard niet. Met
`--system` (of root) komen ze in `/usr/local/share/xsessions` en
`/usr/local/share/wayland-sessions`, die SDDM wel leest. `--system` vraagt om
sudo als dat nodig is; `--no-sudo` slaat het systeemdeel over.

De bestaande `bspwm.desktop` en `hyprland.desktop` van de distributie blijven
intact. Ze werken ook met de geïnstalleerde configuratie:

- Hyprland leest automatisch `~/.config/hypr/hyprland.lua`;
- het standaard-BSPWM-item leest `~/.config/bspwm/bspwmrc`; dat bestand zet
  nu zelf dezelfde 150%-schaal als de wrapper, voor de balk en de gestarte
  applicaties. De eigen Simterlinux-items zijn vooral voor de herkenbare naam
  en de expliciete sessie-identiteit.

### LXQt blijft intact

De installer laat de bestaande LXQt-configuratie intact. Wel schrijft
`simter-keybinds` één gemarkeerde Simterlinux-sneltoets naar
`~/.config/lxqt/globalkeyshortcuts.conf`: `Super+B` voor Google Chrome.
Alle bestaande LXQt-secties en opties blijven byte-for-byte staan. De
gebruikersbrede GTK-CSS in `~/.config/gtk-3.0` en `~/.config/gtk-4.0` geldt
wel voor GTK-apps in alle sessies, ook onder LXQt; Qt-apps in LXQt blijven
het LXQt-thema volgen. Zie [`theming.md`](theming.md). Het Rofi-menu is in
LXQt beschikbaar als **Simterlinux Menu** in het applicatiemenu; de
installer plaatst daarvoor alleen
`~/.local/share/applications/simter-menu.desktop` en past voor Rofi de
LXQt-configuratie niet aan. Zie [`rofi.md`](rofi.md).

De sneltoetseneditor toont de bestaande LXQt-systeemsneltoetsen alleen.
Voeg je in het tabblad **Sneltoetsen** een extra eigen sneltoets voor LXQt
toe, dan schrijft `simter-keybinds` alleen die ene regel met
`Comment=Simterlinux:` naar `~/.config/lxqt/globalkeyshortcuts.conf`; alle
andere LXQt-secties en opties blijven staan. Bij het terugdraaien verwijdert
`uninstall.sh` uitsluitend de door Simterlinux toegevoegde regels. De bestaande
`~/.config/quickshell/bluetooth`-link wordt alleen vervangen als hij nog niet
naar de repo wijst; in dat geval wordt de oude map eerst geback-upt. De
autostart `quickshell-bluetooth.desktop` en de hulpscripts
`~/.local/bin/quickshell-bluetooth` en `bluetooth-widget` blijven staan.

## Terugdraaien

```sh
./uninstall.sh --dry-run
./uninstall.sh                  # gebruikersinstallatie
sudo ./uninstall.sh --system    # ook systeembrede sessiebestanden
./uninstall.sh --purge          # ook settings.json, palette.json, keybinds.json en cache
```

De installer bewaart alles wat hij vervangt in
`~/.local/state/simterlinux/install/backup-<datum>/` en schrijft een
`manifest.tsv`. `uninstall.sh` leest dat manifest, verwijdert de door
Simterlinux geplaatste bestanden en zet de oorspronkelijke bestanden terug.
De back-upmap blijft daarna staan.

Bestanden die al vóór de installatie bestonden en al correct waren (zoals de
Quickshell-links uit de ontwikkeling) krijgen de actie `kept` en worden niet
verwijderd. De gedeelde `lib`/`bluetooth`-links blijven in de fallback staan,
zodat de LXQt-Bluetooth-widget blijft werken.

Zonder manifest (bijvoorbeeld na het wissen van de state-map) verwijdert het
script alleen herkenbare symlinks naar deze repo en de sessiebestanden in de
gebruikersmap. Kopieën en onbekende bestanden blijven met een melding staan.

## Getest in stap 11, 13, 14 en met de sneltoetseneditor

- `bash -n` voor `install.sh`, `uninstall.sh`, beide sessiewrappers en
  `bspwmrc`; `sh -n` voor `bspwmrc`.
- `./install.sh --dry-run` op de echte home: geen wijzigingen.
- Installatie en herinstallatie in een tijdelijke HOME (symlink- en
  kopieermodus): juiste links/kopieën, idempotent manifest, geen extra
  back-ups bij de tweede run.
- `uninstall.sh`: oorspronkelijke `~/.config/hypr` teruggezet, alle
  Simterlinux-links en sessiebestanden weg, LXQt-bestanden buiten de door
  Simterlinux toegevoegde sneltoetsen byte-for-byte ongewijzigd.
- Systeempad in een user-namespace met bind-mount op `/usr/local/share`:
  `--system` schrijft beide `.desktop`-bestanden en `uninstall.sh --system`
  verwijdert ze weer.
- `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua` geeft
  `config ok`; `picom --diagnostics` exit 0; `xrdb -n` leest de
  X-resources; de balk laadt via `quickshell -c simter-bar` en de
  LXQt-Bluetooth-host via `quickshell -c bluetooth`.
- De standaard-BSPWM-start zet via `bspwmrc` dezelfde schaal
  (`QT_SCALE_FACTOR=1.5`, `GDK_SCALE=2`, `GDK_DPI_SCALE=0.75`).
- `simter-theme --dry-run` en een echte run met een tijdelijk palet: de
  GTK3-CSS parseert zonder fouten, `gtk4-query-settings` meldt geen
  parsefouten en Qt (PyQt6, `gtk3` + `Fusion`) leest dezelfde achtergrond-,
  tekst- en accentkleuren. Een tweede run meldt `Ongewijzigd`.
- Dezelfde installatie- en rollbacktest plaatst `~/.config/rofi`,
  `~/.local/bin/simter-rofi` en
  `~/.local/share/applications/simter-menu.desktop`; `uninstall.sh`
  verwijdert ze weer. Het generated Rofi-thema parseert met
  `rofi -dump-theme` zonder waarschuwingen; het menu en de vensterwisselaar
  zijn visueel op X11 gecontroleerd.
- `simter-keybinds --dry-run` toont `generated/keybinds.lua` en
  `generated/sxhkdrc` zonder iets te schrijven; `--write` schrijft ze en
  `Hyprland --verify-config` meldt `config ok`. Een tijdelijke LXQt-config
  met een eigen Simterlinux-sneltoets parses door `lxqt-globalkeysd`;
  `--clean-lxqt` herstelt het bestand byte-for-byte. De editor is met
  `SIMTER_TEST=1` in de balk geopend en visueel gecontroleerd.
