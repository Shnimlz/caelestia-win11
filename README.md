<div align="center">
<p align="center"><img src="media/logo.webp" alt="Caelestia" width="560"></p>

Hyprland with the look of Windows 11 and the best of an Arch rice, for people who want CachyOS without living in the
terminal: Start menu, taskbar, **Settings** and **Task Manager** modelled on Windows, plus Flip 3D, Alt+Tab with live
thumbnails, the genie effect and the old screen savers. These are my PC's dots, on top of the
[Caelestia](https://github.com/caelestia-dots/shell) shell.

[![Checks](https://github.com/Shnimlz/caelestia-win11/actions/workflows/publicar.yml/badge.svg)](https://github.com/Shnimlz/caelestia-win11/actions/workflows/publicar.yml)

**[Install](#install)** · [Español](README.es.md)

<a href="media/configuracion.mp4"><img src="media/configuracion.webp" alt="Tour of Settings: opened from Start, changes the theme and checks for updates" width="100%"></a>

<sub>Click any preview for the full video. They were recorded in a test session, with sample networks and
updates.</sub>

</div>

### Settings

The Windows 11 settings window, with Linux things that really work. No option opens a terminal:

| Section | What it does |
|---|---|
| System | **Window mode** (tiled, hybrid or floating like Windows), codec of each sound device. Display (an unconfirmed change reverts after 15 s), sound, notifications, power, storage, multitasking, Btrfs snapshots, clipboard |
| Bluetooth & devices | Pair and see the battery, printers, device manager, mouse buttons and DPI |
| Privacy & security | Firewall and SSH from start to finish, secure boot, encryption, and who is using the microphone or camera |
| Network & internet | Wi-Fi, Ethernet, VPN, proxy, IP and DNS (if you lose the connection, it rolls back), diagnostics and active connections |
| Personalization | Background, colors, themes, fonts (drop them to install), lock screen, Start, taskbar and panels |
| Apps | Uninstall, defaults by category or extension, Windows programs, recommended apps, extensions |
| Accounts · Time & language | Picture, password, add and remove users, time zone, keyboard and language packs |
| Gaming · Accessibility | Game mode, what your graphics card is missing to give all it can, recording, text size, color blindness filters |
| Linux Update | Repositories, AUR and **these dots**; history, restore points, firmware, `.pacnew` and going back to another version |

Updating and uninstalling happen in the window itself, with their progress. The password is asked for right there (or
in a dialog of its own if you're doing something else) and goes straight to polkit: it's never stored or logged. If you
restart the shell halfway, `pacman` carries on and the panel picks it up again.

<a href="media/actualizar.mp4"><img src="media/actualizar.webp" alt="Linux Update installing packages with progress" width="100%"></a>

| | |
|---|---|
| ![Home](media/captura-inicio.webp) | ![Light mode](media/captura-claro.webp) |
| ![Personalization](media/captura-personalizacion.webp) | ![Activation](media/captura-activacion.webp) |

### Restore points

Btrfs snapshots as System Restore: which programs change, restoring while the PC is on, and undoing it if that wasn't
it. If the point has another kernel, it explains how to do it from the boot menu.

![Restore points](media/captura-puntos.webp)

### Task Manager

Processes grouped by app, performance, history, startup, users, details and services. `Ctrl+Shift+Esc`.

![Task Manager](media/captura-tareas.webp)

| `Super+X` | `Super+A` |
|---|---|
| ![Quick links](media/captura-winx.webp) | ![Quick settings](media/captura-rapida.webp) |

### Windows programs

Off until you ask for it. Once on, clicking an `.exe` opens it with Proton: first it shows its icon and publisher, and
warns you if it came from the Internet. Whatever you install shows up in Start. Games with kernel anti-cheat and
anything that needs its own drivers don't work, and it's **not a sandbox**: the program can see your files.

![Windows programs](media/captura-windows.webp)

### Open and save

The dialog programs show when they ask for a file, in Windows 11 style, with thumbnails and the option
of dropping files on it from the file explorer. It's an `xdg-desktop-portal` backend; turn it on in Default apps. If the
shell doesn't answer, the GTK one appears.

![File dialog](media/captura-archivos.webp)

### Photos and Notepad

Two apps of our own: **Photos** shows pictures and videos, crops, rotates and has a filmstrip; **Notepad** has tabs, find
and replace, and keeps each file's encoding and line endings.

| | |
|---|---|
| ![Photos](media/captura-fotos.webp) | ![Notepad](media/captura-notas.webp) |

### Start menu

Pinned, recommended, all apps, and a search that also finds settings.

<a href="media/inicio.mp4"><img src="media/inicio.webp" alt="Start menu: all apps and search" width="100%"></a>

### Windows

Three modes in Settings > System > Multitasking: **Normal** (Hyprland's tiling), **Hybrid** (tiling plus floating) and
**Windows**: a title bar with — ☐ ✕ on every app, resize from any edge, and snap by dragging to the sides.

Those bars are drawn by [hyprbars](https://github.com/hyprwm/hyprland-plugins), Hyprland's own plugin. The first time, and
after each Hyprland update, it's compiled in the background for your exact version (about 30 seconds, needs `base-devel`).
Until then, or if it can't, the bars have no buttons. In the other two modes nothing is loaded.

![Windows mode, with title bars on every app](media/captura-modos.webp)

Flip 3D (`Super+Tab`) and Alt+Tab with live thumbnails.

<a href="media/ventanas.mp4"><img src="media/ventanas.webp" alt="Flip 3D and Alt+Tab" width="100%"></a>

Minimize with the genie effect, taskbar previews, Aero Peek and show desktop.

<a href="media/minimizar.mp4"><img src="media/minimizar.webp" alt="Minimize, previews and show desktop" width="100%"></a>

### Emoji

`Super+.` opens the Windows panel: a grid by category, the name on hover and copy on click. It searches in
English or Spanish, remembers recent ones and has skin tones, kaomoji and symbols. `Shift` + click collects several.

<a href="media/emojis.mp4"><img src="media/emojis.webp" alt="Emoji panel: search, pick and paste" width="100%"></a>

### Nostalgia

| Pipes, Mystify, stars and bubbles | Welcome screen on sign-in |
|---|---|
| <a href="media/salvapantallas.mp4"><img src="media/salvapantallas.webp" alt="Screen savers"></a> | <a href="media/bienvenida.mp4"><img src="media/bienvenida.webp" alt="Welcome screen"></a> |

## Shortcuts

| Keys | Action |
|---|---|
| `Super` | Start menu |
| `Alt+Tab` / `Super+Tab` | Switch windows / Flip 3D |
| `Super+H` / `Super+Shift+H` | Minimize / restore the last one |
| `Super+Alt+D` | Show desktop |
| `Super+.` | Emoji panel |
| `Super+X` / `Super+R` | Quick links / Run |
| `Super+I` / `Super+A` / `Super+E` | Settings / Quick settings / File Explorer |
| `Ctrl+Shift+Esc` | Task Manager |
| `Super+Shift+S` | Snip: pick an area, draw on it, copy or save |
| `Print Screen` | Copy an area to the clipboard |

The rest are [Caelestia's](https://github.com/caelestia-dots/caelestia), in `config/hypr/hyprland/keybinds.lua`.

## Install

Tested on CachyOS with Hyprland 0.57 (Lua configuration), Quickshell 0.3.2, `caelestia-shell-plugins-git` 2.5.0.r378 and
`caelestia-cli-git` 1.1.4.r9.

> [!WARNING]
> **It needs shell r378 or later and the C++ cli.** With older versions it won't start, and the installer refuses. A newer
> version may also remove parts used here: Linux Update holds those two packages back
> (`modules/nexus/retenidos`), but the terminal doesn't.

Installing is the only thing you do in the terminal. It downloads the latest release, checks its checksum and installs it
with the packages it needs:

```bash
curl -fsSL https://github.com/Shnimlz/caelestia-win11/releases/latest/download/caelestia-win11 | bash -s install
```

Or from the repository, looking first at what it would change:

```bash
git clone https://github.com/Shnimlz/caelestia-win11 ~/Github/caelestia-win11
```

```bash
~/Github/caelestia-win11/instalar.sh --simular
```

```bash
~/Github/caelestia-win11/instalar.sh --paquetes
```

- **Your configuration is saved first** in `~/.local/share/caelestia-respaldos`: whatever is replaced and, on Btrfs or
  XFS, a full copy of `~/.config` that takes no space.
- If you keep your dots with symbolic links, the installer doesn't touch the files they point to.
- When it finishes it asks whether you also want these apps, downloaded from each one's official page:
  [Arke](https://github.com/Koimsurai/Arke) (file explorer; preview versions only on Linux),
  [Helium](https://github.com/imputnet/helium-linux) (browser),
  [ArtCraft Launcher](https://github.com/storytold/craft-launcher) (free office and editing) and
  [Waywallen](https://github.com/waywallen/waywallen) (animated wallpapers). They're in Settings too.
- `--shell` installs only the shell part and leaves your Hyprland, terminal and other settings alone.
- `--mi-equipo` adds what's in `equipo/`: my monitor, audio and disks. **Don't use it on another PC.**

Later versions arrive in **Settings > Linux Update**. If one doesn't start, it goes back to the previous one by itself.

To remove everything and get back what you had:

```bash
caelestia-win11 uninstall
```

## How it's built

```
config/quickshell/caelestia/   what changes in the shell (the rest is linked to the package)
  modules/nexus/               Settings
    fluent/                    WinUI colors, sizes and text styles, and the Hyprland settings
    controls/  common/         controls and cards
    pages/                     one per section
    datos.sh                   reads the system; changes nothing
    paquetes.sh                installs and removes packages, with pkexec
    instantaneas.py red.sh …   what needs root: they accept a few orders and nothing else
    exe.py selector.py apps.py Windows programs, file dialog and recommended apps
  modules/taskmgr/             Task Manager
  modules/win11/               Win+X, Run, quick settings and prompts
  modules/apps/                Photos and Notepad, each in its own process
  modules/launcher/            Start menu
  modules/bar/                 taskbar and previews
config/caelestia/              our own shell and Hyprland settings
local/share/caelestia/plugins/shni-aero/   Flip 3D, minimize, screen savers, welcome screen
idiomas/                       one XML per language, published separately
equipo/                        only for my PC
pruebas/                       what is checked on every commit
```

Every commit checks syntax, languages and the installer, and starts the shell without a screen to open every page in both
languages. If it passes and it's on `main`, a version is published.

English comes built in; Spanish, Portuguese (Brazil), French, German, Italian, Russian, Japanese, Korean and Simplified
Chinese are downloaded in Settings > Language & region.
**To add another**, copy `idiomas/pt.xml` with your language code and translate it: it's Qt Linguist's format, with one
part for these dots (from Spanish) and another for Caelestia (from English). `pruebas/idiomas.py` tells you if something
is missing.

What you change in Settings about Hyprland is saved in `~/.config/caelestia/hypr-settings.lua`, loaded last. Delete it,
along with `hypr-settings.json`, to go back to your configuration.

`sincronizar.sh` brings the PC's changes into the repo (only what `archivos.txt` lists) and `revisar.sh` looks for keys and
email addresses before publishing.

## Known limits

- If Chrome, Chromium or Brave is installed and closed, `caelestia-lib` 0.1.0 opens it hidden when the theme changes and
  waits forever. That's why `config/caelestia/config.json` turns that target off.
- Emoji names come from Unicode's CLDR data, which GTK 4 ships. For another language: `python3 datos/generar.py fr`, inside
  the plugin.
- Mouse DPI only works with Redragon and other Holtek mice (`04d9:fcXX`). The protocol was reverse engineered by
  [mouse_m908](https://github.com/dokutan/mouse_m908) and
  [redragon-mouse-linux](https://github.com/sekhnat/redragon-mouse-linux). Changing buttons works with any mouse.
- Wi-Fi, Ethernet and airplane mode need NetworkManager. With systemd-networkd or iwd you only see the connection.
- When installing, `pacman` answers with its defaults. If a conflict needs a choice, it stops without changing anything and
  you have to solve it in the terminal.
- Network usage per process needs the running kernel to be the installed one: after updating it, restart.
- Some Bluetooth headphones only report their battery with call mode (HFP) on; there's a button for it.
- Restoring a point brings back the system, not your home folder, and doesn't replace a backup.
- Night light and color filters use a screen shader: turn them off to play.
- Hyprland doesn't run `autostart` programs by itself; the Startup page tells you so.

## Credits and license

- [Caelestia](https://github.com/caelestia-dots): the shell and dots all this comes from.
- The plugin edition and several extensions are by [deeadly137](https://github.com/deeadly137/caelestia-plugins).
- Title bars: [hyprbars](https://github.com/hyprwm/hyprland-plugins), BSD-3-Clause, with a small patch of ours.
- [Selawik](https://github.com/microsoft/Selawik) typeface, by Microsoft (installed separately). Status icons: Material
  Symbols. The colored icons, sounds and shaders are our own.

GPL-3.0, like Caelestia. A personal project, unrelated to Microsoft. Windows is a Microsoft trademark.
