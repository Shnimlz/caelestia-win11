pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Las aplicaciones que completan estos dots, para instalarlas todas o las que quieras
PageBase {
    id: root

    readonly property var about: ({
            arke: { name: "Arke", icon: "folder", text: L10n.t("Explorador de archivos rápido, con pestañas y vista previa. Para Linux solo publica versiones de prueba.") },
            helium: { name: "Helium", icon: "public", text: L10n.t("Navegador basado en Chromium, sin los servicios de Google y con bloqueador de anuncios. Abre las extensiones de Chrome.") },
            artcraft: { name: "ArtCraft Launcher", icon: "brush", text: L10n.t("Instala programas libres de oficina y edición: documentos, hojas de cálculo, presentaciones, fotos, vídeo y sonido.") },
            waywallen: { name: "Waywallen", icon: "wallpaper", text: L10n.t("Fondos animados y vídeos. Para usar los de Wallpaper Engine hace falta tenerlo comprado y descargado en Steam; no hay que abrirlo.") }
        })
    readonly property var missing: Recomendadas.list.filter(a => !a.instalada && !a.error)
    property var off: ({}) // las que no se quieren
    readonly property var wanted: missing.filter(a => !off[a.id])

    title: L10n.t("Aplicaciones recomendadas")
    Component.onCompleted: {
        if (!Recomendadas.running)
            Recomendadas.check();
    }

    ContentDialog {
        id: remove

        property var app: ({})

        title: L10n.t("¿Quitar %1?").arg(root.about[app.id]?.name ?? "")
        message: L10n.t("El programa va a la papelera. Sus datos y ajustes se quedan, por si vuelves a instalarlo.")
        acceptLabel: L10n.t("Quitar")
        accentCancel: true
        onAccepted: Recomendadas.remove(app.id)
    }

    PageColumn {
        page: root

        StyledText {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            text: L10n.t("Se descargan de la página oficial de cada proyecto y se instalan solo para tu usuario, sin contraseña. Son de otros autores: estos dots no las modifican.")
            color: Fluent.text2
            wrapMode: Text.WordWrap
        }

        Card {
            visible: root.missing.length > 0 || Recomendadas.running
            icon: "download"
            label: Recomendadas.running ? L10n.t("Instalando…") : L10n.n(root.wanted.length, "%1 aplicación elegida", "%1 aplicaciones elegidas")
            subtext: Recomendadas.running ? L10n.t("Puedes cerrar esta ventana") : L10n.t("Descarga: %1").arg(Medidas.bytes(root.wanted.reduce((a, x) => a + x.size, 0)))

            LoadingIndicator {
                visible: Recomendadas.running
                implicitSize: 20
            }
            TextButton {
                visible: !Recomendadas.running
                disabled: root.wanted.length === 0
                text: L10n.t("Instalar")
                onClicked: Recomendadas.install(root.wanted.map(a => a.id))
            }
        }
        InfoBar {
            visible: Recomendadas.busy && Recomendadas.list.length === 0
            title: L10n.t("Buscando…")
        }

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: Recomendadas.list
            }

            Card {
                id: app

                required property var modelData
                readonly property var info: root.about[modelData.id]
                readonly property var step: Recomendadas.steps[modelData.id] ?? null
                readonly property bool working: Recomendadas.running && !!step && !["hecho", "error"].includes(step.paso)
                readonly property bool update: modelData.instalada && modelData.nueva !== "" && !modelData.alDia

                icon: info.icon
                label: info.name
                subtext: working ? step.paso === "descarga" ? L10n.t("Descargando: %1 de %2").arg(Medidas.bytes(step.van)).arg(Medidas.bytes(step.size)) : step.paso === "instala" ? L10n.t("Instalando…") : L10n.t("En espera…") : step?.paso === "error" ? L10n.t("No se pudo instalar: %1").arg(step.error) : modelData.error && !modelData.instalada ? L10n.t("No se pudo consultar. Revisa tu conexión.") : info.text
                subtextColor: step?.paso === "error" ? Fluent.critical : Fluent.text2

                StyledProgressBar {
                    Layout.preferredWidth: 120
                    visible: app.working
                    implicitHeight: 4
                    value: (app.step?.pct ?? 0) / 100
                }
                StyledText {
                    visible: !app.working && app.modelData.instalada && !app.update
                    text: L10n.t("Instalada")
                    color: Fluent.success
                }
                TextButton {
                    visible: !app.working && app.update
                    disabled: Recomendadas.running
                    text: L10n.t("Actualizar")
                    onClicked: Recomendadas.install([app.modelData.id])
                }
                TextButton {
                    visible: !app.working && app.modelData.instalada
                    type: TextButton.Tonal
                    disabled: Recomendadas.running
                    text: L10n.t("Quitar")
                    onClicked: {
                        remove.app = app.modelData;
                        remove.open = true;
                    }
                }
                StyledSwitch {
                    visible: !app.modelData.instalada && !app.working && !app.modelData.error
                    checked: !root.off[app.modelData.id]
                    onToggled: root.off = Object.assign({}, root.off, { [app.modelData.id]: !checked })
                }
            }
        }

        NavRow {
            Layout.topMargin: 16
            icon: "open_in_new"
            text: L10n.t("Aplicaciones predeterminadas")
            subtext: L10n.t("Elige cuáles abren tus archivos")
            onClicked: root.nState.open("apps/apps.predeterminadas")
        }
    }
}
