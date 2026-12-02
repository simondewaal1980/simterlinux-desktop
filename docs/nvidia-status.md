# NVIDIA-status — driver 620 en veilige KMS voor Hyprland

Bijgewerkt op 2026-12-02. Dit vervangt de status van vóór de driver-upgrade.

## Systeem

| Onderdeel | Waarde |
| --- | --- |
| GPU | NVIDIA GeForce RTX 3060 (GA106), HDMI naar Idek Iiyama PL3294UH |
| iGPU | Intel UHD 770 (Raptor Lake-S), geen monitor aangesloten |
| Driver | **620.70.10-1** (NVIDIA CUDA-repository, open kernelmodule) |
| Kernel | 7.3.6+deb14-amd64 (6.12.118+deb13-amd64 blijft als reserve) |
| Sessie | X11 / LXQt (nog actief met de oude 550-module tot de reboot) |
| Boot | UEFI + GRUB, btrfs (`@` + aparte `@home`) |
| Kernelregel | `quiet nvidia_drm.modeset=1 nvidia_drm.fbdev=0` |

Dit is een **hybride systeem**. De monitor hangt aan de NVIDIA-kaart, maar de
Intel-iGPU is de eerste VGA-device. Tijdens de vroege boot gebruikt de kernel
`efifb` als console.

## Waarom 620?

- De Debian-sid-repository levert nog steeds **550.163.01**, de driver die op
  kernel 7.3.6 met `nvidia_drm.fbdev=1` een kernel-oops gaf (zwart scherm,
  zie hieronder).
- NVIDIA's 620-serie is de nieuwste stabiele serie in de officiële
  CUDA-repository voor Debian 13 (x86_64). De RTX 3060 wordt door de open
  kernelmodule ondersteund.
- Hyprland (stap 8) heeft KMS nodig: `nvidia_drm.modeset=1`. De 620-driver
  heeft betere Wayland- en Vulkan-ondersteuning dan 550.

De gebruikte repository is:

```text
/etc/apt/sources.list.d/cuda-debian13-x86_64.list
  deb [signed-by=/usr/share/keyrings/cuda-archive-keyring.gpg] \
      https://developer.download.nvidia.com/compute/cuda/repos/debian13/x86_64/ /
```

De 620-serie is met `/etc/apt/preferences.d/nvidia-driver-pin` vastgepind, zodat
een latere `apt upgrade` niet terugvalt op 550 of naar een andere serie springt.

## Wat is geïnstalleerd

- `nvidia-driver` 620.70.10-1, met de **open** kernelmodule
  (`nvidia-kernel-open-dkms`).
- `nvidia-driver-cuda` voor o.a. `nvidia-smi` (de 620-pakketten hebben die
  binary uit `nvidia-driver` gehaald).
- `nvidia-settings` en `nvidia-persistenced` 620.70.10-1.
- DKMS bouwt en installeert `nvidia/620.70.10` voor zowel
  `7.3.6+deb14-amd64` als `6.12.118+deb13-amd64`.
- `/etc/modules-load.d/simterlinux-nvidia.conf` laadt bij het opstarten
  `nvidia`, `nvidia-modeset` en `nvidia-drm`. De oude 550-pakketten deden dat
  via een bestand dat bij de overgang verdween; zonder deze regel start
  Hyprland straks zonder `/dev/dri`.
- `/etc/modprobe.d/nvidia.conf` blacklist `nouveau` en `nova-core`.

## De kernelregel en fbdev

De 550-driver had `nvidia_drm.fbdev` standaard **uit**. De 620-driver heeft
die optie standaard **aan**. De eerdere crash zat juist in de
fbdev-console:

```text
fbcon: nvidia-drmdrmfb (fb0) is primary device
BUG: kernel NULL pointer dereference, address: 00000000000000f8
RIP: 0010:drm_gem_lock+0x9/0x20 [drm]
 drm_fbdev_ttm_helper_fb_dirty+0xb8/0x9f0 [drm_ttm_helper]
 drm_fb_helper_damage_work+0x26a/0x4b0 [drm_kms_helper]
```

Hyprland heeft de framebuffer-console niet nodig. Daarom staat nu expliciet:

```text
nvidia_drm.modeset=1 nvidia_drm.fbdev=0
```

`modeset=1` is nodig voor KMS/Wayland; `fbdev=0` voorkomt de console-overname
die eerder zwart beeld gaf. De tekstconsole blijft via `efifb` werken.

## Huidige toestand (vóór de reboot)

De installatie is klaar, maar de **reboot moet nog gebeuren**. In de lopende
sessie is de oude 550-kernelmodule nog geladen. Daardoor meldt `nvidia-smi`
nu terecht:

