local bin = os.getenv("HOME") .. "/.local/bin/"

local function existe(ruta)
    local f = io.open(ruta)
    if f then f:close() end
    return f ~= nil
end

-- Distribución del teclado: la que se eligió al instalar el sistema. Se cambia en Configuración > Hora e idioma
local teclado = "us"
pcall(function()
    for linea in io.lines("/etc/vconsole.conf") do
        teclado = linea:match('^XKBLAYOUT="?([%w,]+)') or teclado
    end
end)
hl.config({ input = { kb_layout = teclado, numlock_by_default = true } })

-- Fondos animados, si se instaló Waywallen
hl.on("hyprland.start", function()
    if existe(bin .. "waywallen") then
        hl.exec_cmd(bin .. "waywallen --no-ui")
        hl.exec_cmd("systemd-cat -t waywallen-colores-caelestia " .. bin .. "waywallen-colores-caelestia")
    end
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

-- Atajos de Windows 11, Aero y sus efectos (win11.lua se actualiza con los dots; los cambios tuyos, debajo)
local ok, err = pcall(require, "win11")
if not ok then
    hl.notification.create({ text = "win11.lua: " .. tostring(err), timeout = 10000, icon = "error" })
end

-- Juegos: sin transparencias ni desenfoque, y sin que se apague la pantalla
for _, match in ipairs({
    { class = "^(steam_app_.*|gamescope)$" },
    { class = "^(Project ?Zomboid.*|zombie.*)$" },
    { title = "^Project Zomboid$" },
    { class = "^(Minecraft.*|com.mojang.minecraft.*)$" },
    { class = "^([Ff]ortnite.*)$" },
}) do
    hl.window_rule({ match = match, content = "game", opaque = true, no_blur = true, no_shadow = true, idle_inhibit = "always" })
end

-- Lo propio de un equipo (monitor, ratón, tarjeta gráfica): solo si existe hypr-equipo.lua
if existe(os.getenv("HOME") .. "/.config/caelestia/hypr-equipo.lua") then
    require("hypr-equipo")
end

-- Lo que se cambia desde Configuración (pantalla, mouse, teclado, luz nocturna…). Va lo último para que mande.
pcall(require, "hypr-settings")
