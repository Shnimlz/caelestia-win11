pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config

// Lo que necesita contraseña o confirmación se hace a la vista, en tu terminal
Singleton {
    function run(command: string, title = "Configuración"): void {
        const script = `printf '\\033[1m%s\\033[0m\\n\\n' "$1"; ${command}; printf '\\nPulsa Intro para cerrar… '; read -r _`;
        Quickshell.execDetached([...GlobalConfig.general.apps.terminal, "-e", "bash", "-c", script, "_", title]);
    }
}
