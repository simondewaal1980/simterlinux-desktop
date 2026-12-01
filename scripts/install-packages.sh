#!/usr/bin/env bash
# install-packages.sh — installeer de Simterlinux-pakketten op Debian sid.
#
# Draai als root:
#   pkexec ./scripts/install-packages.sh
#   sudo ./scripts/install-packages.sh
#
# Het script is idempotent: al geïnstalleerde pakketten worden overgeslagen.
# Het doet géén full-upgrade en wijzigt geen GRUB of kernelparameters.

set -euo pipefail

if [[ ${EUID:-$(id -u)} -ne 0 ]]; then
    echo "Dit script moet als root draaien (gebruik pkexec of sudo)." >&2
    exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LIST="$ROOT/packages.txt"

if [[ ! -f "$LIST" ]]; then
    echo "FOUT: pakketlijst ontbreekt: $LIST" >&2
    exit 1
fi

mapfile -t PKGS < <(grep -vE '^[[:space:]]*(#|$)' "$LIST" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
if [[ ${#PKGS[@]} -eq 0 ]]; then
    echo "FOUT: geen pakketten gevonden in $LIST" >&2
    exit 1
fi

echo "== Simterlinux pakketten =="
echo "Lijst:   $LIST"
echo "Aantal:  ${#PKGS[@]}"
echo

export DEBIAN_FRONTEND=noninteractive

echo "== apt update =="
apt-get update

echo
echo "== apt install =="
apt-get install -y "${PKGS[@]}"

echo
echo "== Controle =="
missing=0
for p in "${PKGS[@]}"; do
    if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed'; then
        printf 'ok      %s\n' "$p"
    else
        printf 'ONTBREEKT %s\n' "$p"
        missing=1
    fi
done

echo
echo "== NVIDIA-status =="
for param in modeset fbdev; do
    path="/sys/module/nvidia_drm/parameters/$param"
    if [[ -r "$path" ]]; then
        printf 'nvidia_drm.%s=%s\n' "$param" "$(cat "$path")"
    else
        printf 'nvidia_drm.%s=<niet beschikbaar>\n' "$param"
    fi
done
printf 'kernel-cmdline: %s\n' "$(cat /proc/cmdline)"

echo
if [[ $missing -ne 0 ]]; then
    echo "Niet alle pakketten zijn geïnstalleerd." >&2
    exit 1
fi
echo "Klaar: alle pakketten zijn aanwezig."
