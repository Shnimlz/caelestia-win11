import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.State
import qs.services // qmllint disable unused-imports

Scope {
    id: root

    readonly property string sessionId: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR")
    property bool restored

    FileView {
        id: sessionState

        path: root.runtimeDir && root.sessionId ? `${root.runtimeDir}/hypr/${root.sessionId}/caelestia-keep-awake` : ""
        printErrors: false
        atomicWrites: true
        blockWrites: true
        onLoaded: {
            RuntimeState.inhibitIdle = text().trim() === "1";
            root.restored = true;
        }
        onLoadFailed: root.restored = true
    }

    Connections {
        function onInhibitIdleChanged(): void {
            if (RuntimeState.inhibitIdle)
                RuntimeState.inhibitingIdleSince = new Date().getTime();
            if (root.restored && sessionState.path)
                sessionState.setText(RuntimeState.inhibitIdle ? "1\n" : "0\n");
        }

        target: RuntimeState
    }

    IdleInhibitor {
        enabled: RuntimeState.inhibitIdle
        window: PanelWindow {
            implicitWidth: 1
            implicitHeight: 1
            color: "transparent"
            mask: Region {}
        }
    }

    InternalIpc.Handler {
        function isEnabled(): bool {
            return RuntimeState.inhibitIdle;
        }

        function toggle(): void {
            RuntimeState.inhibitIdle = !RuntimeState.inhibitIdle;
        }

        function enable(): void {
            RuntimeState.inhibitIdle = true;
        }

        function disable(): void {
            RuntimeState.inhibitIdle = false;
        }

        target: "idleInhibitor"
    }
}
