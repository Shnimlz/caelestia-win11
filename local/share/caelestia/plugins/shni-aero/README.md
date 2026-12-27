# Aero

Plugin local para Caelestia (fork con plugins). Ajustes: Configuración → Plugins → Aero.

| Función | Atajo |
| --- | --- |
| Alt+Tab con miniaturas vivas | `Alt+Tab`, `Shift+Alt+Tab` |
| Flip 3D | `Super+Tab`, `Shift+Super+Tab` |
| Minimizar / restaurar la última | `Super+H` / `Super+Shift+H` |
| Mostrar escritorio | `Super+Alt+D`, o la franja del extremo derecho de la barra |

Los atajos están en `~/.config/caelestia/hypr-user.lua`.

Por terminal: `qs -c caelestia ipc call aero <flip|tab|minimize|restore|desktop|emojis|welcome>` y
`qs -c caelestia ipc call aero saver <pipes|mystify|stars|bubbles|random>`.

La barra y el menú Inicio están fuera del plugin, en `~/.config/quickshell/caelestia/modules/`. Con el
plugin apagado siguen funcionando, sin minimizar ni Peek.

Shaders: tras editar un `.vert` o `.frag`, recompílalo con
`/usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es,330" --hlsl 50 --msl 12 -o X.qsb X`.
