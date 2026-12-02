-- Toetsenbord, muis en touchpad.
-- De X11-layout stond op `us`; die keuze is hier overgenomen. Pas
-- kb_layout aan (bijvoorbeeld "nl") als een Nederlandse indeling gewenst is.

hl.config({
    input = {
        kb_layout = "us",
        kb_model = "pc105",
        kb_options = "",
        follow_mouse = 1,
        sensitivity = 0,

        touchpad = {
            natural_scroll = false,
            tap_to_click = true,
            disable_while_typing = true,
        },
    },
})

-- Drie vingers horizontaal: werkblad wisselen.
hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})