```text
Failed to initialize NVML: Driver/library version mismatch
NVML library version: 620.70
```

Dat is geen installatiefout; na de reboot hoort dit weg te zijn. De nieuwe
module is al wel gebouwd en de initramfs/GRUB zijn bijgewerkt.

## Back-ups en herstelpunten

- Pakketselectie, GRUB en NVIDIA-status:
  `/var/backups/simterlinux/nvidia-20261202-162657/`
- Timeshift-snapshot van vóór de driver-upgrade:
  `timeshift-btrfs/snapshots/2026-12-02_16-27-00/@`
- GRUB-back-up: `/etc/default/grub.bak-simterlinux-20261202`
- Oudere snapshot van vóór het eerdere fbdev-incident:
  `timeshift-btrfs/snapshots/2026-12-01_21-07-47/@`

`@home` wordt door Timeshift niet aangeraakt.

## Na de reboot controleren

```sh
nvidia-smi | head -n 4
# verwacht: Driver Version 620.70.10

cat /sys/module/nvidia_drm/parameters/modeset
# verwacht: Y

cat /sys/module/nvidia_drm/parameters/fbdev
# verwacht: N

cat /proc/cmdline
# bevat: nvidia_drm.modeset=1 nvidia_drm.fbdev=0

dkms status
# verwacht: nvidia/620.70.10 ... installed
```

Daarna is de NVIDIA-voorwaarde voor Hyprland (stap 8) vervuld.

## Eerste 620-boot: zwart scherm met cursor (2026-12-02)

De eerste boot met 620 (kernel 7.3.6) gaf een zwart scherm met alleen de
muiscursor. De LXQt-sessie liep wel: `lxqt-session`, het paneel en vibe-typer
startten volgens `~/.xsession-errors`. Xorg kon echter de NVIDIA-GLX-module
niet laden:

```text
(WW) Warning, couldn't open module glxserver_nvidia
(EE) NVIDIA: Failed to load module "glxserver_nvidia" (module does not exist, 0)
(EE) NVIDIA(0): Failed to initialize the GLX module
(II) AIGLX: Screen 0 is not DRI2 capable
```

Oorzaak: in `@` ontbrak de symlink

```text
/usr/lib/xorg/modules/extensions/libglxserver_nvidia.so
  -> libglxserver_nvidia.so.620.70.10
```

Het 620-pakket `xserver-xorg-video-nvidia` bevat die symlink wel, maar bij de
overgang van de Debian-550-alternatives naar de NVIDIA-620-pakketten is hij
verwijderd. Zonder de module blijft alleen Mesa-GLX over, dat de NVIDIA-GPU
niet kan aandrijven; GL/EGL-apps tekenen niets, vandaar het zwarte scherm met
cursor.

**Herstel (toegepast in `@`):** de symlink is teruggezet.
`scripts/install-nvidia-driver.sh` controleert en herstelt hem nu ook na de
installatie.
De Timeshift-snapshot `2026-12-02_16-27-00` blijft als terugvaloptie staan.

## Noodgreep bij een zwart scherm

1. Houd de powerknop ~10 s vast en start opnieuw.
2. Kies in het GRUB-menu de regel en druk **e**.
3. Verwijder achteraan `nvidia_drm.modeset=1 nvidia_drm.fbdev=0` en druk
   **Ctrl-X**. De X11/LXQt-sessie werkt zonder modeset.
4. Lukt ook dat niet: kies in GRUB **Advanced options** en boot
   `6.12.118+deb13-amd64`.
5. Herstel daarna de Timeshift-snapshot van
   `2026-12-02_16-27-00` of pas `/etc/default/grub` aan met
   `scripts/enable-nvidia-modeset.sh`.

## Terugdraaien naar 550

1. Zet de Timeshift-snapshot van vóór de upgrade terug, of
2. verwijder `/etc/apt/preferences.d/nvidia-driver-pin` en installeer
   `nvidia-driver=550.163.01-6` uit Debian sid;
3. draai `update-initramfs -u -k all` en `update-grub`;
4. controleer dat `nvidia_drm.fbdev` niet op `1` staat.

## Open punt

Geen. De reboot met 620 is op 2026-12-02 geverifieerd:

```text
/sys/module/nvidia_drm/parameters/modeset : Y
/sys/module/nvidia_drm/parameters/fbdev   : N
nvidia-smi                                : 620.70.10
glxinfo -B                                : 4.6.0 NVIDIA 620.70.10
```

De Hyprland-config (stap 8) kan daarmee beginnen; de echte sessietest volgt
in stap 12.
