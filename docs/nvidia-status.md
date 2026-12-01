# NVIDIA-status — stap 1

Vastgelegd op 2026-12-01.

## Systeem

| Onderdeel | Waarde |
| --- | --- |
| GPU | NVIDIA GeForce RTX 3060 |
| Driver | 550.163.01 |
| Kernel | 7.3.6+deb14-amd64 |
| Sessie | X11 / LXQt |
| Boot | UEFI + GRUB, btrfs (subvol `@`) |

## Status vóór de fix

```text
nvidia_drm.modeset=N
nvidia_drm.fbdev=N
kernel-cmdline: BOOT_IMAGE=/@/boot/vmlinuz-7.3.6+deb14-amd64 ... ro rootflags=subvol=@ quiet
```

`modeset=0` is onvoldoende voor Hyprland: de compositor heeft KMS nodig.
De NVIDIA-modules worden via DKMS geladen
(`/lib/modules/<kernel>/updates/dkms/nvidia-current-*.ko.xz`).

## Uitgevoerde wijziging

In `/etc/default/grub` is de kernelregel uitgebreid:

```diff
-GRUB_CMDLINE_LINUX_DEFAULT="quiet"
+GRUB_CMDLINE_LINUX_DEFAULT="quiet nvidia_drm.modeset=1 nvidia_drm.fbdev=1"
```

Daarna:

```sh
update-initramfs -u -k all
update-grub
```

Back-up van de oorspronkelijke configuratie:

```text
/etc/default/grub.bak-simterlinux-2026-12-01
```

In `grub.cfg` staat de regel nu als:

```text
linux /@/boot/vmlinuz-7.3.6+deb14-amd64 ... quiet nvidia_drm.modeset=1 nvidia_drm.fbdev=1
```

## Nog te doen: reboot en controle

De wijziging wordt pas actief na een reboot. Controleer daarna:

```sh
cat /sys/module/nvidia_drm/parameters/modeset   # verwacht: Y
cat /sys/module/nvidia_drm/parameters/fbdev     # verwacht: Y
cat /proc/cmdline                                # bevat beide parameters
journalctl -b -k | grep -i nvidia | head
```

Pas daarna Hyprland starten (stap 8/12). LXQt blijft de standaardsessie en
werkt ook met deze kernelparameters.

## Terugdraaien

```sh
sudo cp /etc/default/grub.bak-simterlinux-2026-12-01 /etc/default/grub
sudo update-initramfs -u -k all
sudo update-grub
# daarna rebooten
```

Of in GRUB bij het opstarten tijdelijk `nvidia_drm.modeset=0` meegeven.
