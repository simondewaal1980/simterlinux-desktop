#!/usr/bin/env bash
# enable-nvidia-modeset.sh — zet ONLY nvidia_drm.modeset=1 in GRUB.
#
# Waarom niet nvidia_drm.fbdev=1?
#   In driver 550 is de fbdev-console EXPERIMENTEEL. Op kernel 7.3.6 crasht
#   de kernel zodra fbcon naar nvidia-drmdrmfb overschakelt
#   (NULL-deref in drm_gem_lock via drm_fbdev_ttm_helper_fb_dirty), waardoor
#   het scherm zwart blijft. Zie docs/nvidia-status.md.
#
# Gebruik:
#   sudo ./scripts/enable-nvidia-modeset.sh
#   ./scripts/enable-nvidia-modeset.sh --dry-run
#
# Het script:
#   - maakt één back-up van /etc/default/grub per dag;
#   - haalt nvidia_drm.* uit GRUB_CMDLINE_LINUX_DEFAULT en zet alleen
#     nvidia_drm.modeset=1 terug;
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
        # Alle nvidia_drm-parameters weghalen; fbdev komt er bewust niet terug.
        nvidia_drm.modeset=*|nvidia_drm.fbdev=*) continue ;;
        "") continue ;;
    esac
    new_tokens+=("$token")
done
new_tokens+=("nvidia_drm.modeset=1")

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
