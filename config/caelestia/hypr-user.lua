local bin = os.getenv("HOME") .. "/.local/bin/"

hl.monitor({
    output = "HDMI-A-1",
    mode = "1920x1080@74.97",
    position = "0x0",
    scale = 1,
})

hl.config({
    input = {
        kb_layout = "latam",
        numlock_by_default = true,
    },
})

hl.device({
    name = "usb-gaming-mouse",
    accel_profile = "flat",
    sensitivity = 0.0,
    natural_scroll = false,
    scroll_factor = 1.0,
})

hl.on("hyprland.start", function()
    hl.exec_cmd(bin .. "waywallen --no-ui")
    hl.exec_cmd("systemd-cat -t waywallen-colores-caelestia " .. bin .. "waywallen-colores-caelestia")
end)

-- Suavizar la entrada de ventanas y de la terminal (Ghostty / Yazi)
hl.curve("smoothDecel", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 5, bezier = "smoothDecel", style = "popin 88%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 5, bezier = "smoothDecel" })
hl.window_rule({
    match = { class = "com.mitchellh.ghostty" },
    animation = "popin 90%",
})

-- Capturas al portapapeles con grim y slurp, como en los atajos del respaldo.
for _, shortcut in ipairs({
    { "Print", "region" },
    { "SUPER + SHIFT + S", "region" },
    { "SUPER + SHIFT + ALT + S", "region" },
    { "ALT + Print", "ventana" },
    { "CTRL + Print", "pantalla" },
}) do
    hl.unbind(shortcut[1])
    hl.bind(shortcut[1], hl.dsp.exec_cmd(bin .. "captura-hyprland " .. shortcut[2]))
end

-- Aero: Flip 3D, Alt+Tab con miniaturas, minimizar y mostrar escritorio (plugin shni/aero del shell)
local function aero(keys, action, flags)
    hl.unbind(keys)
    hl.bind(keys, hl.dsp.global("caelestia:" .. action), flags)
end

aero("ALT + TAB", "aeroTab", { repeating = true })
aero("SHIFT + ALT + TAB", "aeroTabPrev", { repeating = true })
aero("SUPER + TAB", "aeroFlip", { repeating = true })
aero("SHIFT + SUPER + TAB", "aeroFlipPrev", { repeating = true })
aero("SUPER + H", "aeroMinimize")
aero("SUPER + SHIFT + H", "aeroRestore")
aero("SUPER + ALT + D", "aeroDesktop")
aero("SUPER + Period", "aeroEmoji") -- panel de emojis de Windows en vez de la lista de fuzzel

-- Soltar la tecla elige la ventana. `transparent` hace falta porque Hyprland silencia los atajos de
-- soltar SUPER en cuanto se usa otro atajo con esa tecla.
for _, key in ipairs({ "SUPER_L", "ALT_L" }) do
    hl.bind(key, hl.dsp.global("caelestia:aeroCommit"), {
        release = true, non_consuming = true, transparent = true, ignore_mods = true,
    })
end

-- Ventanas gelatinosas (como Compiz) y resorte al recolocar el mosaico; nativo de Hyprland 0.57
hl.config({ decoration = { wobble = { enabled = true, stiffness = 260, damping = 15, intensity = 0.16 } } })
hl.curve("aeroSpring", { type = "spring", mass = 1, stiffness = 210, damping = 21 })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, spring = "aeroSpring" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "emphasizedAccel", style = "popin 82%" })

-- Juegos (ver ~/ai_changes_report.md)
-- allow_tearing, direct_scanout y vrr vuelven a su valor original: con tearing, la RX 5500 XT rechazaba
-- los cambios de pagina asincronos (miles de errores EINVAL) y el raton iba a tirones.
hl.config({
    general = { allow_tearing = false },
    render  = { direct_scanout = 0 },
    misc    = { vrr = 0 },
})
for _, match in ipairs({
    { class = "^(steam_app_.*|gamescope)$" },
    { class = "^(Project ?Zomboid.*|zombie.*)$" },
    { title = "^Project Zomboid$" },
    { class = "^(Minecraft.*|com.mojang.minecraft.*)$" },
    { class = "^([Ff]ortnite.*)$" },
}) do
    hl.window_rule({ match = match, content = "game", opaque = true, no_blur = true, no_shadow = true, idle_inhibit = "always" })
end

-- Configuración (modules/nexus del shell): esquinas de 8 px como las ventanas de Windows 11
hl.window_rule({ name = "configuracion-win11", match = { class = "^org\\.quickshell$", title = "^Configuración$" }, rounding = 8 })

-- Lo que se cambia desde Configuración (pantalla, mouse, teclado, luz nocturna…). Va lo último para que mande.
pcall(require, "hypr-settings")
