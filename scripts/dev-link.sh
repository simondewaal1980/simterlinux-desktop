#!/usr/bin/env bash
# dev-link.sh — koppel de Quickshell-mappen uit deze repo aan ~/.config.
#
# Ontwikkelhulp, geen installer:
#   - linkt de Quickshell-mappen (bar, lib, bluetooth) naar ~/.config;
#   - laat de LXQt-panelconfig met rust;
#   - maakt eerst een back-up van een bestaand doel;
#   - is idempotent: opnieuw uitvoeren geeft dezelfde situatie.
#
# Gebruik:
#   scripts/dev-link.sh            # symlinks aanmaken/verversen
#   scripts/dev-link.sh --dry-run  # alleen tonen wat er zou gebeuren

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
QS_DIR="$CONFIG_HOME/quickshell"
BACKUP_BASE="$CONFIG_HOME/simterlinux"
DRY_RUN=0

if [[ "${1:-}" == "--dry-run" ]]; then
    DRY_RUN=1
elif [[ $# -gt 0 ]]; then
    echo "Onbekende optie: $1" >&2
    echo "Gebruik: $0 [--dry-run]" >&2
    exit 2
fi

# bronmap in de repo : naam onder ~/.config/quickshell
# "bluetooth" wordt sinds stap 4 gedeeld: de LXQt-widget gebruikt dezelfde
# Bron uit de repo als de balk (lib/BluetoothPopup.qml).
LINKS=(
    "bar:simter-bar"
    "lib:lib"
    "bluetooth:bluetooth"
)

BACKUP_DIR=""
run() {
    if [[ $DRY_RUN -eq 1 ]]; then
        echo "  [dry-run] $*"
    else
        "$@"
    fi
}

backup_target() {
    local target="$1"
    if [[ -z "$BACKUP_DIR" ]]; then
        BACKUP_DIR="$BACKUP_BASE/backup-dev-link-$(date +%Y%m%d-%H%M%S)"
        run mkdir -p "$BACKUP_DIR"
    fi
    local rel="${target#"$CONFIG_HOME"/}"
    local dest="$BACKUP_DIR/$rel"
    run mkdir -p "$(dirname "$dest")"
    run mv "$target" "$dest"
    echo "  back-up: $target -> $dest"
}

echo "Repo:    $ROOT"
echo "Doel:    $QS_DIR"
echo "Modus:   $([[ $DRY_RUN -eq 1 ]] && echo dry-run || echo uitvoeren)"
echo

run mkdir -p "$QS_DIR"

for pair in "${LINKS[@]}"; do
    src="$ROOT/config/quickshell/${pair%%:*}"
    name="${pair##*:}"
    dst="$QS_DIR/$name"

    if [[ ! -d "$src" ]]; then
        echo "FOUT: bronmap ontbreekt: $src" >&2
        exit 1
    fi

    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        echo "OK    $dst -> $src (al gekoppeld)"
        continue
    fi

    if [[ -e "$dst" || -L "$dst" ]]; then
        echo "Vervang $dst"
        backup_target "$dst"
    else
        echo "Nieuw  $dst"
    fi

    run ln -s "$src" "$dst"
done

echo
echo "Klaar. De LXQt-panelconfig is niet aangeraakt."
if [[ -n "$BACKUP_DIR" ]]; then
    echo "Back-up van vervangen doelen: $BACKUP_DIR"
fi
