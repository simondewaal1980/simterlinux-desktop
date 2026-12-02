#!/usr/bin/env bash
# install-nvidia-driver.sh — NVIDIA-driver bijwerken naar de 620-serie en de
# machine veilig klaarmaken voor Hyprland (stap 8).
#
# Waarom:
#   - De kernel heeft KMS nodig voor Hyprland: nvidia_drm.modeset=1.
#   - De geïnstalleerde 550-driver is te oud voor kernel 7.3.6; de fbdev-console
#     crashte daarmee (zie docs/nvidia-status.md).
#   - NVIDIA's 620-serie is de nieuwste stabiele serie in de officiële
#     CUDA-repository voor Debian 13 (x86_64).
#
# Veiligheid:
#   - maakt een back-up van de pakketselectie, GRUB en NVIDIA-status;
#   - probeert een Timeshift-snapshot van @ te maken;
#   - laat de DKMS-module voor iedere geïnstalleerde kernel bouwen en controleert
#     die vóór de GRUB-wijziging;
#   - zet nvidia_drm.modeset=1 en nvidia_drm.fbdev=0, nooit fbdev=1;
#   - reboot niet automatisch.
#
# Gebruik:
#   sudo ./scripts/install-nvidia-driver.sh
#   ./scripts/install-nvidia-driver.sh --dry-run
#
# Terugdraaien:
#   - Timeshift-snapshot van vóór deze run terugzetten, of
#   - in GRUB tijdelijk nvidia_drm.modeset=1 verwijderen (zie hieronder).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DRIVER_SERIES="620"
KEYRING_URL="https://developer.download.nvidia.com/compute/cuda/repos/debian13/x86_64/cuda-keyring_1.1-1_all.deb"
KEYRING_SHA256="d0d4ef986a44400f9db33c600ef33a985175e7cc63d805a10e1839c7a1e78f5f"
REPO_URL="https://developer.download.nvidia.com/compute/cuda/repos/debian13/x86_64/"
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

log()  { printf '== %s ==\n' "$*"; }
warn() { printf 'WAARSCHUWING: %s\n' "$*" >&2; }
die()  { printf 'FOUT: %s\n' "$*" >&2; exit 1; }

if [[ $DRY_RUN -eq 0 && ${EUID:-$(id -u)} -ne 0 ]]; then
    die "dit script moet als root draaien (gebruik sudo of pkexec)."
fi

