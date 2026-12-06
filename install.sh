#!/usr/bin/env bash
# install.sh — installeer Simterlinux naast de bestaande LXQt-sessie.
#
# Wat de installer doet:
#   - koppelt (standaard) of kopieert (--copy) de configuratiemappen naar
#     ~/.config: quickshell/{simter-bar,lib,bluetooth}, hypr, bspwm, picom,
#     kitty, fastfetch, gtk-3.0, gtk-4.0 en rofi;
#   - zet de scripts als simter-* in ~/.local/bin;
#   - installeert de BSPWM- en Hyprland-sessiebestanden en het
#     Simterlinux-menu in ~/.local/share/applications;
#   - schrijft de gegenereerde WM-, GTK/Qt- en Rofi-kleuren;
#   - bewaart wat er al stond in een back-up en legt alles vast in een
#     manifest, zodat uninstall.sh precies kan terugdraaien.
#
# De LXQt-configuratie blijft volledig buiten beeld:
#   ~/.config/lxqt, ~/.config/pcmanfm-qt en
#   ~/.config/autostart/quickshell-bluetooth.desktop worden nooit gewijzigd.
# De gedeelde ~/.config/quickshell/bluetooth-link blijft bestaan als hij al
# aan de repo hing; de LXQt-Bluetooth-widget blijft dus werken.
#
# Gebruik:
#   ./install.sh                     # symlinks, gebruikerssessies
#   ./install.sh --copy              # kopieën in plaats van symlinks
#   ./install.sh --system            # sessiebestanden ook in /usr/local/share
#   ./install.sh --dry-run           # alleen tonen wat er zou gebeuren
#   ./install.sh --help
#
# Opties:
#   --dry-run                 niets wijzigen, alleen tonen
#   --copy                    configuratie kopiëren in plaats van symlinks
#   --system                  sessiebestanden systeembreed installeren
#                             (gebruikt sudo als dat nodig is)
#   --no-system               nooit systeembreed installeren
#   --no-sudo                 nooit sudo gebruiken; val terug op de gebruikersmap
#   --x-session-dir DIR       afwijkende map voor X11-sessies (tests)
#   --wl-session-dir DIR      afwijkende map voor Wayland-sessies (tests)
#   --help, -h                deze uitleg
#
# Zonder --system probeert de installer /usr/local/share alleen als dat
# zonder wachtwoord kan; anders komen de .desktop-bestanden in
# ~/.local/share/xsessions en ~/.local/share/wayland-sessions. SDDM leest die
# laatste mappen standaard niet; de bestaande bspwm- en Hyprland-items werken
# wel met de geïnstalleerde configuratie.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
INSTALL_STATE="$STATE_HOME/simterlinux/install"
MANIFEST="$INSTALL_STATE/manifest.tsv"
BIN_DIR="$HOME/.local/bin"

