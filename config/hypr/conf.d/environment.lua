-- Omgevingsvariabelen voor de Hyprland-sessie.
--
-- Let op: de monitor wordt door Hyprland op 150% geschaald. Zet hier daarom
-- géén QT_SCALE_FACTOR/GDK_SCALE; anders schalen Qt- en GTK-apps dubbel.
-- XWayland-apps erven de compositorschaal via Hyprland.

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Adwaita")

-- GTK en Qt delen hetzelfde donkere thema. GTK leest de gegenereerde
-- ~/.config/gtk-{3,4}.0/gtk.css; Qt volgt via de GTK3-platformthema-plugin
-- en gebruikt Fusion als voorspelbare widgetstijl op Qt5 én Qt6.
hl.env("GTK_THEME", "Adwaita:dark")
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
hl.env("QT_STYLE_OVERRIDE", "Fusion")

-- Wayland eerst, met X11 als terugval voor oudere apps.
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("SDL_VIDEODRIVER", "wayland,x11")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")

-- NVIDIA (driver 620.70.10). KMS staat via GRUB op
-- nvidia_drm.modeset=1 en nvidia_drm.fbdev=0; zie docs/nvidia-status.md.
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("NVD_BACKEND", "direct")
hl.env("__GL_GSYNC_ALLOWED", "0")
hl.env("__GL_VRR_ALLOWED", "0")

-- Laat systemd-user en DBus de Wayland-sessie kennen, zodat portals,
-- meldingen en de polkit-agent goed werken.
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
