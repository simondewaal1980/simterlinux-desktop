#!/usr/bin/env bash
# uninstall.sh — draai de Simterlinux-installatie terug.
#
# De installer bewaart wat er al stond in
# ~/.local/state/simterlinux/install/backup-<datum>/ en legt iedere actie vast
# in manifest.tsv. Dit script leest dat manifest, verwijdert de door
# Simterlinux geplaatste bestanden en zet de oorspronkelijke bestanden terug.
#
# De LXQt-configuratie blijft staan. Alleen de door Simterlinux toegevoegde
# sneltoetsen in ~/.config/lxqt/globalkeyshortcuts.conf worden opgeruimd;
# ~/.config/pcmanfm-qt en de Bluetooth-autostart blijven ongewijzigd.
#
# Gebruik:
#   ./uninstall.sh                  # gebruikersinstallatie terugdraaien
#   ./uninstall.sh --dry-run        # alleen tonen
#   ./uninstall.sh --system         # ook /usr/local/share-sessies verwijderen
#   ./uninstall.sh --purge          # ook settings/palette/keybinds en cache wissen
#   ./uninstall.sh --help
#
# Opties:
#   --dry-run          niets wijzigen, alleen tonen
#   --system           ook systeembrede sessiebestanden verwijderen (sudo)
#   --no-system        systeembrede sessiebestanden laten staan
#   --no-sudo          nooit sudo gebruiken
#   --purge            ook ~/.config/simterlinux/{settings,palette}.json en
#                      ~/.cache/simterlinux verwijderen (back-ups blijven)
#   --help, -h         deze uitleg
#
# Zonder manifest (bijvoorbeeld na het wissen van de state-map) verwijdert het
# script alleen herkenbare symlinks naar deze repo en de sessiebestanden in de
# gebruikersmap. Kopieën en onbekende bestanden blijven dan met een melding
# staan.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
INSTALL_STATE="$STATE_HOME/simterlinux/install"
MANIFEST="$INSTALL_STATE/manifest.tsv"
BIN_DIR="$HOME/.local/bin"

DRY_RUN=0
SYSTEM_MODE=no
NO_SUDO=0
PURGE=0

usage() {
    sed -n '2,/^set -euo pipefail$/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
}

die() {
    printf 'FOUT: %s\n' "$*" >&2
    exit 1
}

while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --system) SYSTEM_MODE=yes ;;
        --no-system) SYSTEM_MODE=no ;;
        --no-sudo) NO_SUDO=1 ;;
        --purge) PURGE=1 ;;
        --help|-h)
            usage
            exit 0
            ;;
        *)
            die "onbekende optie: $1 (gebruik --help)"
            ;;
    esac
    shift
done

run() {
    if ((DRY_RUN)); then
        printf '  [dry-run] '
        printf '%q ' "$@"
        printf '\n'
    else
        "$@"
    fi
}

note() {
    printf '%s\n' "$*"
}

declare -A M_ACTION=()
declare -A M_SOURCE=()
declare -A M_BACKUP=()
TARGET_ORDER=()

load_manifest() {
    [[ -f "$MANIFEST" ]] || return 1
    local action target source backup
    while IFS=$'\t' read -r action target source backup; do
        [[ -z "$action" || "$action" == \#* ]] && continue
        if [[ -z "${M_ACTION[$target]+x}" ]]; then
            TARGET_ORDER+=("$target")
        fi
        M_ACTION["$target"]="$action"
        M_SOURCE["$target"]="${source:-}"
        if [[ -n "${backup:-}" ]]; then
            M_BACKUP["$target"]="$backup"
        fi
    done < "$MANIFEST"
    return 0
}

is_root() {
    [[ "$(id -u)" -eq 0 ]]
}

run_as_root() {
    if ((DRY_RUN)); then
        printf '  [dry-run] (root) '
        printf '%q ' "$@"
        printf '\n'
        return 0
    fi
    if is_root; then
        "$@"
    else
        sudo "$@"
    fi
}

restore_target() {
    local backup="$1" target="$2"
    if [[ ! -e "$backup" && ! -L "$backup" ]]; then
        note "  waarschuwing: back-up ontbreekt: $backup"
        return 0
    fi
    run mkdir -p "$(dirname "$target")"
    run cp -a "$backup" "$(dirname "$target")/"
    note "  hersteld: $target <- $backup"
}

remove_path() {
    local target="$1"
    if [[ -e "$target" || -L "$target" ]]; then
        run rm -rf "$target"
        note "  verwijderd: $target"
    fi
}

remove_link() {
    local target="$1" source="${2:-}"
    if [[ ! -e "$target" && ! -L "$target" ]]; then
        return 0
    fi
    if [[ ! -L "$target" ]]; then
        note "  laten staan (geen symlink meer): $target"
        return 1
    fi
    if [[ -n "$source" ]] \
            && [[ "$(readlink -f -- "$target" 2>/dev/null || true)" \
                  != "$(readlink -f -- "$source" 2>/dev/null || true)" ]]; then
        note "  laten staan (symlink is gewijzigd): $target"
        return 1
    fi
    run rm -f "$target"
    note "  verwijderd: $target"
    return 0
}

remove_system_path() {
    local target="$1"
    [[ -e "$target" ]] || return 0
    if ((NO_SUDO)); then
        note "  overgeslagen (--no-sudo): $target"
        return 0
    fi
    run_as_root rm -f "$target"
    note "  verwijderd: $target"
}

restore_system_target() {
    local backup="$1" target="$2"
    if [[ ! -e "$backup" ]]; then
        note "  waarschuwing: back-up ontbreekt: $backup"
        return 0
    fi
    if ((NO_SUDO)); then
        note "  overgeslagen (--no-sudo): $target"
        return 0
    fi
    run_as_root mkdir -p "$(dirname "$target")"
    run_as_root install -Dm644 "$backup" "$target"
    note "  hersteld: $target <- $backup"
}

uninstall_from_manifest() {
    local i target action backup
    for ((i = ${#TARGET_ORDER[@]} - 1; i >= 0; i--)); do
        target="${TARGET_ORDER[$i]}"
        action="${M_ACTION[$target]:-}"
        backup="${M_BACKUP[$target]:-}"

        case "$action" in
            kept)
                note "  behouden (bestond al vóór de installatie): $target"
                continue
                ;;
            link)
                if ! remove_link "$target" "${M_SOURCE[$target]:-}"; then
                    continue
                fi
                ;;
            copy|session)
                remove_path "$target"
                ;;
            session-system)
                if [[ "$SYSTEM_MODE" == yes ]]; then
                    remove_system_path "$target"
                else
                    note "  overgeslagen (gebruik --system): $target"
                    continue
                fi
                ;;
            *)
                note "  onbekende manifestregel overgeslagen: $target ($action)"
                continue
                ;;
        esac

        if [[ -n "$backup" ]]; then
            if [[ "$action" == session-system ]]; then
                restore_system_target "$backup" "$target"
            else
                restore_target "$backup" "$target"
            fi
        fi
    done
}

