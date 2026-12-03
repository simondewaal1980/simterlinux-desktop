-- Autostart. Alles wat de Simterlinux-desktop nodig heeft, start hier.
-- De balk wordt pas in stap 11 geïnstalleerd; tot die tijd faalt
-- `quickshell -c simter-bar` stil als de symlink nog ontbreekt.

hl.on("hyprland.start", function()
    -- Wallpaper en idle/lock. hyprpaper leest ~/.config/hypr/hyprpaper.conf.
    hl.exec_cmd("hyprpaper")

    -- Zet daarna de wallpaperkeuze uit settings.json. hyprpaper opent zijn
    -- IPC asynchroon, dus wacht kort tot `listactive` antwoordt; anders
    -- blijft de standaardwallpaper uit hyprpaper.conf staan.
    hl.exec_cmd([[for i in $(seq 1 50); do hyprctl hyprpaper listactive >/dev/null 2>&1 && break; sleep 0.1; done; for p in "$HOME/.local/bin/simter-set-wallpaper" "$HOME/projecten/Simterlinux/scripts/set-wallpaper" "$HOME/.config/simterlinux/scripts/set-wallpaper" /usr/local/bin/simter-set-wallpaper; do [ -x "$p" ] && { "$p" --current; break; }; done]])

    hl.exec_cmd("hypridle")

    -- Polkit-agent voor GUI-authenticatie (sudo, updates, netwerk).
    hl.exec_cmd("/usr/libexec/hyprpolkitagent")

    -- Meldingen (fnott) en klembordgeschiedenis (cliphist).
    hl.exec_cmd("fnott")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Dicteren (Vibe Typer). De wrapper zoekt de AppImage en start hem met
    -- --autostart; ontbreekt de AppImage, dan gebeurt er niets.
    hl.exec_cmd("command -v simter-vibetyper >/dev/null 2>&1 && simter-vibetyper")

    -- De Quickshell-balk.
    hl.exec_cmd("quickshell -c simter-bar")
end)
