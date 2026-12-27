-- Atajos y efectos de Windows 11. Lo carga hypr-user.lua y se actualiza con los dots: para cambiar algo,
-- hazlo en hypr-user.lua después de `require`, no aquí.

-- Atajo que manda una orden al shell, en lugar del que hubiera en esas teclas
local function shell(keys, action, flags)
    hl.unbind(keys)
    hl.bind(keys, hl.dsp.global("caelestia:" .. action), flags)
end

-- Aero: Flip 3D, Alt+Tab con miniaturas, minimizar y mostrar escritorio (plugin shni/aero)
shell("ALT + TAB", "aeroTab", { repeating = true })
shell("SHIFT + ALT + TAB", "aeroTabPrev", { repeating = true })
shell("SUPER + TAB", "aeroFlip", { repeating = true })
shell("SHIFT + SUPER + TAB", "aeroFlipPrev", { repeating = true })
shell("SUPER + H", "aeroMinimize")
shell("SUPER + SHIFT + H", "aeroRestore")
shell("SUPER + ALT + D", "aeroDesktop")

-- Soltar la tecla elige la ventana. `transparent` hace falta porque Hyprland silencia los atajos de
-- soltar SUPER en cuanto se usa otro atajo con esa tecla.
for _, key in ipairs({ "SUPER_L", "ALT_L" }) do
    hl.bind(key, hl.dsp.global("caelestia:aeroCommit"), {
        release = true, non_consuming = true, transparent = true, ignore_mods = true,
    })
end

-- Los de Windows
shell("SUPER + Period", "aeroEmoji")            -- emojis
shell("SUPER + X", "winMenu")                   -- vínculos rápidos (antes: redimensionar con el mouse)
shell("SUPER + R", "winRun")                    -- Ejecutar (antes: espacio de tareas)
shell("SUPER + A", "quickSettings")             -- configuración rápida
shell("SUPER + I", "winSettings")               -- Configuración
shell("SUPER + E", "winExplorer")               -- el explorador que elijas en Configuración
shell("SUPER + SHIFT + S", "winSnip")           -- Recortes: elegir una zona, dibujar encima, copiar o guardar
shell("CTRL + SHIFT + Escape", "taskManager")   -- Administrador de tareas (antes: espacio con btop)

-- Volumen por el shell: junta los cambios seguidos, que unos audífonos Bluetooth aplican despacio
shell("XF86AudioRaiseVolume", "volumeUp", { locked = true, repeating = true })
shell("XF86AudioLowerVolume", "volumeDown", { locked = true, repeating = true })
shell("XF86AudioMute", "volumeMute", { locked = true })

-- Ventanas gelatinosas (como Compiz) y resorte al recolocar el mosaico; nativo de Hyprland 0.57
hl.config({ decoration = { wobble = { enabled = true, stiffness = 260, damping = 15, intensity = 0.16 } } })
hl.curve("aeroSpring", { type = "spring", mass = 1, stiffness = 210, damping = 21 })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, spring = "aeroSpring" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "emphasizedAccel", style = "popin 82%" })

-- Configuración y Administrador de tareas: esquinas de 8 px, como en Windows 11
hl.window_rule({ name = "ventanas-win11", match = { class = "^(org\\.quickshell|caelestia-(fotos|notas))$" }, rounding = 8 })
hl.window_rule({ name = "apps-win11", match = { class = "^caelestia-(fotos|notas)$" }, float = true, center = true })
