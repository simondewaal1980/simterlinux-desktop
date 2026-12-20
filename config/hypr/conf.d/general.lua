-- Uiterlijk en gedrag. De kleuren en afmetingen komen uit generated/theme.lua
-- en zijn dus vanuit de instellingenwidget te wijzigen (stap 10).

hl.config({
    general = {
        gaps_in = simter.gapsIn,
        gaps_out = simter.gapsOut,
        border_size = simter.borderWidth,

        col = {
            active_border = {
                colors = { simter.accent, simter.accentMuted },
                angle = 45,
            },
            inactive_border = simter.inactiveBorder,
        },

        resize_on_border = true,
        layout = "dwindle",
    },

    decoration = {
        rounding = simter.rounding,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 0.96,

        shadow = {
            enabled = true,
            range = 14,
            render_power = 3,
            color = "rgba(00000066)",
        },

        blur = {
            enabled = true,
            size = 5,
            passes = 2,
            vibrancy = 0.12,
            new_optimizations = true,
            xray = true,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        disable_hyprland_logo = true,
        force_default_wallpaper = 0,
        disable_splash_rendering = true,
        focus_on_activate = true,
        mouse_move_enables_dpms = true,
        key_press_enables_dpms = true,
    },

    binds = {
        workspace_back_and_forth = true,
        allow_workspace_cycles = true,
    },

    -- Hyprland 0.57 schakelt standaard automatisch naar HDR (10-bit/wide
    -- gamut) zodra een fullscreen-app zoals een browservideo HDR-content
    -- meldt. De iiyama PL3294UH ondersteunt die kleurmodus niet en verliest
    -- dan het beeld. Auto-HDR uitzetten houdt de monitor op de werkende
    -- sRGB/8-bit-modus; de app wordt gewoon naar SDR getonemapt.
    render = {
        cm_auto_hdr = 0,
    },

    xwayland = {
        enabled = true,
    },
})

-- Soepele, korte animaties. De curves komen uit de Hyprland-voorbeeldconfig.
hl.curve("simterOut", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("simterInOut", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("simterLinear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("simterQuick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.curve("simterSpring", { type = "spring", mass = 1, stiffness = 238.1191, damping = 24.21279333 })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "simterInOut" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "simterOut" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, spring = "simterSpring" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, spring = "simterSpring", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "simterLinear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "simterQuick" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "simterQuick" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "simterQuick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "simterOut" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "simterOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "simterLinear", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "simterInOut", style = "fade" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1.21, bezier = "simterInOut", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "simterInOut", style = "fade" })
