pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.utils

Singleton {
    id: root

    property var apps: []
    property bool loaded: false

    function isPinned(appId: string): bool {
        if (!appId)
            return false;
        const list = root.apps ?? [];
        return list.includes(appId) || Strings.testRegexList(list, appId);
    }

    function indexOf(appId: string): int {
        if (!appId)
            return -1;
        const list = root.apps ?? [];
        const exact = list.indexOf(appId);
        if (exact >= 0)
            return exact;
        for (let i = 0; i < list.length; i++) {
            if (Strings.testRegexList([list[i]], appId))
                return i;
        }
        return -1;
    }

    function save(): void {
        const clean = (root.apps ?? []).map(x => String(x)).filter(x => x.length > 0);
        storage.setText(JSON.stringify(clean, null, 2) + "\n");
    }

    function pin(appId: string): void {
        if (!appId || isPinned(appId))
            return;
        root.apps = [...(root.apps ?? []), appId];
        save();
    }

    function unpin(appId: string): void {
        if (!appId)
            return;
        const list = [...(root.apps ?? [])];
        const idx = indexOf(appId);
        if (idx < 0)
            return;
        list.splice(idx, 1);
        root.apps = list;
        save();
    }

    function toggle(appId: string): void {
        if (!appId)
            return;
        if (isPinned(appId))
            unpin(appId);
        else
            pin(appId);
    }

    function move(appId: string, delta: int): void {
        if (!appId)
            return;
        const list = [...(root.apps ?? [])];
        const idx = indexOf(appId);
        if (idx < 0)
            return;
        const newIdx = Math.max(0, Math.min(list.length - 1, idx + delta));
        if (newIdx === idx)
            return;
        const moved = list.splice(idx, 1)[0];
        list.splice(newIdx, 0, moved);
        root.apps = list;
        save();
    }

    function moveToStart(appId: string): void {
        if (!appId)
            return;
        const list = [...(root.apps ?? [])];
        const idx = indexOf(appId);
        if (idx <= 0)
            return;
        const moved = list.splice(idx, 1)[0];
        list.unshift(moved);
        root.apps = list;
        save();
    }

    FileView {
        id: storage

        printErrors: false
        watchChanges: true
        path: `${Paths.config}/taskbar-pins.json`

        onFileChanged: reload()

        onLoaded: {
            try {
                const parsed = JSON.parse(text());
                if (Array.isArray(parsed)) {
                    const clean = parsed.map(x => String(x)).filter(x => x.length > 0);
                    if (JSON.stringify(clean) !== JSON.stringify(root.apps))
                        root.apps = clean;
                }
            } catch (e) {
                if (!root.loaded)
                    root.apps = [...(GlobalConfig.launcher.favouriteApps ?? [])];
            }
            root.loaded = true;
        }

        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound) {
                const initial = [...(GlobalConfig.launcher.favouriteApps ?? [])];
                root.apps = initial;
                root.loaded = true;
                Qt.callLater(() => root.save());
            }
        }
    }
}
