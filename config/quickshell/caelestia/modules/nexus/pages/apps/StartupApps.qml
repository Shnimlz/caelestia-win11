pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Inicio de sesión")

    Datos {
        id: data

        cmd: "arranque"
    }

    // Para apagar una entrada del sistema se copia a tu carpeta con Hidden=true, como hacen los escritorios
    Process {
        id: write

        onExited: data.reload()
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: data.value !== null && !data.value.activo
            severity: "warning"
            title: L10n.t("Tu sesión no ejecuta esta lista")
            message: L10n.t("Hyprland no abre los programas de «autostart» por su cuenta. Lo que se abre al entrar está en ~/.config/caelestia/hypr-user.lua, con hl.on(\"hyprland.start\", …).")
        }

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Programas que piden abrirse al iniciar sesión.")
            color: Fluent.text2
        }

        Repeater {
            model: (data.value?.lista ?? []).filter(e => !e.solo || e.solo.includes("Hyprland"))

            ToggleRow {
                required property var modelData

                image: Quickshell.iconPath(modelData.icon || "application-x-executable", "application-x-executable")
                text: modelData.name || modelData.id
                subtext: modelData.exec
                checked: modelData.on
                onToggled: {
                    write.command = ["sh", "-c", 'd="${XDG_CONFIG_HOME:-$HOME/.config}/autostart"; mkdir -p "$d"; f="$d/$2"; [ -e "$f" ] || cp "$1" "$f"; sed -i "/^Hidden=/d" "$f"; [ "$3" = off ] && sed -i "/^\\[Desktop Entry\\]/a Hidden=true" "$f"; true', "_", modelData.file, modelData.id, checked ? "on" : "off"];
                    write.running = true;
                }
            }
        }
    }
}