DRY_RUN=0
COPY_MODE=0
SYSTEM_MODE=auto          # auto | yes | no
NO_SUDO=0
X_SESSION_DIR=""
WL_SESSION_DIR=""
BACKUP_DIR=""
LAST_BACKUP=""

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
        --copy) COPY_MODE=1 ;;
        --system) SYSTEM_MODE=yes ;;
        --no-system) SYSTEM_MODE=no ;;
        --no-sudo) NO_SUDO=1 ;;
        --x-session-dir)
            [[ $# -ge 2 ]] || die "--x-session-dir heeft een pad nodig"
            X_SESSION_DIR="$2"
            shift
            ;;
        --wl-session-dir)
            [[ $# -ge 2 ]] || die "--wl-session-dir heeft een pad nodig"
            WL_SESSION_DIR="$2"
            shift
            ;;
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

# ---------------------------------------------------------------- manifest

declare -A M_ACTION=()
declare -A M_SOURCE=()
declare -A M_BACKUP=()
TARGET_ORDER=()

load_manifest() {
    [[ -f "$MANIFEST" ]] || return 0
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
}

record() {
    local action="$1" target="$2" source="${3:-}" backup="${4:-}"
    if [[ -z "${M_ACTION[$target]+x}" ]]; then
        TARGET_ORDER+=("$target")
    fi
    M_ACTION["$target"]="$action"
    M_SOURCE["$target"]="$source"
    if [[ -n "$backup" ]]; then
        M_BACKUP["$target"]="$backup"
    fi
}

save_manifest() {
    ((DRY_RUN)) && return 0
    mkdir -p "$INSTALL_STATE"
    {
        printf '# Simterlinux install manifest v1\n'
        local target
        for target in "${TARGET_ORDER[@]}"; do
            printf '%s\t%s\t%s\t%s\n' \
                "${M_ACTION[$target]:-}" \
                "$target" \
                "${M_SOURCE[$target]:-}" \
                "${M_BACKUP[$target]:-}"
        done
    } > "$MANIFEST"
}

# ------------------------------------------------------------------ back-up

ensure_backup_dir() {
    if [[ -z "$BACKUP_DIR" ]]; then
        BACKUP_DIR="$INSTALL_STATE/backup-$(date +%Y%m%d-%H%M%S)"
    fi
}

backup_target() {
    local target="$1"
    LAST_BACKUP=""
    [[ -e "$target" || -L "$target" ]] || return 0

    ensure_backup_dir
    local rel="${target#/}"
    local dest="$BACKUP_DIR/$rel"

    run mkdir -p "$(dirname "$dest")"
    run mv "$target" "$dest"
    LAST_BACKUP="$dest"
    note "  back-up: $target -> $dest"
}

restore_target() {
    local backup="$1" target="$2"
    run mkdir -p "$(dirname "$target")"
    run cp -a "$backup" "$(dirname "$target")/"
}

# ------------------------------------------------------------ link / copy

same_link() {
    local target="$1" source="$2"
    [[ -L "$target" ]] || return 1
    [[ "$(readlink -f -- "$target" 2>/dev/null || true)" == \
       "$(readlink -f -- "$source" 2>/dev/null || true)" ]]
}

install_link() {
    local source="$1" target="$2"
    local backup=""

    if same_link "$target" "$source"; then
        if [[ -z "${M_ACTION[$target]+x}" ]]; then
            record kept "$target" "$source"
        else
            record "${M_ACTION[$target]}" "$target" "$source"
        fi
        note "OK     $target -> $source (al gekoppeld)"
        return 0
    fi

    run mkdir -p "$(dirname "$target")"
    if [[ -e "$target" || -L "$target" ]]; then
        backup_target "$target"
        backup="$LAST_BACKUP"
    fi
    run ln -s "$source" "$target"
    record link "$target" "$source" "$backup"
    note "Link   $target -> $source"
}

merge_tree() {
    local source="$1" target="$2"
    local stage
    stage="$(mktemp -d)"
    cp -a "$source/." "$stage/"
    rm -rf "$stage/generated"
    mkdir -p "$target"
    find "$target" -mindepth 1 -maxdepth 1 ! -name generated -exec rm -rf {} +
    cp -a "$stage/." "$target/"
    rm -rf "$stage"
}

install_copy_path() {
    local source="$1" target="$2"
    local backup=""

    if [[ -d "$source" ]]; then
        if [[ -e "$target" || -L "$target" ]]; then
            if [[ ! -d "$target" || -L "$target" ]]; then
                backup_target "$target"
                backup="$LAST_BACKUP"
            elif [[ -z "${M_ACTION[$target]+x}" || "${M_ACTION[$target]}" != copy ]]; then
                backup_target "$target"
                backup="$LAST_BACKUP"
            fi
        fi

        if ((DRY_RUN)); then
            note "  [dry-run] kopieer $source -> $target"
            record copy "$target" "$source" "$backup"
            return 0
        fi

        if [[ ! -d "$target" ]]; then
            mkdir -p "$target"
            if [[ -n "$backup" && -d "$backup/generated" ]]; then
                cp -a "$backup/generated" "$target/generated"
            fi
        fi
        merge_tree "$source" "$target"
        record copy "$target" "$source" "$backup"
        note "Kopie  $target <- $source"
        return 0
    fi

    run mkdir -p "$(dirname "$target")"
    if [[ -e "$target" || -L "$target" ]]; then
        if [[ -z "${M_ACTION[$target]+x}" || "${M_ACTION[$target]}" != copy ]]; then
            backup_target "$target"
            backup="$LAST_BACKUP"
        fi
    fi
    run cp -a "$source" "$target"
    record copy "$target" "$source" "$backup"
    note "Kopie  $target <- $source"
}

install_path() {
    if ((COPY_MODE)); then
        install_copy_path "$1" "$2"
    else
        install_link "$1" "$2"
    fi
}

# --------------------------------------------------------------- sessies

is_root() {
    [[ "$(id -u)" -eq 0 ]]
}

can_sudo_without_password() {
    ((NO_SUDO)) && return 1
    if is_root; then
        return 0
    fi
    sudo -n true >/dev/null 2>&1
}

choose_session_dir() {
    local kind="$1" override="$2" system_dir="$3" user_dir="$4"

    if [[ -n "$override" ]]; then
        printf '%s\n' "$override"
        return 0
    fi

    case "$SYSTEM_MODE" in
        yes)
            if ((NO_SUDO)) && ! is_root; then
                printf '%s\n' "$user_dir"
            else
                printf '%s\n' "$system_dir"
            fi
            ;;
        no) printf '%s\n' "$user_dir" ;;
        auto)
            if [[ -w "$(dirname "$system_dir")" ]]; then
                printf '%s\n' "$system_dir"
            elif can_sudo_without_password; then
                printf '%s\n' "$system_dir"
            else
                printf '%s\n' "$user_dir"
            fi
            ;;
        *)
            die "interne fout: onbekende systeemmodus $SYSTEM_MODE"
            ;;
    esac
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
        if ((NO_SUDO)); then
            die "--no-sudo: kan niet als root uitvoeren: $*"
        fi
        sudo "$@"
    fi
}

