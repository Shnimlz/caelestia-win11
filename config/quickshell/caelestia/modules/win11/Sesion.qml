pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import Caelestia.Services
import qs.services

// Bloquear, suspender, apagar… con las mismas órdenes que el menú de sesión de Caelestia
Singleton {
    id: root

    function run(command: var): void {
        if (!SessionManager.exec(command))
            Quickshell.execDetached([...command]);
    }

    function lock(): void {
        run(["loginctl", "lock-session"]);
    }

    readonly property var entries: [
        { text: L10n.t("&Cerrar sesión"), icon: "logout", run: () => root.run(Config.session.commands.logout) },
        { text: L10n.t("&Suspender"), icon: "bedtime", run: () => root.run(["suspend"]) },
        { text: L10n.t("&Hibernar"), icon: "downloading", run: () => root.run(Config.session.commands.hibernate) },
        { text: L10n.t("&Apagar"), icon: "power_settings_new", run: () => root.run(Config.session.commands.shutdown) },
        { text: L10n.t("&Reiniciar"), icon: "restart_alt", run: () => root.run(Config.session.commands.reboot) }
    ]
}
