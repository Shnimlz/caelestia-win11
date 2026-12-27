-- Lo que solo vale para este equipo. Lo carga hypr-user.lua; se instala con `instalar.sh --mi-equipo`.
hl.monitor({
    output = "HDMI-A-1",
    mode = "1920x1080@74.97",
    position = "0x0",
    scale = 1,
})

hl.config({
    input = {
        kb_layout = "latam",
    },
})

hl.device({
    name = "usb-gaming-mouse",
    accel_profile = "flat",
    sensitivity = 0.0,
    natural_scroll = false,
    scroll_factor = 1.0,
})

-- Juegos (ver ~/ai_changes_report.md)
-- allow_tearing, direct_scanout y vrr vuelven a su valor original: con tearing, la RX 5500 XT rechazaba
-- los cambios de pagina asincronos (miles de errores EINVAL) y el raton iba a tirones.
hl.config({
    general = { allow_tearing = false },
    render  = { direct_scanout = 0 },
    misc    = { vrr = 0 },
})