install_session_desktop() {
    local content="$1" target="$2" kind="$3"
    local backup=""
    local managed=0
    local tmpdir tmp
    tmpdir="$(mktemp -d)"
    tmp="$tmpdir/entry.desktop"
    printf '%s' "$content" > "$tmp"

    if command -v desktop-file-validate >/dev/null 2>&1; then
        local validation errors
        validation="$(desktop-file-validate "$tmp" 2>&1 || true)"
        # DesktopNames is een geldige sessiesleutel, maar niet bekend bij de
        # desktop-entry-validator. Alleen andere fouten zijn fataal.
        errors="$(printf '%s\n' "$validation" | grep 'error:' \
            | grep -v 'DesktopNames' || true)"
        if [[ -n "$errors" ]]; then
            printf '%s\n' "$errors" >&2
            rm -rf "$tmpdir"
            die "ongeldig .desktop-bestand voor $target"
        fi
    fi

    # Een eerder door deze installer geschreven sessiebestand hoeft niet
    # opnieuw in de back-up; alleen een bestand dat niet van ons is wel.
    case "${M_ACTION[$target]:-}" in
        session|session-system) managed=1 ;;
    esac

    if [[ -e "$target" ]]; then
        if ((managed)) && cmp -s "$tmp" "$target"; then
            note "OK     $target (al geïnstalleerd)"
            rm -rf "$tmpdir"
            record "$kind" "$target" "" "${M_BACKUP[$target]:-}"
            return 0
        fi
        if ((!managed)); then
            if [[ "$kind" == session-system ]]; then
                ensure_backup_dir
                local dest="$BACKUP_DIR/${target#/}"
                run mkdir -p "$(dirname "$dest")"
                run cp -a "$target" "$dest"
                run_as_root rm -f "$target"
                LAST_BACKUP="$dest"
                backup="$LAST_BACKUP"
                note "  back-up: $target -> $dest"
            else
                backup_target "$target"
                backup="$LAST_BACKUP"
            fi
        fi
    fi

    if [[ "$kind" == session-system ]]; then
        run_as_root mkdir -p "$(dirname "$target")"
        if ((DRY_RUN)); then
            note "  [dry-run] installeer $target"
        elif is_root; then
            install -Dm644 "$tmp" "$target"
        else
            if ((NO_SUDO)); then
                die "--no-sudo: kan $target niet schrijven"
            fi
            sudo install -Dm644 "$tmp" "$target"
        fi
    else
        run mkdir -p "$(dirname "$target")"
        if ((DRY_RUN)); then
            note "  [dry-run] schrijf $target"
        else
            install -Dm644 "$tmp" "$target"
        fi
    fi

    rm -rf "$tmpdir"
    record "$kind" "$target" "" "$backup"
    note "Sessie $target"
}

