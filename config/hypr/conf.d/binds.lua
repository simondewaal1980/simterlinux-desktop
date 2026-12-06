-- Sneltoetsen. Dezelfde indeling wordt in stap 9 voor BSPWM gebruikt.
--
-- De terminal is kitty, de bestandsbeheerder pcmanfm-qt en het menu Rofi.
-- De balk heeft een eigen powermenu met bevestiging; daarom is er bewust
-- geen directe uitlog-/herstarttoets.

-- Bestaat generated/keybinds.lua, dan is dat de volledige lijst uit de
-- sneltoetseneditor (Instellingen → Sneltoetsen). Ontbreekt het bestand, dan
-- gelden de standaardwaarden hieronder. Zo werkt de config ook vóór de
-- eerste keer genereren en in een verse checkout.
local source = debug.getinfo(1, "S").source:gsub("^@", "")
local here = source:match("^(.*/)") or ""
local generated = loadfile(here .. "../generated/keybinds.lua")

if generated then
    local ok, err = pcall(generated)
    if not ok then
        error("Simterlinux: fout in generated/keybinds.lua: " .. tostring(err))
    end
else

local mainMod = "SUPER"

local terminal = "kitty"
local fileManager = "pcmanfm-qt"

-- Applicaties en menu's (Rofi, thema uit palette.json)
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("google-chrome-stable"))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("simter-rofi apps"))
hl.bind(mainMod .. " + TAB", hl.dsp.exec_cmd("simter-rofi windows"))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("simter-rofi menu"))

-- Vensters
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("simter-rofi clipboard"))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + O", hl.dsp.window.pin())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Focus en verplaatsen
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))

-- Werkbladen 1 t/m 10 (toets 0 is werkblad 10)
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scrollen door werkbladen
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Speciale (scratchpad-)werkblad
hl.bind(mainMod .. " + grave", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "special:magic" }))

-- Slepen en formaat wijzigen met de muis
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Schermafdrukken
hl.bind("Print", hl.dsp.exec_cmd([[grim - | wl-copy]]))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | wl-copy]]))

-- Vergrendelen en herladen
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("pidof hyprlock >/dev/null || hyprlock"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.reload_config())

-- Mediatoetsen
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true, repeating = true })

end

-- OBS-opname. Bewust buiten de generated-lijst: de sneltoetseneditor schrijft
-- generated/keybinds.lua opnieuw en mag deze toetsen niet laten verdwijnen.
-- simter-obs-record praat met de lokale WebSocket-server van OBS.
hl.bind("SUPER + F9", hl.dsp.exec_cmd("simter-obs-record toggle"))
hl.bind("SUPER + F10", hl.dsp.exec_cmd("simter-obs-record pause"))
