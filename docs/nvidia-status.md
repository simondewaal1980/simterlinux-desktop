# NVIDIA-status — stap 1

Vastgelegd op 2026-12-01, bijgewerkt na de mislukte eerste poging.

## Systeem

| Onderdeel | Waarde |
| --- | --- |
| GPU | NVIDIA GeForce RTX 3060 (GA106), HDMI naar Idek Iiyama PL3294UH |
| iGPU | Intel UHD 770 (Raptor Lake-S), geen monitor aangesloten |
| Driver | 550.163.01 (DKMS, out-of-tree) |
| Kernel | 7.3.6+deb14-amd64 |
| Sessie | X11 / LXQt |
| Boot | UEFI + GRUB, btrfs (`@` + aparte `@home`) |

Belangrijk: dit is een **hybride systeem**. De monitor hangt aan de NVIDIA-kaart,
maar de Intel-iGPU is de eerste VGA-device. Tijdens de vroege boot gebruikt de
kernel `efifb` (1920×1080) als console.

## Wat er misging (2026-12-01, 21:11–21:19)

Na het toevoegen van

```text
nvidia_drm.modeset=1 nvidia_drm.fbdev=1
```

startte de pc wel, maar bleef het scherm zwart. Uit de kerneljournals van de
drie mislukte boots (21:11:58, 21:14:50, 21:19:16) blijkt een **kernel-oops**:

```text
fbcon: nvidia-drmdrmfb (fb0) is primary device
Console: switching to colour frame buffer device 240x67
BUG: kernel NULL pointer dereference, address: 00000000000000f8
Oops: 0000 [#1] SMP NOPTI
Workqueue: events drm_fb_helper_damage_work [drm_kms_helper]
RIP: 0010:drm_gem_lock+0x9/0x20 [drm]
Call Trace:
 drm_client_buffer_vmap_local+0x2f/0x80 [drm]
 drm_fbdev_ttm_helper_fb_dirty+0xb8/0x9f0 [drm_ttm_helper]
 drm_fb_helper_damage_work+0x26a/0x4b0 [drm_kms_helper]
```

### Oorzaak

- `nvidia_drm.fbdev=1` laat `nvidia-drm` een **framebuffer-console**
  (`nvidia-drmdrmfb`) maken. Volgens `modinfo` is die optie in driver 550 nog
  **EXPERIMENTAL**.
- Zodra `fbcon` naar dat framebuffer overschakelt, draait de damage-worker
  `drm_fbdev_ttm_helper_fb_dirty()`. In combinatie met de out-of-tree
  550-driver op kernel 7.3.6 loopt die in een NULL-pointer in `drm_gem_lock()`
  (`RDI = 0`), direct na het initialiseren van `nvidia-drm`.
- De console-worker sterft daardoor midden in de boot: het scherm blijft zwart.
  De machine zelf loopt door (SDDM/LXQt starten soms nog), waardoor het lijkt
  of “alleen het beeld” weg is.
- `nvidia_drm.modeset=1` is hier **niet** de schuldige; de crash zit in de
  fbdev-console, niet in KMS.

### Bewijs

Dezelfde oops staat in alle drie de boots met de gewraakte kernelregel. In de
werkende sessie vóór de wijziging (20:12–21:11, cmdline alleen `quiet`) komt de
fout niet voor, en in de huidige sessie (zonder `fbdev=1`) evenmin.

## Huidige toestand

- De root-subvolume (`@`) is teruggezet vanuit een Timeshift-snapshot van
  vóór de wijziging. Daardoor:
  - staat `/etc/default/grub` weer op `GRUB_CMDLINE_LINUX_DEFAULT="quiet"`;
  - bevat `grub.cfg` geen `nvidia_drm`-parameters meer;
  - zijn de op 2026-12-01 geïnstalleerde pakketten weer verdwenen
    (`/home` is een aparte subvolume en is intact gebleven).
- De pakketten zijn opnieuw geïnstalleerd met `scripts/install-packages.sh`.
- De NVIDIA-driver is ongewijzigd: `modeset=N`, `fbdev=N`, driver 550.163.01.

## Veilige correctie (nog uit te voeren door de gebruiker)

Alleen modeset aanzetten, **zonder** `fbdev=1`:

```sh
sudo ./scripts/enable-nvidia-modeset.sh
sudo reboot
```

Het script:

- maakt een back-up van `/etc/default/grub`;
- vervangt alleen de kernelregel door `quiet nvidia_drm.modeset=1`;
- laat `nvidia_drm.fbdev` bewust op de veilige default (`0`);
- draait `update-initramfs -u -k all` en `update-grub`;
- is idempotent.

Na de reboot controleren:

```sh
cat /sys/module/nvidia_drm/parameters/modeset   # verwacht: Y
cat /sys/module/nvidia_drm/parameters/fbdev     # verwacht: N
cat /proc/cmdline                                # bevat modeset=1, geen fbdev
```

## Noodgreep bij een zwart scherm

1. Houd de powerknop ~10 s vast en start opnieuw.
2. Kies in het GRUB-menu de regel en druk **e**.
3. Verwijder achteraan `nvidia_drm.modeset=1` (of zet er
   `nvidia_drm.modeset=0` achter) en druk **Ctrl-X**.
4. Boot de machine, draai `scripts/enable-nvidia-modeset.sh` opnieuw of herstel
   `/etc/default/grub` uit de back-up.

Een extra vangnet: Timeshift-snapshots van `@` (o.a. 2026-12-01_21-07-47) staan
klaar; `@home` wordt daarbij niet aangeraakt.

## Terugdraaien van de modeset-wijziging

```sh
sudo cp /etc/default/grub.bak-simterlinux-<datum> /etc/default/grub
sudo update-initramfs -u -k all
sudo update-grub
```

Of tijdelijk in GRUB: `nvidia_drm.modeset=0` toevoegen.

## Open punt

Hyprland (stap 8/12) vereist `nvidia_drm.modeset=1`. Zodra de reboot met
modeset-only slaagt, is aan die voorwaarde voldaan. De fbdev-console blijft
uit; dat is voor Hyprland niet nodig en het is de bekende crashbron.