# ------------------------------------------------------------------- start

note "Simterlinux installeren"
note "  repo:   $ROOT"
note "  config: $CONFIG_HOME"
note "  bin:    $BIN_DIR"
((DRY_RUN)) && note "  modus:  dry-run (niets wijzigen)"
((COPY_MODE)) && note "  config: kopiëren" || note "  config: symlinks"

[[ -f "$ROOT/config/quickshell/bar/shell.qml" ]] \
    || die "dit lijkt niet de Simterlinux-repo: $ROOT"
[[ -n "$HOME" && "$HOME" != "/" ]] || die "HOME is niet ingesteld"

load_manifest
run mkdir -p "$CONFIG_HOME" "$BIN_DIR" "$INSTALL_STATE"

# 1. Configuratie.
install_path "$ROOT/config/quickshell/bar"       "$CONFIG_HOME/quickshell/simter-bar"
install_path "$ROOT/config/quickshell/lib"       "$CONFIG_HOME/quickshell/lib"
install_path "$ROOT/config/quickshell/bluetooth" "$CONFIG_HOME/quickshell/bluetooth"
install_path "$ROOT/config/hypr"                 "$CONFIG_HOME/hypr"
install_path "$ROOT/config/bspwm"                "$CONFIG_HOME/bspwm"
install_path "$ROOT/config/picom"                "$CONFIG_HOME/picom"
install_path "$ROOT/config/kitty"                "$CONFIG_HOME/kitty"
install_path "$ROOT/config/fastfetch"            "$CONFIG_HOME/fastfetch"
install_path "$ROOT/config/gtk-3.0"              "$CONFIG_HOME/gtk-3.0"
install_path "$ROOT/config/gtk-4.0"              "$CONFIG_HOME/gtk-4.0"
install_path "$ROOT/config/rofi"                 "$CONFIG_HOME/rofi"

# 2. Scripts en sessiewrappers.
install_path "$ROOT/scripts/set-wallpaper"       "$BIN_DIR/simter-set-wallpaper"
install_path "$ROOT/scripts/simter-wm-settings"  "$BIN_DIR/simter-wm-settings"
install_path "$ROOT/scripts/simter-keybinds"     "$BIN_DIR/simter-keybinds"
install_path "$ROOT/scripts/simter-theme"        "$BIN_DIR/simter-theme"
install_path "$ROOT/scripts/simter-rofi"         "$BIN_DIR/simter-rofi"
install_path "$ROOT/scripts/simter-update-check" "$BIN_DIR/simter-update-check"
install_path "$ROOT/scripts/simter-vibetyper"    "$BIN_DIR/simter-vibetyper"
install_path "$ROOT/scripts/simter-obs-record"   "$BIN_DIR/simter-obs-record"
install_path "$CONFIG_HOME/bspwm/simterlinux-session" "$BIN_DIR/simter-bspwm-session"
install_path "$CONFIG_HOME/hypr/simterlinux-session"  "$BIN_DIR/simter-hyprland-session"

# Het menu-item maakt het Rofi-menu ook in de LXQt-applicatiemenu's vindbaar.
install_path "$ROOT/config/rofi/simter-menu.desktop" \
    "$DATA_HOME/applications/simter-menu.desktop"

