#!/usr/bin/env bash
# enable-nvidia-modeset.sh — zet nvidia_drm.modeset=1 en fbdev=0 in GRUB.
#
# Waarom modeset=1?
#   Hyprland/Wayland heeft KMS nodig. Zonder modeset=1 start de compositor niet
#   op de NVIDIA-kaart.
#
# Waarom fbdev=0?
#   In de oude 550-driver crashte de kernel zodra fbcon naar nvidia-drmdrmfb
#   overschakelde (NULL-deref in drm_gem_lock via
#   drm_fbdev_ttm_helper_fb_dirty), waardoor het scherm zwart bleef. Zie
#   docs/nvidia-status.md. In de 620-driver staat fbdev standaard aan; Hyprland
#   heeft die framebuffer-console niet nodig, dus zetten we hem expliciet uit.
#
# Gebruik:
#   sudo ./scripts/enable-nvidia-modeset.sh
#   ./scripts/enable-nvidia-modeset.sh --dry-run
#
# Het script:
#   - maakt één back-up van /etc/default/grub per dag;
#   - haalt nvidia_drm.* uit GRUB_CMDLINE_LINUX_DEFAULT en zet
#     nvidia_drm.modeset=1 nvidia_drm.fbdev=0 terug;
#   - werkt initramfs en GRUB bij;
#   - is idempotent.

set -euo pipefail

GRUB_FILE="/etc/default/grub"
DRY_RUN=0

case "${1:-}" in
    "") ;;
    --dry-run) DRY_RUN=1 ;;
    *)
        echo "Onbekende optie: $1" >&2
        echo "Gebruik: $0 [--dry-run]" >&2
        exit 2
        ;;
esac

if [[ $DRY_RUN -eq 0 && ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "Dit script moet als root draaien (gebruik sudo of pkexec)." >&2
    exit 1
fi

if [[ ! -f "$GRUB_FILE" ]]; then
    echo "FOUT: $GRUB_FILE ontbreekt." >&2
    exit 1
fi

run() {
    if [[ $DRY_RUN -eq 1 ]]; then
        echo "  [dry-run] $*"
    else
        "$@"
    fi
}

current="$(sed -n 's/^GRUB_CMDLINE_LINUX_DEFAULT="\(.*\)"$/\1/p' "$GRUB_FILE")"
if ! grep -q '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE"; then
    echo "FOUT: geen GRUB_CMDLINE_LINUX_DEFAULT-regel in $GRUB_FILE." >&2
    exit 1
fi

read -ra tokens <<< "$current"
new_tokens=()
for token in "${tokens[@]}"; do
    case "$token" in
        # Alle nvidia_drm-parameters weghalen; hierna zetten we ze expliciet.
        nvidia_drm.modeset=*|nvidia_drm.fbdev=*) continue ;;
        "") continue ;;
    esac
    new_tokens+=("$token")
done
new_tokens+=("nvidia_drm.modeset=1" "nvidia_drm.fbdev=0")

new_line="GRUB_CMDLINE_LINUX_DEFAULT=\"${new_tokens[*]}\""

echo "Huidig:  GRUB_CMDLINE_LINUX_DEFAULT=\"$current\""
echo "Nieuw:   $new_line"
echo

if [[ "$new_line" == "GRUB_CMDLINE_LINUX_DEFAULT=\"$current\"" ]]; then
    echo "GRUB is al goed; alleen initramfs/GRUB worden ververst."
else
    backup="/etc/default/grub.bak-simterlinux-$(date +%Y%m%d)"
    if [[ -e "$backup" ]]; then
        echo "Back-up bestaat al: $backup"
    else
        echo "Back-up: $backup"
        run cp -a "$GRUB_FILE" "$backup"
    fi

    tmp="$(mktemp)"
    awk -v line="$new_line" '
        /^GRUB_CMDLINE_LINUX_DEFAULT=/ { print line; next }
        { print }
    ' "$GRUB_FILE" > "$tmp"
    if [[ $DRY_RUN -eq 1 ]]; then
        echo "  [dry-run] schrijf $GRUB_FILE"
        rm -f "$tmp"
    else
        cat "$tmp" > "$GRUB_FILE"
        rm -f "$tmp"
    fi
fi

echo
echo "== initramfs en GRUB bijwerken =="
run update-initramfs -u -k all
run update-grub

echo
if [[ $DRY_RUN -eq 1 ]]; then
    echo "Dry-run klaar; er is niets gewijzigd."
    exit 0
fi

echo "== Controle =="
grep -m1 '^GRUB_CMDLINE_LINUX_DEFAULT=' "$GRUB_FILE"
echo "grub.cfg:"
grep -o 'nvidia_drm\.[a-z]*=[01]' /boot/grub/grub.cfg | sort -u | sed 's/^/  /'

echo
echo "Klaar. Na de reboot controleren:"
echo "  cat /sys/module/nvidia_drm/parameters/modeset   # verwacht: Y"
echo "  cat /sys/module/nvidia_drm/parameters/fbdev     # verwacht: N"
echo
echo "Zwart scherm? Zie 'Noodgreep' in docs/nvidia-status.md:"
echo "  verwijder in het GRUB-menu (e) nvidia_drm.modeset=1 en boot verder."
