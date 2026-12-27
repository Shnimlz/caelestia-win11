// Núcleo del plugin: atajos, IPC y operaciones sobre ventanas. Las piezas visuales viven en sus
// propios archivos y reciben este objeto como `core`.
//
// La barra de tareas (fuera del plugin) solo habla con él a través de `Hooks`:
//   aero.toggle(toplevel) -> true si minimizó o restauró
//   aero.minimize(toplevel), aero.isMinimized(toplevel), aero.activate(toplevel)
//   aero.peek(toplevel | null), aero.unpeek(), aero.desktop()
// y ofrece `taskbar.iconPoint(toplevel)`. Con el plugin apagado no hay hooks y la barra vuelve a
// comportarse como siempre.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Plugins
import Caelestia.State
import qs.components.misc
import qs.services
import shni.aero

Scope {
    id: root

    required property SettingsObject settings

    readonly property string owner: "shni/aero"
    readonly property string minimizedWs: "special:minimized"
    readonly property ShellScreen activeScreen: Quickshell.screens.find(s => s.name === Hypr.focusedMonitor?.name) ?? Quickshell.screens[0]

    // Espacio de trabajo del que salió cada ventana minimizada, por dirección
    property var origins: ({})
    property var minimizedOrder: []
    property string beforeDesktop: ""

    function address(t: var): string {
        const a = t?.lastIpcObject?.address || t?.address || "";
        return !a || a.startsWith("0x") ? a : `0x${a}`;
    }

    // Sin `;`: hyprctl lo usa para separar los comandos de un lote.
    function lua(code: string): void {
        Hypr.extras.batchMessage([`eval ${code}`]);
    }

    function win(t: var): string {
        return Hypr.luaString(`address:${root.address(t)}`);
    }

    function isMinimized(t: var): bool {
        return t?.workspace?.name === root.minimizedWs;
    }

    // Ventanas de verdad, de la más reciente a la más antigua
    function windows(): var {
        return Hypr.toplevels.values.filter(t => t?.wayland && !Hypr.isToplevelIgnored(t)).sort((a, b) => {
            const m = Number(root.isMinimized(a)) - Number(root.isMinimized(b));
            return m || (a.lastIpcObject.focusHistoryID ?? 999) - (b.lastIpcObject.focusHistoryID ?? 999);
        });
    }

    // Recién arrancado, el shell no sabe cuál es la ventana activa hasta el primer cambio de foco
    function focused(): var {
        return Hypr.activeToplevel ?? Hypr.focusedMonitor?.activeWorkspace?.toplevels.values.find(t => t.lastIpcObject?.focusHistoryID === 0) ?? null;
    }

    // Rectángulo de la ventana en coordenadas de su pantalla
    function geometry(t: var): rect {
        const ipc = t?.lastIpcObject;
        const mon = t?.monitor?.lastIpcObject ?? Hypr.focusedMonitor?.lastIpcObject;
        if (!ipc?.size)
            return Qt.rect(0, 0, 0, 0);
        return Qt.rect(ipc.at[0] - (mon?.x ?? 0), ipc.at[1] - (mon?.y ?? 0), ipc.size[0], ipc.size[1]);
    }

    function iconPoint(t: var): point {
        const p = Hooks.call("taskbar.iconPoint", [t]);
        return p ?? Qt.point(root.activeScreen.width / 2, root.activeScreen.height - 30);
    }

    function play(name: string): void {
        if (!root.settings.sounds || RuntimeState.gameMode)
            return;
        const file = Qt.resolvedUrl(`sounds/${name}.ogg`).toString().replace(/^file:\/\//, "");
        Quickshell.execDetached(["pw-play", "--volume", String(root.settings.volume), file]);
    }

    function minimize(t: var): void {
        if (!t || root.isMinimized(t))
            return;
        const a = root.address(t);
        const o = Object.assign({}, root.origins);
        o[a] = t.workspace?.name ?? "";
        root.origins = o;
        root.minimizedOrder = [...root.minimizedOrder.filter(x => x !== a), a];
        root.unpeek();
        ghosts.fly(t, true, () => root.lua(`hl.dispatch(hl.dsp.window.move({ workspace = "${root.minimizedWs}", follow = false, window = ${root.win(t)} }))`));
        root.play("minimize");
    }

    function restore(t: var): void {
        const a = root.address(t);
        const ws = root.origins[a] || String(Hypr.focusedMonitor?.activeWorkspace?.name ?? "1");
        const o = Object.assign({}, root.origins);
        delete o[a];
        root.origins = o;
        root.minimizedOrder = root.minimizedOrder.filter(x => x !== a);
        root.unpeek();
        ghosts.fly(t, false, () => {
            root.lua(`hl.dispatch(hl.dsp.window.move({ workspace = ${Hypr.luaString(ws)}, follow = false, window = ${root.win(t)} }))`);
            root.lua(`hl.dispatch(hl.dsp.focus({ window = ${root.win(t)} }))`);
            root.lua(`hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = ${root.win(t)} }))`);
        });
        root.play("restore");
    }

    function restoreLast(): void {
        for (let i = root.minimizedOrder.length - 1; i >= 0; i--) {
            const t = Hypr.toplevels.values.find(w => root.address(w) === root.minimizedOrder[i]);
            if (t)
                return root.restore(t);
        }
        // Tras reiniciar el shell se pierde el orden, pero las ventanas siguen ahí
        const t = Hypr.toplevels.values.find(w => root.isMinimized(w));
        if (t)
            root.restore(t);
    }

    function activate(t: var): void {
        if (!t)
            return;
        if (root.isMinimized(t))
            return root.restore(t);
        root.unpeek();
        root.lua(`hl.dispatch(hl.dsp.focus({ window = ${root.win(t)} }))`);
        // El foco no sube las ventanas flotantes; hay que pedirlo aparte
        root.lua(`hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = ${root.win(t)} }))`);
    }

    function toggle(t: var): bool {
        if (root.isMinimized(t)) {
            root.restore(t);
            return true;
        }
        if (root.focused() === t) {
            root.minimize(t);
            return true;
        }
        return false;
    }

    // Mostrar escritorio salta a un espacio vacío en vez de minimizar todo: en un mosaico,
    // minimizar y restaurar cada ventana destruiría la distribución.
    function desktop(): void {
        root.unpeek();
        const ws = Hypr.focusedMonitor?.activeWorkspace;
        const empty = (ws?.toplevels.values.length ?? 0) === 0;
        if (empty && root.beforeDesktop) {
            Hypr.focusWorkspace(root.beforeDesktop);
            root.beforeDesktop = "";
        } else if (!empty) {
            root.beforeDesktop = ws.name;
            Hypr.focusWorkspace("empty");
        }
    }

    function hideWindows(hide: bool): void {
        root.lua(`if aero_hide then aero_hide:set_enabled(${hide}) end`);
    }

    function peek(t: var): void {
        peekLayer.show(t);
    }

    function unpeek(): void {
        peekLayer.hide();
    }

    function registerRules(): void {
        root.lua('aero_hide = hl.window_rule({ name = "aero-hide", enabled = false, match = { class = ".*" }, opacity = "0.0 override 0.0 override 0.0 override", opaque = false, no_blur = true, no_shadow = true, border_size = 0 })');
        root.lua('hl.layer_rule({ name = "aero-blur", match = { namespace = "caelestia-aero-(switcher|emoji)" }, blur = true, ignore_alpha = 0.2, no_anim = true })');
        root.lua('hl.layer_rule({ name = "aero-layers", match = { namespace = "caelestia-aero-(ghosts|peek|saver|welcome)" }, no_anim = true })');
    }

    // EntryPointLoader lo llama antes de destruir el objeto
    function onUnload(): void {
        root.hideWindows(false);
        Hooks.unregister(root.owner);
    }

    Component.onCompleted: {
        root.registerRules();
        Hooks.setFunction("aero.toggle", root.owner, t => root.toggle(t));
        Hooks.setFunction("aero.minimize", root.owner, t => root.minimize(t));
        Hooks.setFunction("aero.isMinimized", root.owner, t => root.isMinimized(t));
        Hooks.setFunction("aero.activate", root.owner, t => root.activate(t));
        Hooks.setFunction("aero.peek", root.owner, t => root.peek(t));
        Hooks.setFunction("aero.unpeek", root.owner, () => root.unpeek());
        Hooks.setFunction("aero.desktop", root.owner, () => root.desktop());
        Hooks.setFunction("aero.saver", root.owner, name => saver.start(name || root.settings.saver));
        if (root.settings.welcome)
            welcome.startOncePerSession();
    }

    Connections {
        function onConfigReloaded(): void {
            root.registerRules();
        }

        target: Hypr
    }

    Switcher {
        id: switcher

        core: root
    }

    Ghosts {
        id: ghosts

        core: root
    }

    Peek {
        id: peekLayer

        core: root
    }

    Saver {
        id: saver

        core: root
    }

    Welcome {
        id: welcome

        core: root
    }

    Emojis {
        id: emojis

        core: root
    }

    // Umbral en segundos: la pantalla se bloquea a los 180 en la configuración de Caelestia
    IdleMonitor {
        enabled: root.settings.saverMinutes > 0 && !RuntimeState.inhibitIdle && !RuntimeState.gameMode && !Players.list.some(p => p.isPlaying)
        timeout: Math.max(1, root.settings.saverMinutes) * 60
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle && !ShellState.sessionLocked)
                saver.start(root.settings.saver);
            else if (!isIdle)
                saver.stop();
        }
    }

    // qmllint disable unresolved-type
    CustomShortcut {
        name: "aeroFlip"
        description: "Flip 3D: siguiente ventana"
        onPressed: switcher.step("flip", 1)
    }

    CustomShortcut {
        name: "aeroFlipPrev"
        description: "Flip 3D: ventana anterior"
        onPressed: switcher.step("flip", -1)
    }

    CustomShortcut {
        name: "aeroTab"
        description: "Alt+Tab: siguiente ventana"
        onPressed: switcher.step("grid", 1)
    }

    CustomShortcut {
        name: "aeroTabPrev"
        description: "Alt+Tab: ventana anterior"
        onPressed: switcher.step("grid", -1)
    }

    CustomShortcut {
        name: "aeroCommit"
        description: "Elegir la ventana seleccionada al soltar la tecla"
        onPressed: switcher.commit()
        onReleased: switcher.commit()
    }

    CustomShortcut {
        name: "aeroEmoji"
        description: "Panel de emojis"
        onPressed: emojis.toggle()
    }

    CustomShortcut {
        name: "aeroDesktop"
        description: "Mostrar u ocultar el escritorio"
        onPressed: root.desktop()
    }

    CustomShortcut {
        name: "aeroMinimize"
        description: "Minimizar la ventana activa"
        onPressed: root.minimize(root.focused())
    }

    CustomShortcut {
        name: "aeroRestore"
        description: "Restaurar la última ventana minimizada"
        onPressed: root.restoreLast()
    }
    // qmllint enable unresolved-type

    IpcHandler {
        function flip(): void {
            switcher.step("flip", 1, true);
        }

        function tab(): void {
            switcher.step("grid", 1, true);
        }

        function commit(): void {
            switcher.commit(true);
        }

        function cancel(): void {
            switcher.cancel();
        }

        function minimize(): void {
            root.minimize(root.focused());
        }

        function restore(): void {
            root.restoreLast();
        }

        function desktop(): void {
            root.desktop();
        }

        function saver(name: string): void {
            saver.start(name);
        }

        function welcome(): void {
            welcome.start();
        }

        function emojis(): void {
            emojis.toggle();
        }

        function minimized(): string {
            return Hypr.toplevels.values.filter(t => root.isMinimized(t)).map(t => t.title).join("\n");
        }

        target: "aero"
    }
}
