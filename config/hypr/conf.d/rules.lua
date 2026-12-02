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

-- Hulpvensters van het hyprland-run-menu niet tegelen.
hl.window_rule({
    name = "simter-move-hyprland-run",
    match = { class = "hyprland-run" },
    move = "20 monitor_h-120",
    float = true,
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