# 3. Sessiebestanden voor SDDM.
bspwm_session="$(choose_session_dir x11 "$X_SESSION_DIR" \
    /usr/local/share/xsessions "$DATA_HOME/xsessions")"
hypr_session="$(choose_session_dir wayland "$WL_SESSION_DIR" \
    /usr/local/share/wayland-sessions "$DATA_HOME/wayland-sessions")"

if [[ -n "$X_SESSION_DIR" || -n "$WL_SESSION_DIR" \
        || "$bspwm_session" != /usr/local/share/xsessions \
        || "$hypr_session" != /usr/local/share/wayland-sessions ]]; then
    if [[ "$bspwm_session" == /usr/local/share/xsessions ]]; then
        bspwm_kind=session-system
    else
        bspwm_kind=session
    fi
    if [[ "$hypr_session" == /usr/local/share/wayland-sessions ]]; then
        hypr_kind=session-system
    else
        hypr_kind=session
    fi
else
    bspwm_kind=session-system
    hypr_kind=session-system
fi

install_session_desktop "[Desktop Entry]
Type=Application
Name=Simterlinux BSPWM
Comment=Simterlinux BSPWM-sessie (X11)
Exec=$HOME/.local/bin/simter-bspwm-session
TryExec=$HOME/.local/bin/simter-bspwm-session
DesktopNames=BSPWM:Simterlinux
" "$bspwm_session/bspwm-simterlinux.desktop" "$bspwm_kind"

install_session_desktop "[Desktop Entry]
Type=Application
Name=Simterlinux Hyprland
Comment=Simterlinux Hyprland-sessie (Wayland)
Exec=$HOME/.local/bin/simter-hyprland-session
TryExec=$HOME/.local/bin/simter-hyprland-session
DesktopNames=Hyprland:Simterlinux
" "$hypr_session/hyprland-simterlinux.desktop" "$hypr_kind"

# 4. Gegenereerde WM-, GTK/Qt- en Rofi-instellingen meteen klaarzetten.
if ((!DRY_RUN)); then
    if [[ -x "$BIN_DIR/simter-wm-settings" ]]; then
        "$BIN_DIR/simter-wm-settings" --write --no-live >/dev/null 2>&1 \
            || note "Waarschuwing: WM-instellingen konden niet worden gegenereerd."
    fi
    if [[ -x "$BIN_DIR/simter-keybinds" ]]; then
        "$BIN_DIR/simter-keybinds" --write --no-live >/dev/null 2>&1 \
            || note "Waarschuwing: sneltoetsen konden niet worden gegenereerd."
    fi
    if [[ -x "$BIN_DIR/simter-theme" ]]; then
        "$BIN_DIR/simter-theme" --quiet >/dev/null 2>&1 \
            || note "Waarschuwing: GTK/Qt/Rofi-thema kon niet worden gegenereerd."
    fi
fi

save_manifest

note
note "Klaar."
if [[ -n "$BACKUP_DIR" ]]; then
    note "Back-ups: $BACKUP_DIR"
fi
note "Manifest: $MANIFEST"
note
note "LXQt: bestaande instellingen zijn intact; alleen de gemarkeerde"
note "Simterlinux-sneltoets Super+B (Google Chrome) wordt beheerd."
note "~/.config/pcmanfm-qt en de bestaande Bluetooth-autostart zijn ongewijzigd."
note "GTK-thema: ~/.config/gtk-{3,4}.0; Qt volgt in BSPWM/Hyprland via gtk3."
note "Rofi-menu: Super+R (apps), Super+Tab (vensters), Super+D (menu)."
note "Sneltoetsen: Instellingen → Sneltoetsen in de balk; beheer in keybinds.json."
note
if [[ "$bspwm_kind" == session || "$hypr_kind" == session ]]; then
    note "De sessiebestanden staan in de gebruikersmap. SDDM leest die standaard"
    note "niet; de bestaande bspwm- en Hyprland-items werken wel met deze config."
    note "Voor eigen SDDM-items: sudo $0 --system"
fi

if ((DRY_RUN)); then
    note "Dry-run: er is niets gewijzigd."
fi
