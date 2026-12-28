import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.services
import qs.components.misc
import qs.modules.nexus
import qs.modules.taskmgr

// Atajos y órdenes de las piezas de Windows que no dependen de un plugin
Scope {
    AuthDialog {}

    // qmllint disable unresolved-type
    CustomShortcut {
        name: "winMenu"
        description: "Menú de vínculos rápidos (Win+X)"
        onPressed: QuickLink.toggle()
    }

    CustomShortcut {
        name: "winRun"
        description: "Ejecutar (Win+R)"
        onPressed: RunDialog.toggle()
    }

    CustomShortcut {
        name: "taskManager"
        description: "Administrador de tareas (Ctrl+Mayús+Esc)"
        onPressed: TaskManager.toggle()
    }

    CustomShortcut {
        name: "quickSettings"
        description: "Configuración rápida (Win+A)"
        onPressed: QuickSettings.toggle()
    }

    CustomShortcut {
        name: "winSettings"
        description: "Configuración (Win+I)"
        onPressed: WindowFactory.create(null, {}, "")
    }

    CustomShortcut {
        name: "winSnip"
        description: "Recortes (Win+Mayús+S)"
        onPressed: Quickshell.execDetached(["caelestia", "screenshot", "region", "-e"])
    }

    CustomShortcut {
        name: "winExplorer"
        description: "Explorador de archivos (Win+E)"
        onPressed: Quickshell.execDetached([...GlobalConfig.general.apps.explorer])
    }
    // qmllint enable unresolved-type

    IpcHandler {
        function menu(): void {
            QuickLink.toggle();
        }

        function run(): void {
            RunDialog.toggle();
        }

        function quickSettings(): void {
            QuickSettings.toggle();
        }

        function exe(path: string): void {
            ExeDialog.show(path);
        }

        function exeEspera(name: string): void {
            ExeDialog.waiting(name);
        }

        function exeFin(name: string, code: string, added: string): void {
            ExeDialog.ended(name, code, added);
        }

        function exeFallo(name: string, why: string): void {
            WindowFactory.create(null, {}, "apps/apps.windows");
        }

        function elegir(path: string): void {
            FilePicker.show(path);
        }

        function elegirCancela(id: string): void {
            FilePicker.cancel(id);
        }

        function taskManager(page: string): void {
            TaskManager.show(page);
        }

        target: "win11"
    }
}
