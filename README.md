# caelestia-win11

Hyprland con el aspecto de Windows 11 y lo bueno de un rice de Arch: menú Inicio, barra de tareas y
**Configuración** calcados de Windows, más Flip 3D, Alt+Tab con miniaturas, lámpara mágica y los
salvapantallas de siempre. Son los dots completos de mi PC con CachyOS, sobre el shell
[Caelestia](https://github.com/caelestia-dots/shell).

<a href="media/configuracion.mp4"><img src="media/configuracion.webp" alt="Recorrido por Configuración: se abre desde Inicio, cambia de tema y busca actualizaciones" width="100%"></a>

<sub>Pulsa cualquier vista para abrir el vídeo completo. Se grabaron en una sesión de pruebas, con redes y
actualizaciones de ejemplo.</sub>

## Qué trae

### Configuración

La ventana de ajustes de Windows 11, pero con cosas de Linux que funcionan de verdad:

| Sección | Qué hace |
|---|---|
| Sistema | Pantalla (si no confirmas el cambio, se deshace a los 15 s), sonido, notificaciones, energía, almacenamiento, multitarea, instantáneas de Btrfs, portapapeles |
| Bluetooth y dispositivos | Emparejar, y velocidad, aceleración y rueda del mouse |
| Red e Internet | Wi-Fi, Ethernet, VPN, modo avión, adaptadores y DNS |
| Personalización | Fondo, colores, temas, fuentes, bloqueo, Inicio, barra de tareas y paneles |
| Aplicaciones | Tamaño y fecha de cada paquete, desinstalar, predeterminadas, extensiones del shell |
| Cuentas · Hora e idioma | Foto, contraseña, usuarios, zona horaria, distribución y repetición del teclado |
| Juegos · Accesibilidad | Modo de juego, grabación, tamaño del texto, filtros para daltonismo |
| Privacidad y seguridad | Cortafuegos, arranque seguro, cifrado, SSH, y quién usa el micrófono o la cámara |
| Linux Update | Repositorios y AUR, historial, huérfanos, firmware |

Actualizar y desinstalar se hace en la propia ventana, con su progreso. La contraseña la pide el cuadro del
sistema (polkit): la ventana nunca la ve. Si reinicias el shell a mitad, `pacman` sigue y el panel vuelve a
engancharse.

<a href="media/actualizar.mp4"><img src="media/actualizar.webp" alt="Linux Update instalando paquetes con su progreso" width="100%"></a>

| | |
|---|---|
| ![Inicio](media/captura-inicio.webp) | ![Modo claro](media/captura-claro.webp) |
| ![Personalización](media/captura-personalizacion.webp) | ![Activación](media/captura-activacion.webp) |

### Menú Inicio

Anclados, recomendados, todas las aplicaciones y un buscador que también encuentra ajustes.

<a href="media/inicio.mp4"><img src="media/inicio.webp" alt="Menú Inicio: todas las aplicaciones y búsqueda" width="100%"></a>

### Ventanas

Flip 3D (`Super+Tab`) y Alt+Tab con miniaturas vivas.

<a href="media/ventanas.mp4"><img src="media/ventanas.webp" alt="Flip 3D y Alt+Tab" width="100%"></a>

Minimizar con lámpara mágica, vistas previas en la barra, Aero Peek y mostrar escritorio.

<a href="media/minimizar.mp4"><img src="media/minimizar.webp" alt="Minimizar, vistas previas y mostrar escritorio" width="100%"></a>

### Emojis

`Super+.` abre el panel de Windows: cuadrícula por categorías, nombre al pasar el ratón y copia al hacer clic.
Busca en español o en inglés, recuerda los recientes y tiene tonos de piel, kaomojis y símbolos. Con `Mayús` + clic
vas juntando varios.

<a href="media/emojis.mp4"><img src="media/emojis.webp" alt="Panel de emojis: buscar, elegir y pegar" width="100%"></a>

### Nostalgia

| Tuberías, Mystify, estrellas y burbujas | Bienvenida al iniciar sesión |
|---|---|
| <a href="media/salvapantallas.mp4"><img src="media/salvapantallas.webp" alt="Salvapantallas"></a> | <a href="media/bienvenida.mp4"><img src="media/bienvenida.webp" alt="Pantalla de bienvenida"></a> |

## Atajos

| Teclas | Acción |
|---|---|
| `Super` | Menú Inicio |
| `Alt+Tab` / `Super+Tab` | Cambiar de ventana / Flip 3D |
| `Super+H` / `Super+Mayús+H` | Minimizar / restaurar la última |
| `Super+Alt+D` | Mostrar el escritorio |
| `Super+.` | Panel de emojis |
| `Super+Mayús+S`, `Impr Pant` | Captura de una región |

El resto son los de [Caelestia](https://github.com/caelestia-dots/caelestia), en `config/hypr/hyprland/keybinds.lua`.

## Instalar

Probado en CachyOS con Hyprland 0.57 (configuración en Lua), Quickshell 0.3.2 y
`caelestia-shell-plugins-git` 2.5.0.r378 y `caelestia-cli-git` 1.1.4.r9.

> [!WARNING]
> **Necesita el shell r378 o posterior y el cli en C++.** Con versiones anteriores no arranca, y el instalador se
> niega. Una versión más nueva también puede quitar piezas que se usan aquí: Linux Update retiene esos dos
> paquetes (`modules/nexus/retenidos`), pero la terminal no.

```bash
git clone <este repositorio> ~/Github/caelestia-win11
```

Mira primero qué cambiaría:

```bash
~/Github/caelestia-win11/instalar.sh --simular
```

E instala. Lo que ya tuvieras se guarda en `~/.local/share/caelestia-respaldos`:

```bash
~/Github/caelestia-win11/instalar.sh --paquetes
```

`--shell` instala solo la parte del shell y respeta tus configuraciones de Hyprland, terminal, etc.

**Revisa esto antes de usarlo en otro equipo**, porque es de mi hardware:

- `config/caelestia/hypr-user.lua`: monitor (`HDMI-A-1`, 1080p a 75 Hz), teclado `latam` y mi ratón.
- `config/wireplumber`: apaga el audio de mi placa y deja el Bluetooth solo en A2DP.
- `sistema/gamemode.ini`: para una RX 5500 XT. No se instala solo; va en `/etc`.
- `local/bin/copia-hdd` y `vigila-nvme`: mis copias y mi disco.
- Los fondos animados los pone [Waywallen](https://github.com/waywallen/waywallen), que es aparte.

## Cómo está hecho

```
config/quickshell/caelestia/   lo que cambia del shell (el resto se enlaza al paquete)
  modules/nexus/               Configuración
    fluent/                    colores, medidas y textos de WinUI, y los ajustes de Hyprland
    controls/  common/         controles y tarjetas
    pages/                     una por sección
    datos.sh                   lee el sistema; no cambia nada
    paquetes.sh                instala y quita paquetes, con pkexec
  modules/launcher/            menú Inicio
  modules/bar/                 barra de tareas y vistas previas
config/caelestia/              ajustes del shell y de Hyprland propios
local/share/caelestia/plugins/shni-aero/   Flip 3D, minimizar, salvapantallas, bienvenida
```

Lo que cambias en Configuración sobre Hyprland se guarda en `~/.config/caelestia/hypr-settings.lua`, que se
carga al final. Bórralo, junto con `hypr-settings.json`, para volver a tu configuración.

`sincronizar.sh` trae al repo los cambios del equipo (solo lo que lista `archivos.txt`) y `revisar.sh` busca
claves y correos antes de publicar.

## Límites conocidos

- Si tienes Chrome, Chromium o Brave instalado y cerrado, `caelestia-lib` 0.1.0 lo abre oculto al cambiar de tema y
  se queda esperando para siempre. Por eso `config/caelestia/config.json` desactiva ese destino.
- El nombre de los emojis sale de los datos CLDR de Unicode que trae GTK 4. Para otro idioma:
  `python3 datos/generar.py fr`, dentro del plugin.
- Wi-Fi, Ethernet y modo avión necesitan NetworkManager. Con systemd-networkd o iwd solo se ve la conexión.
- Al instalar, `pacman` responde solo con sus opciones por defecto. Si hay un conflicto que exige elegir, se
  detiene sin cambiar nada y hay que resolverlo en la terminal.
- Los textos están en español; el resto del shell sigue en inglés porque aún no trae traducciones.
- La luz nocturna y los filtros de color usan un sombreador de pantalla: apágalos para jugar.
- Hyprland no ejecuta los programas de `autostart` por sí solo; la página de Inicio de sesión lo avisa.

## Créditos y licencia

- [Caelestia](https://github.com/caelestia-dots): el shell y los dots de los que sale todo esto.
- La edición con plugins y varias extensiones son de [deeadly137](https://github.com/deeadly137/caelestia-plugins).
- Tipografía [Selawik](https://github.com/microsoft/Selawik), de Microsoft (se instala aparte). Iconos de estado:
  Material Symbols. Los iconos de colores, los sonidos y los sombreadores son propios.

GPL-3.0, como Caelestia. Proyecto personal, sin relación con Microsoft. Windows es una marca de Microsoft.
