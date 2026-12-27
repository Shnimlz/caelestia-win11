import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Estado de la ventana de Configuración: sección, subpáginas abiertas e historial de la flecha Atrás.
// Las subpáginas se nombran con una clave de `PageRegistry.subs`.
QtObject {
    id: root

    property ShellScreen screen
    property bool isWindow
    property bool animatingContainer
    property int currentPageIdx
    property list<var> subPageIdxStack
    property bool searchOpen

    property var past: []
    readonly property bool canGoBack: past.length > 0
    property int lastIdx
    property bool jumping

    property string selectedWallpaperCategory
    property string selectedPluginDir
    property BluetoothDevice selectedBtDevice
    property DesktopEntry selectedApp
    property int editingVpnIndex: -1
    property string selectedNetworkSsid
    property string selectedEthernetInterface
    property bool networkDetailsFromSaved

    signal close
    signal subPageOpened(key: var)
    signal subPageClosed
    signal navigated // la sección o toda la pila ha cambiado

    function openSubPage(key: var): void {
        past = [...past, { idx: currentPageIdx, stack: [...subPageIdxStack] }];
        subPageIdxStack.push(key);
        subPageOpened(key);
    }

    function closeSubPage(): void {
        if (subPageIdxStack.length === 0)
            return;
        subPageClosed();
        subPageIdxStack.pop();
        const last = past[past.length - 1];
        if (last && last.idx === currentPageIdx && last.stack.length === subPageIdxStack.length)
            past = past.slice(0, -1);
    }

    // Va directamente a una sección con sus subpáginas (búsqueda, Inicio, IPC)
    function jump(idx: int, stack: var, remember = true): void {
        if (remember)
            past = [...past, { idx: currentPageIdx, stack: [...subPageIdxStack] }];
        jumping = true;
        subPageIdxStack = stack;
        currentPageIdx = idx;
        jumping = false;
        lastIdx = idx;
        navigated();
    }

    function open(id: string): void {
        const r = PageRegistry.resolve(id);
        if (r)
            jump(r.idx, r.stack);
    }

    // Sube a una de las migas del título
    function closeTo(depth: int): void {
        if (depth === subPageIdxStack.length - 1)
            closeSubPage();
        else if (depth < subPageIdxStack.length)
            jump(currentPageIdx, [...subPageIdxStack].slice(0, depth));
    }

    function back(): void {
        const prev = past[past.length - 1];
        if (!prev)
            return;
        if (prev.idx === currentPageIdx && prev.stack.length === subPageIdxStack.length - 1) {
            closeSubPage();
            return;
        }
        past = past.slice(0, -1);
        jump(prev.idx, prev.stack, false);
    }

    onCurrentPageIdxChanged: {
        if (jumping)
            return;
        past = [...past, { idx: lastIdx, stack: [...subPageIdxStack] }];
        lastIdx = currentPageIdx;
        subPageIdxStack = [];
        navigated();
    }
}
