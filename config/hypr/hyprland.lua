-- Simterlinux — Hyprland-configuratie.
--
-- Hyprland 0.55 en later laden `hyprland.lua` automatisch als dat bestaat;
-- de oude hyprlang-variant (`hyprland.conf`) wordt dan niet meer gelezen.
-- Hyprland 0.57.2 is de versie waarop deze config is getest. De klassieke
-- `.conf`-syntax wordt door upstream na enkele releases verwijderd, daarom
-- gebruikt Simterlinux meteen Lua.
--
-- Opbouw:
--   conf.d/environment.lua   Wayland-, Qt- en NVIDIA-variabelen
--   conf.d/general.lua       uiterlijk, gaps, randen, blur en animaties
--   conf.d/input.lua         toetsenbord, muis, touchpad en gestures
--   conf.d/binds.lua         sneltoetsen
--   conf.d/rules.lua         vensterregels
--   conf.d/autostart.lua     balk, wallpaper, meldingen en klembord
--   generated/theme.lua      kleuren en afmetingen uit settings.json (stap 10)
--   generated/monitor.lua    monitorregels (stap 10)
--
-- De config werkt ook vanuit de repo: `Hyprland --verify-config -c
-- config/hypr/hyprland.lua`. Het pad van dit bestand bepaalt waar de
-- andere onderdelen worden gezocht.

local home = os.getenv("HOME") or "/home/simon"
local source = debug.getinfo(1, "S").source:gsub("^@", "")
local here = source:match("^(.*/)") or (home .. "/.config/hypr/")
if here:sub(1, 2) == "~/" then
    here = home .. here:sub(2)
end

-- Standaardwaarden. generated/theme.lua mag deze overschrijven; zo werkt de
-- config ook voordat de instellingenwidget voor het eerst iets heeft
-- gegenereerd. De kleuren komen overeen met het donkere Theme-fallbackpalet.
simter = {
    accent = "rgba(3c8ce6ee)",
    accentMuted = "rgba(2b6db3aa)",
    inactiveBorder = "rgba(1e3440aa)",
    gapsIn = 5,
    gapsOut = 12,
    borderWidth = 2,
    rounding = 8,
}

local function load(relative)
    local file = here .. relative
    local chunk, err = loadfile(file)
    if not chunk then
        -- Een ontbrekend generated-bestand is niet fataal; de defaults gelden.
        if relative:match("^generated/") then
            return
        end
        error("Simterlinux: kan " .. file .. " niet laden: " .. tostring(err))
    end

    local ok, runtimeError = pcall(chunk)
    if not ok then
        error("Simterlinux: fout in " .. file .. ": " .. tostring(runtimeError))
    end
end

load("generated/theme.lua")

-- Veilige standaard: elke monitor op 150%. generated/monitor.lua (stap 10)
-- komt hierna en mag dit per connector overschrijven.
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = 1.5,
})

load("generated/monitor.lua")
load("conf.d/environment.lua")
load("conf.d/general.lua")
load("conf.d/input.lua")
load("conf.d/binds.lua")
load("conf.d/rules.lua")
load("conf.d/autostart.lua")