uninstall_fallback() {
    note "Geen manifest gevonden; alleen herkenbare Simterlinux-onderdelen worden"
    note "verwijderd. Kopieën en onbekende bestanden blijven staan."
    note

    local target
    for target in \
        "$CONFIG_HOME/quickshell/simter-bar" \
        "$CONFIG_HOME/hypr" \
        "$CONFIG_HOME/bspwm" \
        "$CONFIG_HOME/picom" \
        "$CONFIG_HOME/kitty" \
        "$CONFIG_HOME/fastfetch" \
        "$CONFIG_HOME/gtk-3.0" \
        "$CONFIG_HOME/gtk-4.0" \
        "$CONFIG_HOME/rofi"; do
        if [[ -L "$target" ]] \
                && [[ "$(readlink -f -- "$target" 2>/dev/null || true)" == "$ROOT"/* ]]; then
            remove_link "$target" || true
        fi
    done

    for target in \
        "$BIN_DIR/simter-set-wallpaper" \
        "$BIN_DIR/simter-wm-settings" \
        "$BIN_DIR/simter-keybinds" \
        "$BIN_DIR/simter-theme" \
        "$BIN_DIR/simter-rofi" \
        "$BIN_DIR/simter-update-check" \
        "$BIN_DIR/simter-vibetyper" \
        "$BIN_DIR/simter-obs-record" \
        "$BIN_DIR/simter-bspwm-session" \
        "$BIN_DIR/simter-hyprland-session"; do
        remove_link "$target" || true
    done

    remove_path "$DATA_HOME/xsessions/bspwm-simterlinux.desktop"
    remove_path "$DATA_HOME/wayland-sessions/hyprland-simterlinux.desktop"
    remove_path "$DATA_HOME/applications/simter-menu.desktop"

    note
    note "De gedeelde quickshell-lib/bluetooth-links zijn met opzet blijven staan,"
    note "zodat de LXQt-Bluetooth-widget blijft werken."
}

note "Simterlinux verwijderen"
note "  repo:   $ROOT"
note "  config: $CONFIG_HOME"
((DRY_RUN)) && note "  modus:  dry-run (niets wijzigen)"

# Alleen de door Simterlinux toegevoegde LXQt-sneltoetsen opruimen. De
# overige LXQt-sneltoetsen en -instellingen blijven byte-for-byte staan.
KEYBINDS_BIN="$BIN_DIR/simter-keybinds"
if [[ ! -x "$KEYBINDS_BIN" && -x "$ROOT/scripts/simter-keybinds" ]]; then
    KEYBINDS_BIN="$ROOT/scripts/simter-keybinds"
fi
if [[ -x "$KEYBINDS_BIN" ]]; then
    run "$KEYBINDS_BIN" --clean-lxqt || true
fi

if load_manifest; then
    uninstall_from_manifest
else
    uninstall_fallback
fi

if ((PURGE)); then
    note
    note "Gebruikersgegevens wissen (--purge):"
    remove_path "$CONFIG_HOME/simterlinux/settings.json"
    remove_path "$CONFIG_HOME/simterlinux/palette.json"
    remove_path "$CONFIG_HOME/simterlinux/keybinds.json"
    remove_path "$HOME/.cache/simterlinux"
fi

run rm -f "$MANIFEST"
run rmdir "$INSTALL_STATE" 2>/dev/null || true

note
note "Klaar."
note "LXQt-systeeminstellingen zijn niet gewijzigd; alleen de door"
note "Simterlinux toegevoegde sneltoetsen zijn opgeruimd."
note "~/.config/pcmanfm-qt en de bestaande Bluetooth-autostart zijn ongewijzigd."
note "De back-upmap in ~/.local/state/simterlinux/install blijft bewaard."
if ((DRY_RUN)); then
    note "Dry-run: er is niets gewijzigd."
fi