run() {
    if [[ $DRY_RUN -eq 1 ]]; then
        printf '  [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

# --- Controles vóór we iets aanraken -------------------------------------

command -v apt-get >/dev/null || die "apt-get ontbreekt."
command -v curl >/dev/null || die "curl ontbreekt (installeer curl)."
command -v dkms >/dev/null || die "dkms ontbreekt."

if ! lspci -nn -d 10de: 2>/dev/null | grep -q .; then
    warn "geen NVIDIA GPU gevonden; doorgaan is waarschijnlijk niet nodig."
fi

KVER="$(uname -r)"
if [[ ! -e "/lib/modules/$KVER/build" ]]; then
    log "kernelheaders voor $KVER installeren"
    run apt-get install -y "linux-headers-$KVER"
fi

if [[ $DRY_RUN -eq 0 ]]; then
    avail_kb="$(df -Pk / | awk 'NR==2 {print $4}')"
    if [[ ${avail_kb:-0} -lt 2097152 ]]; then
        die "minder dan 2 GB vrij op /; maak eerst ruimte vrij."
    fi
fi

# --- Back-up --------------------------------------------------------------

STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="/var/backups/simterlinux/nvidia-$STAMP"

log "back-up naar $BACKUP_DIR"
if [[ $DRY_RUN -eq 0 ]]; then
    mkdir -p "$BACKUP_DIR"
    dpkg --get-selections > "$BACKUP_DIR/dpkg-selections.txt"
    apt-mark showmanual > "$BACKUP_DIR/apt-manual.txt"
    cp -a /etc/default/grub "$BACKUP_DIR/grub"
    cp -a /etc/apt/sources.list.d "$BACKUP_DIR/sources.list.d"
    uname -a > "$BACKUP_DIR/uname.txt"
    dkms status > "$BACKUP_DIR/dkms-before.txt" 2>&1 || true
    nvidia-smi > "$BACKUP_DIR/nvidia-smi-before.txt" 2>&1 || true
    cat /proc/cmdline > "$BACKUP_DIR/cmdline-before.txt"
fi

# --- Timeshift-snapshot ---------------------------------------------------

if command -v timeshift >/dev/null; then
    log "Timeshift-snapshot maken (indien geconfigureerd)"
    if [[ $DRY_RUN -eq 1 ]]; then
        printf '  [dry-run] timeshift --create --comments %q --scripted\n' \
            "Simterlinux: voor NVIDIA $DRIVER_SERIES"
    elif timeshift --create --comments "Simterlinux: voor NVIDIA $DRIVER_SERIES" --scripted; then
        echo "Timeshift-snapshot gemaakt."
    else
        warn "Timeshift-snapshot mislukt; ga verder met de pakket-/GRUB-back-up."
    fi
else
    warn "Timeshift niet gevonden; alleen pakket-/GRUB-back-up wordt gemaakt."
fi

# --- NVIDIA-repository ----------------------------------------------------

log "NVIDIA CUDA-repository toevoegen"
if [[ $DRY_RUN -eq 0 ]]; then
    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir"' EXIT
    curl -fsSL --retry 3 "$KEYRING_URL" -o "$tmpdir/cuda-keyring.deb"
    printf '%s  %s\n' "$KEYRING_SHA256" "$tmpdir/cuda-keyring.deb" | sha256sum -c -
    dpkg -i "$tmpdir/cuda-keyring.deb"
    grep -RqsF "$REPO_URL" /etc/apt/sources.list.d \
        || die "NVIDIA-repository staat niet in /etc/apt/sources.list.d."
else
    printf '  [dry-run] %s\n' "cuda-keyring downloaden en verifiëren"
    printf '  [dry-run] %s\n' "dpkg -i cuda-keyring.deb"
fi

log "apt-lijsten bijwerken"
run apt-get update

# --- Driver installeren ---------------------------------------------------

log "NVIDIA $DRIVER_SERIES installeren (open kernelmodule)"
# Eerst de pinning, zodat ook een latere apt-run binnen de 620-serie blijft.
run env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    "nvidia-driver-pinning-$DRIVER_SERIES"
run env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    nvidia-driver \
    nvidia-driver-cuda \
    nvidia-kernel-open-dkms \
    nvidia-settings \
    nvidia-persistenced

if [[ $DRY_RUN -eq 1 ]]; then
    log "dry-run klaar; er is niets gewijzigd"
    exit 0
fi

# --- Verifiëren vóór GRUB -------------------------------------------------

log "installatie controleren"
driver_version="$(dpkg-query -W -f='${Version}' nvidia-driver 2>/dev/null || true)"
[[ "$driver_version" == "$DRIVER_SERIES".* ]] \
    || die "nvidia-driver is niet $DRIVER_SERIES (gevonden: ${driver_version:-niets})."

dkms_line="$(dkms status 2>/dev/null | grep -E "^nvidia/${DRIVER_SERIES}\." | grep -F ", ${KVER}," | head -n1 || true)"
[[ -n "$dkms_line" ]] || die "DKMS-module voor NVIDIA $DRIVER_SERIES ontbreekt voor kernel $KVER."
grep -q 'installed' <<< "$dkms_line" \
    || die "DKMS-module is niet geïnstalleerd: $dkms_line"

mod_version="$(modinfo -k "$KVER" -F version nvidia 2>/dev/null || true)"
[[ "$mod_version" == "$DRIVER_SERIES".* ]] \
    || die "modinfo voor $KVER geeft geen NVIDIA $DRIVER_SERIES (gevonden: ${mod_version:-niets})."

printf 'driver: %s\n' "$driver_version"
printf 'dkms:   %s\n' "$dkms_line"
printf 'module: %s (%s)\n' "$mod_version" "$KVER"

# --- Overgang van Debian-alternatives naar NVIDIA-pakketten --------------
# De oude 550-pakketten beheersten /etc/modprobe.d via symlinks. Als zo'n
# symlink dangling achterblijft, laat dpkg het nieuwe nvidia.conf als
# .dpkg-new staan; dan ontbreekt de nouveau-blacklist. Repareer dat.

log "NVIDIA-modprobe-configuratie herstellen"
for f in /etc/modprobe.d/nvidia.conf /etc/modprobe.d/nvidia-blacklists-nouveau.conf; do
    if [[ -L "$f" && ! -e "$f" ]]; then
        rm -f "$f"
    fi
done
if [[ ! -f /etc/modprobe.d/nvidia.conf ]]; then
    rm -f /etc/modprobe.d/nvidia.conf.dpkg-new
    env DEBIAN_FRONTEND=noninteractive apt-get install -y --reinstall \
        -o Dpkg::Options::=--force-confnew nvidia-kernel-support
fi
[[ -f /etc/modprobe.d/nvidia.conf ]] \
    || die "/etc/modprobe.d/nvidia.conf ontbreekt na herstel."
grep -q '^blacklist nouveau' /etc/modprobe.d/nvidia.conf \
    || die "nouveau wordt niet geblacklist in /etc/modprobe.d/nvidia.conf."

# De 620-pakketten installeren de GLX-servermodule als
# libglxserver_nvidia.so -> libglxserver_nvidia.so.620.70.10. Bij de overgang
# vanaf de Debian-550-alternatives kan de oude glx-alternative die symlink
# weghalen. Xorg start dan met Mesa-GLX en het scherm blijft zwart met alleen
# een cursor. Controleer en herstel de symlink.
GLX_DIR=/usr/lib/xorg/modules/extensions
GLX_LINK="$GLX_DIR/libglxserver_nvidia.so"
if [[ -d "$GLX_DIR" ]]; then
    if [[ -L "$GLX_LINK" && ! -e "$GLX_LINK" ]]; then
        rm -f "$GLX_LINK"
    fi
    if [[ ! -e "$GLX_LINK" ]]; then
        glx_lib="$(find "$GLX_DIR" -maxdepth 1 -name 'libglxserver_nvidia.so.*' \
            -printf '%f\n' | sort -V | tail -n1)"
        if [[ -n "$glx_lib" ]]; then
            ln -s "$glx_lib" "$GLX_LINK"
            printf 'GLX-symlink hersteld: %s -> %s\n' "$GLX_LINK" "$glx_lib"
        else
            warn "geen libglxserver_nvidia.so.* gevonden; GLX-symlink niet hersteld."
        fi
    fi
fi

# De 550-pakketten laadden nvidia-drm via modules-load.d. De NVIDIA-pakketten
# doen dat niet; zonder deze regel start Hyprland straks zonder /dev/dri.
cat > /etc/modules-load.d/simterlinux-nvidia.conf <<'EOF'
# Simterlinux: laad NVIDIA KMS bij het opstarten (Hyprland/Wayland, stap 8).
# Beheer: scripts/install-nvidia-driver.sh
nvidia
nvidia-modeset
nvidia-drm
EOF

# De oude persistenced draait nog op de 550-module; na de reboot start hij
# automatisch met 620. Stop hem nu zodat hij niet blijft falen.
systemctl stop nvidia-persistenced 2>/dev/null || true

# --- Veilige KMS-instelling ----------------------------------------------

log "nvidia_drm.modeset=1 en nvidia_drm.fbdev=0 instellen"
"$ROOT/scripts/enable-nvidia-modeset.sh"

grep -q 'nvidia_drm\.modeset=1' /boot/grub/grub.cfg \
    || die "nvidia_drm.modeset=1 staat niet in grub.cfg."
grep -q 'nvidia_drm\.fbdev=0' /boot/grub/grub.cfg \
    || die "nvidia_drm.fbdev=0 staat niet in grub.cfg."
if grep -q 'nvidia_drm\.fbdev=1' /boot/grub/grub.cfg; then
    die "grub.cfg bevat nog nvidia_drm.fbdev=1; dat is de bekende crashbron."
fi

log "initramfs controleren"
for kdir in /lib/modules/*; do
    k="$(basename "$kdir")"
    initrd="/boot/initrd.img-$k"
    [[ -f "$initrd" ]] || continue
    if command -v lsinitramfs >/dev/null; then
        if lsinitramfs "$initrd" 2>/dev/null | grep -qE '(^|/)nvidia(-current)?\.ko'; then
            printf 'ok      %s bevat NVIDIA-module\n' "$initrd"
        else
            warn "$initrd bevat geen NVIDIA-module (kan normaal zijn als de module later laadt)."
        fi
    fi
done

echo
echo "Klaar. De nieuwe driver wordt pas na een reboot actief."
echo
echo "Nu rebooten:"
echo "  sudo reboot"
echo
echo "Na de reboot controleren:"
echo "  nvidia-smi | head -n 4                                   # 620.x"
echo "  cat /sys/module/nvidia_drm/parameters/modeset           # Y"
echo "  cat /sys/module/nvidia_drm/parameters/fbdev             # N"
echo "  cat /proc/cmdline                                       # modeset=1, fbdev=0"
echo
echo "Zwart scherm? In het GRUB-menu: e -> verwijder nvidia_drm.modeset=1 -> Ctrl-X."
echo "Of kies Advanced options en boot kernel 6.12.118+deb13-amd64."
echo "Terugdraaien: zet de Timeshift-snapshot terug of gebruik:"
echo "  $BACKUP_DIR/dpkg-selections.txt"
