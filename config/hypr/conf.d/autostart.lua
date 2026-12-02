-- Autostart. Alles wat de Simterlinux-desktop nodig heeft, start hier.
-- De balk wordt pas in stap 11 geïnstalleerd; tot die tijd faalt
-- `quickshell -c simter-bar` stil als de symlink nog ontbreekt.

hl.on("hyprland.start", function()
    -- Wallpaper en idle/lock. hyprpaper leest ~/.config/hypr/hyprpaper.conf.
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle")

    -- Polkit-agent voor GUI-authenticatie (sudo, updates, netwerk).
    hl.exec_cmd("/usr/libexec/hyprpolkitagent")

    -- Meldingen (fnott) en klembordgeschiedenis (cliphist).
    hl.exec_cmd("fnott")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- De Quickshell-balk.
    hl.exec_cmd("quickshell -c simter-bar")
end)
