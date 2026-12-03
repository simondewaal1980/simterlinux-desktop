-- Vensterregels. Houd dit bewust klein: liever geen verrassingen met
-- onbekende applicaties. Nieuwe regels kunnen hier per class worden
-- toegevoegd.

-- Negeer maximaliseerverzoeken van applicaties; Hyprland tegelt zelf.
hl.window_rule({
    name = "simter-suppress-maximize",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Los het slepen van XWayland-vensters op.
hl.window_rule({
    name = "simter-fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- Vibe Typer 1.6.5 zet zijn luisterindicator zelf zwevend met
-- `hyprctl keyword windowrule` en positioneert hem daarna met de oude
-- `movewindowpixel`-dispatcher. Hyprland 0.57 draait deze config in Lua en
-- kent die hyprlang-opdrachten niet meer (`unknown request`). Zonder regel
-- wordt de indicator een gewoon tegelvenster dat het halve scherm vult.
-- Deze regel neemt het gedrag over; de AppImage blijft ongewijzigd.
hl.window_rule({
    name = "simter-float-vibetyper-indicator",
    match = {
        class = "^vibe-typer$",
        title = "^Recording Indicator$",
    },
    float = true,
    pin = true,
    no_focus = true,
    no_follow_mouse = true,
    no_blur = true,
    no_shadow = true,
    no_anim = true,
    border_size = 0,
    -- Onderin het midden, met wat ruimte boven de onderrand.
    move = {
        "(monitor_w / 2) - (window_w / 2)",
        "monitor_h - window_h - 64",
    },
})

-- Hulpvensters van het hyprland-run-menu niet tegelen.
hl.window_rule({
    name = "simter-move-hyprland-run",
    match = { class = "hyprland-run" },
    move = "20 monitor_h-120",
    float = true,
})

-- Bewerkvenster van de sneltoetseneditor: een gewoon, focusbaar venster,
-- zodat tekstinvoer werkt; het hoort niet in de tegelindeling.
hl.window_rule({
    name = "simter-float-keybind-editor",
    match = { title = "^Simterlinux-sneltoets$" },
    float = true,
    center = true,
})

-- Veelgebruikte dialoogvensters zwevend en gecentreerd.
hl.window_rule({
    name = "simter-float-pavucontrol",
    match = { class = "^(org.pulseaudio.pavucontrol|pavucontrol)$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "simter-float-nm-connection-editor",
    match = { class = "^nm-connection-editor$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "simter-float-blueman",
    match = { class = "^(blueman-manager|org.blueman.Manager)$" },
    float = true,
    center = true,
})
