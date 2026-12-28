<div align="center">
<p align="center"><img src="media/logo.webp" alt="Caelestia" width="560"></p>


Hyprland con el aspecto de Windows 11 y lo bueno de un rice de Arch, para quien quiere CachyOS sin vivir en la
terminal: menú Inicio, barra de tareas, **Configuración** y **Administrador de tareas** calcados de Windows, más
Flip 3D, Alt+Tab con miniaturas, lámpara mágica y los salvapantallas de siempre. Son los dots de mi PC, sobre el
shell [Caelestia](https://github.com/caelestia-dots/shell).

[![Comprobar y publicar](https://github.com/Shnimlz/caelestia-win11/actions/workflows/publicar.yml/badge.svg)](https://github.com/Shnimlz/caelestia-win11/actions/workflows/publicar.yml)

**[Instalar](#instalar)** · [English](README.md)

<a href="media/configuracion.mp4"><img src="media/configuracion.webp" alt="Recorrido por Configuración: se abre desde Inicio, cambia de tema y busca actualizaciones" width="100%"></a>

<sub>Pulsa cualquier vista para abrir el vídeo completo. Se grabaron en una sesión de pruebas, con redes y
actualizaciones de ejemplo.</sub>


</div>

### Configuración

La ventana de ajustes de Windows 11, pero con cosas de Linux que funcionan de verdad. Ninguna opción abre una
terminal:

| Sección | Qué hace |
|---|---|
| Sistema | **Modo de las ventanas** (mosaico, híbrido o flotantes como en Windows), códec de cada aparato de sonido. Pantalla (si no confirmas el cambio, se deshace a los 15 s), sonido, notificaciones, energía, almacenamiento, multitarea, instantáneas de Btrfs, portapapeles |
| Bluetooth y dispositivos | Emparejar y ver la batería, impresoras, administrador de dispositivos, botones y DPI del mouse |
| Privacidad y seguridad | Cortafuegos y SSH de principio a fin, arranque seguro, cifrado, y quién usa el micrófono o la cámara |
| Red e Internet | Wi-Fi, Ethernet, VPN, proxy, IP y DNS (si te quedas sin conexión, vuelve atrás), diagnóstico y conexiones activas |
| Personalización | Fondo, colores, temas, fuentes (suéltalas para instalarlas), bloqueo, Inicio, barra de tareas y paneles |
| Aplicaciones | Desinstalar, predeterminadas por categoría o por extensión, programas de Windows, recomendadas, extensiones |
| Cuentas · Hora e idioma | Foto, contraseña, crear y quitar usuarios, zona horaria, teclado y paquetes de idioma |
| Juegos · Accesibilidad | Modo de juego, qué le falta a tu tarjeta gráfica para rendir al máximo, grabación, tamaño del texto, filtros para daltonismo |
| Linux Update | Repositorios, AUR y **estos dots**; historial, puntos de restauración, firmware, `.pacnew` y volver a otra versión |

Actualizar y desinstalar se hace en la propia ventana, con su progreso. La contraseña se escribe ahí mismo (o en
un cuadro aparte si estás en otra cosa) y va directa a polkit: no se guarda ni queda en ningún registro. Si reinicias el
shell a mitad, `pacman` sigue y el panel vuelve a engancharse.

<a href="media/actualizar.mp4"><img src="media/actualizar.webp" alt="Linux Update instalando paquetes con su progreso" width="100%"></a>

| | |
|---|---|
| ![Inicio](media/captura-inicio.webp) | ![Modo claro](media/captura-claro.webp) |
| ![Personalización](media/captura-personalizacion.webp) | ![Activación](media/captura-activacion.webp) |

### Puntos de restauración

Las instantáneas de Btrfs, como Restaurar sistema: qué programas cambian, restaurar con el equipo encendido y
deshacerlo si no era eso. Si el punto tiene otro kernel, explica cómo hacerlo desde el menú de arranque.

![Puntos de restauración](media/captura-puntos.webp)

### Administrador de tareas

Procesos agrupados por aplicación, rendimiento, historial, arranque, usuarios, detalles y servicios. `Ctrl+Mayús+Esc`.

![Administrador de tareas](media/captura-tareas.webp)

| `Super+X` | `Super+A` |
|---|---|
| ![Vínculos rápidos](media/captura-winx.webp) | ![Configuración rápida](media/captura-rapida.webp) |

### Programas de Windows

Apagado hasta que lo pides. Al activarlo, un clic en un `.exe` lo abre con Proton: antes enseña su icono y su
editor, y avisa si viene de Internet. Lo que instales aparece en Inicio. No funcionan los juegos con anticheat de
kernel ni lo que necesita controladores propios, y **no es un sandbox**: el programa ve tus archivos.

![Programas de Windows](media/captura-windows.webp)

### Abrir y guardar

El cuadro que sale cuando un programa te pide un archivo, con el aspecto de Windows 11, miniaturas y la opción de
soltarle archivos desde el explorador. Es un backend de `xdg-desktop-portal`; se activa en Aplicaciones
predeterminadas y, si el shell no contesta, sale el de GTK.

![Cuadro de abrir archivos](media/captura-archivos.webp)

### Fotos y Bloc de notas

Dos aplicaciones propias: **Fotos** ve imágenes y vídeos, recorta, gira y tiene tira de miniaturas; el **Bloc de notas**
tiene pestañas, buscar y reemplazar, y conserva la codificación y los fines de línea del archivo.

| | |
|---|---|
| ![Fotos](media/captura-fotos.webp) | ![Bloc de notas](media/captura-notas.webp) |

### Menú Inicio

Anclados, recomendados, todas las aplicaciones y un buscador que también encuentra ajustes.

<a href="media/inicio.mp4"><img src="media/inicio.webp" alt="Menú Inicio: todas las aplicaciones y búsqueda" width="100%"></a>

### Ventanas

Tres modos en Configuración > Sistema > Multitarea: **Normal** (el mosaico de Hyprland), **Híbrido** (mosaico y
flotantes) y **Windows**: barra de título con — ☐ ✕ en todas las aplicaciones, tamaño libre desde cualquier borde y
acople al arrastrar a los lados.

Esas barras las dibuja [hyprbars](https://github.com/hyprwm/hyprland-plugins), el complemento de la propia Hyprland. La
primera vez, y tras cada actualización de Hyprland, se compila en segundo plano para tu versión exacta (unos 30 segundos;
necesita `base-devel`). Mientras tanto, o si no se puede, las barras salen sin botones. En los otros dos modos no se carga.

![Modo Windows, con barra de título en todas las aplicaciones](media/captura-modos.webp)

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
| `Super+X` / `Super+R` | Vínculos rápidos / Ejecutar |
| `Super+I` / `Super+A` / `Super+E` | Configuración / Configuración rápida / Explorador |
| `Ctrl+Mayús+Esc` | Administrador de tareas |
| `Super+Mayús+S` | Recorte: elige una zona, dibuja encima, copia o guarda |
| `Impr Pant` | Copiar una zona al portapapeles |

El resto son los de [Caelestia](https://github.com/caelestia-dots/caelestia), en `config/hypr/hyprland/keybinds.lua`.

## Instalar

Probado en CachyOS con Hyprland 0.57 (configuración en Lua), Quickshell 0.3.2 y
`caelestia-shell-plugins-git` 2.5.0.r378 y `caelestia-cli-git` 1.1.4.r9.

> [!WARNING]
> **Necesita el shell r378 o posterior y el cli en C++.** Con versiones anteriores no arranca, y el instalador se
> niega. Una versión más nueva también puede quitar piezas que se usan aquí: Linux Update retiene esos dos
> paquetes (`modules/nexus/retenidos`), pero la terminal no.

La instalación es lo único que se hace en la terminal. Descarga la última versión publicada, comprueba su suma y la
instala con los paquetes que necesita:

```bash
curl -fsSL https://github.com/Shnimlz/caelestia-win11/releases/latest/download/caelestia-win11 | bash -s install
```

O desde el repositorio, mirando antes qué cambiaría:

```bash
git clone https://github.com/Shnimlz/caelestia-win11 ~/Github/caelestia-win11
```

```bash
~/Github/caelestia-win11/instalar.sh --simular
```

```bash
~/Github/caelestia-win11/instalar.sh --paquetes
```

- **Tu configuración se guarda antes** en `~/.local/share/caelestia-respaldos`: lo que se sustituye y, si el disco es
  Btrfs o XFS, una copia entera de `~/.config` que no ocupa espacio.
- Si llevas tus dots con enlaces simbólicos, el instalador no toca los archivos a los que apuntan.
- Al terminar pregunta si quieres también estas aplicaciones, que se bajan de la página oficial de cada una:
  [Arke](https://github.com/Koimsurai/Arke) (explorador; en Linux solo hay versiones de prueba),
  [Helium](https://github.com/imputnet/helium-linux) (navegador),
  [ArtCraft Launcher](https://github.com/storytold/craft-launcher) (oficina y edición libres) y
  [Waywallen](https://github.com/waywallen/waywallen) (fondos animados). Están también en Configuración.
- `--shell` instala solo la parte del shell y respeta tus configuraciones de Hyprland, terminal, etc.
- `--mi-equipo` añade lo que hay en `equipo/`: mi monitor, mi audio y mis discos. **No lo uses en otro equipo.**

Las siguientes versiones llegan a **Configuración > Linux Update**. Si una no arranca, vuelve sola a la anterior.

Para quitarlo todo y dejar lo que tenías:

```bash
caelestia-win11 uninstall
```

## Cómo está hecho

```
config/quickshell/caelestia/   lo que cambia del shell (el resto se enlaza al paquete)
  modules/nexus/               Configuración
    fluent/                    colores, medidas y textos de WinUI, y los ajustes de Hyprland
    controls/  common/         controles y tarjetas
    pages/                     una por sección
    datos.sh                   lee el sistema; no cambia nada
    paquetes.sh                instala y quita paquetes, con pkexec
    instantaneas.py red.sh …   lo que necesita ser root: aceptan unas pocas órdenes y nada más
    exe.py selector.py apps.py programas de Windows, cuadro de archivos y aplicaciones recomendadas
  modules/taskmgr/             Administrador de tareas
  modules/win11/               Win+X, Ejecutar, configuración rápida y avisos
  modules/apps/                Fotos y Bloc de notas, cada una en su proceso
  modules/launcher/            menú Inicio
  modules/bar/                 barra de tareas y vistas previas
config/caelestia/              ajustes del shell y de Hyprland propios
local/share/caelestia/plugins/shni-aero/   Flip 3D, minimizar, salvapantallas, bienvenida
idiomas/                       un XML por idioma, que se publican sueltos
equipo/                        lo que solo vale para mi PC
pruebas/                       lo que se comprueba en cada commit
```

En cada commit se revisa la sintaxis, los idiomas y el instalador, y se arranca el shell sin pantalla para abrir todas
las páginas en los dos idiomas. Si pasa y es de `main`, se publica una versión.

El inglés viene puesto; el español, el portugués de Brasil, el francés, el alemán, el italiano, el ruso, el
japonés, el coreano y el chino simplificado se descargan en Configuración > Idioma y región.
**Para añadir otro**, copia `idiomas/pt.xml` con el código del tuyo y tradúcelo: es el formato de Qt Linguist, con una
parte de estos dots (desde el español) y otra de Caelestia (desde el inglés). `pruebas/idiomas.py` dice si falta algo.

Lo que cambias en Configuración sobre Hyprland se guarda en `~/.config/caelestia/hypr-settings.lua`, que se
carga al final. Bórralo, junto con `hypr-settings.json`, para volver a tu configuración.

`sincronizar.sh` trae al repo los cambios del equipo (solo lo que lista `archivos.txt`) y `revisar.sh` busca
claves y correos antes de publicar.

## Límites conocidos

- Si tienes Chrome, Chromium o Brave instalado y cerrado, `caelestia-lib` 0.1.0 lo abre oculto al cambiar de tema y
  se queda esperando para siempre. Por eso `config/caelestia/config.json` desactiva ese destino.
- El nombre de los emojis sale de los datos CLDR de Unicode que trae GTK 4. Para otro idioma:
  `python3 datos/generar.py fr`, dentro del plugin.
- Los DPI del mouse solo se cambian en los Redragon y otros con chip Holtek (`04d9:fcXX`). El protocolo lo descifraron
  [mouse_m908](https://github.com/dokutan/mouse_m908) y
  [redragon-mouse-linux](https://github.com/sekhnat/redragon-mouse-linux). Los botones se cambian en cualquiera.
- Wi-Fi, Ethernet y modo avión necesitan NetworkManager. Con systemd-networkd o iwd solo se ve la conexión.
- Al instalar, `pacman` responde solo con sus opciones por defecto. Si hay un conflicto que exige elegir, se
  detiene sin cambiar nada y hay que resolverlo en la terminal.
- El consumo de red por proceso necesita que el kernel en uso sea el instalado: tras actualizarlo, reinicia.
- La batería de algunos auriculares Bluetooth solo se conoce con el modo de llamada (HFP) encendido; hay un botón.
- Restaurar un punto devuelve el sistema, no tu carpeta personal, y no sustituye a una copia de seguridad.
- La luz nocturna y los filtros de color usan un sombreador de pantalla: apágalos para jugar.
- Hyprland no ejecuta los programas de `autostart` por sí solo; la página de Inicio de sesión lo avisa.

## Créditos y licencia

- [Caelestia](https://github.com/caelestia-dots): el shell y los dots de los que sale todo esto.
- La edición con plugins y varias extensiones son de [deeadly137](https://github.com/deeadly137/caelestia-plugins).
- Barras de título: [hyprbars](https://github.com/hyprwm/hyprland-plugins), BSD-3-Clause, con un pequeño parche nuestro.
- Tipografía [Selawik](https://github.com/microsoft/Selawik), de Microsoft (se instala aparte). Iconos de estado:
  Material Symbols. Los iconos de colores, los sonidos y los sombreadores son propios.

GPL-3.0, como Caelestia. Proyecto personal, sin relación con Microsoft. Windows es una marca de Microsoft.
