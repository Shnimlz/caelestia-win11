pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var repo: Updates.list.filter(u => !u.aur)
    readonly property var aur: Updates.list.filter(u => u.aur)

    title: "Linux Update"

    PageColumn {
        page: root

        Item {
            Layout.fillWidth: true
            Layout.bottomMargin: 20
            implicitHeight: 84

            Image {
                id: badge

                x: 4
                anchors.verticalCenter: parent.verticalCenter
                width: 68
                height: 68
                sourceSize: Qt.size(136, 136)
                source: Qt.resolvedUrl("../icons/updates.svg")

                RotationAnimator on rotation {
                    running: Updates.checking
                    from: 0
                    to: 360
                    duration: 1600
                    loops: Animation.Infinite
                    onStopped: badge.rotation = 0
                }
            }

            Column {
                x: 92
                width: parent.width - x - go.width - 16
                anchors.verticalCenter: parent.verticalCenter

                StyledText {
                    width: parent.width
                    text: Updates.checking ? "Buscando actualizaciones…" : !Updates.checked ? "Todavía no se ha comprobado" : Updates.count > 0 ? "Hay actualizaciones disponibles" : "Está todo actualizado"
                    font: Fluent.font(20, Font.DemiBold)
                    elide: Text.ElideRight
                }
                StyledText {
                    width: parent.width
                    text: Updates.checked ? `Última comprobación: ${Medidas.dateTime(Updates.checkedAt)}` : "Consulta los repositorios de pacman y el AUR"
                    color: Fluent.text2
                    elide: Text.ElideRight
                }
            }

            TextButton {
                id: go

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                disabled: Updates.checking
                text: Updates.count > 0 ? "Instalar todas" : "Buscar actualizaciones"
                onClicked: Updates.count > 0 ? root.install() : Updates.check()
            }
        }

        InfoBar {
            visible: Updates.error !== ""
            severity: "error"
            title: "No se pudo comprobar"
            message: Updates.error
        }
        InfoBar {
            visible: Updates.needsReboot
            severity: "warning"
            title: "Reinicio pendiente"
            message: "El kernel se ha actualizado y sigues usando el anterior. Hasta que reinicies, puede que no carguen algunos dispositivos nuevos."
        }

        Expander {
            visible: root.repo.length > 0
            icon: "deployed_code"
            label: root.repo.length === 1 ? "1 paquete de los repositorios" : `${root.repo.length} paquetes de los repositorios`
            subtext: "Oficiales de Arch y CachyOS"
            open: root.repo.length <= 12

            Repeater {
                model: root.repo

                UpdateRow {}
            }
        }
        Expander {
            visible: root.aur.length > 0
            icon: "group_work"
            label: root.aur.length === 1 ? "1 paquete del AUR" : `${root.aur.length} paquetes del AUR`
            subtext: "Los mantiene la comunidad; revísalos antes de instalar"
            open: root.aur.length <= 12

            Repeater {
                model: root.aur

                UpdateRow {}
            }
        }

        SectionHeader {
            text: "Más opciones"
        }

        Card {
            visible: Updates.count > 0
            icon: "refresh"
            label: "Volver a buscar"

            TextButton {
                type: TextButton.Tonal
                disabled: Updates.checking
                text: "Buscar actualizaciones"
                onClicked: Updates.check()
            }
        }
        NavRow {
            icon: "history"
            text: "Historial de actualizaciones"
            subtext: "Lo que ha instalado, actualizado y quitado pacman"
            onClicked: root.nState.openSubPage("act.historial")
        }
        NavRow {
            icon: "tune"
            text: "Opciones avanzadas"
            subtext: "Servidores, paquetes huérfanos, extensiones y firmware"
            onClicked: root.nState.openSubPage("act.avanzadas")
        }
    }

    function install(): void {
        Terminal.run("if command -v paru >/dev/null; then paru -Syu; elif command -v yay >/dev/null; then yay -Syu; else sudo pacman -Syu; fi", "Linux Update");
    }

    component UpdateRow: Card {
        required property var modelData

        inner: true
        implicitHeight: 46
        label: modelData.name

        StyledText {
            text: `${modelData.old}  →  ${modelData.new}`
            color: Fluent.text2
            font: Fluent.font(12)
        }
    }
}
