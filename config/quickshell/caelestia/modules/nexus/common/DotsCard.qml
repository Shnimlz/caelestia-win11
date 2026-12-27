pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Actualizaciones de estos dots en Linux Update
ColumnLayout {
    id: root

    readonly property var steps: ({ descarga: L10n.t("Descargando…"), comprueba: L10n.t("Comprobando que llegó entera…"), instala: L10n.t("Guardando una copia e instalando…"), reinicia: L10n.t("Reiniciando el shell…") })
    readonly property string changed: Dots.local.cambiados.map(f => f.split("/").pop()).slice(0, 6).join(", ") + (Dots.local.cambiados.length > 6 ? "…" : "")

    spacing: 4

    InfoBar {
        visible: Dots.step === "hecho"
        severity: "success"
        title: L10n.t("Los dots se actualizaron a la versión %1").arg(Dots.progress?.version ?? "")
        action: L10n.t("Entendido")
        onClicked: Dots.dismiss()
    }
    InfoBar {
        visible: Dots.step === "vuelto"
        severity: "warning"
        title: L10n.t("La versión %1 no arrancaba, así que se volvió a la anterior").arg(Dots.progress?.version ?? "")
        message: L10n.t("Tu configuración está como antes. La copia de seguridad sigue en ~/.local/share/caelestia-respaldos.")
        action: L10n.t("Entendido")
        onClicked: Dots.dismiss()
    }
    InfoBar {
        visible: Dots.step === "error"
        severity: "error"
        title: L10n.t("No se actualizaron los dots")
        message: Dots.progress?.mensaje === "descarga" ? L10n.t("No se pudo descargar. Revisa tu conexión.") : Dots.progress?.mensaje === "suma" ? L10n.t("Lo descargado no coincide con lo publicado, así que no se instaló nada.") : Dots.progress?.mensaje ?? ""
        action: L10n.t("Entendido")
        onClicked: Dots.dismiss()
    }

    Expander {
        id: card

        icon: "palette"
        label: L10n.t("Dots de Windows 11")
        subtext: Dots.running ? root.steps[Dots.step] ?? "" : Dots.checking ? L10n.t("Buscando…") : Dots.available ? L10n.t("Versión %1 disponible").arg(Dots.remote.version) : Dots.known ? L10n.t("Tienes la última versión") : Dots.remote?.error === "sin-publicaciones" ? L10n.t("Todavía no hay ninguna versión publicada") : Dots.remote?.error ? L10n.t("No se pudo comprobar") : L10n.t("Versión %1").arg(Dots.local.version || L10n.t("desconocida"))
        open: Dots.available
        trailing: [
            LoadingIndicator {
                visible: Dots.running || Dots.checking
                implicitSize: 18
            },
            TextButton {
                visible: !Dots.running
                type: Dots.available ? TextButton.Filled : TextButton.Tonal
                disabled: Dots.checking || Paquetes.running
                text: Dots.available ? L10n.t("Actualizar") : L10n.t("Buscar")
                onClicked: Dots.available ? ask.open = true : Dots.check()
            }
        ]

        InfoRow {
            inner: true
            label: L10n.t("Versión instalada")
            value: [Dots.local.version || "—", Dots.local.commit.slice(0, 7)].filter(x => x).join("  •  ")
        }
        InfoRow {
            inner: true
            visible: Dots.known
            label: L10n.t("Última publicada")
            value: Dots.known ? [Dots.remote.version, Dots.remote.commit.slice(0, 7), new Date(Dots.remote.publicada).toLocaleDateString(L10n.locale, Locale.ShortFormat)].filter(x => x).join("  •  ") : ""
        }
        InfoRow {
            inner: true
            visible: Dots.local.cambiados.length > 0
            label: L10n.n(Dots.local.cambiados.length, "Has cambiado %1 archivo", "Has cambiado %1 archivos")
            subtext: root.changed
            value: ""
        }
        Item {
            Layout.fillWidth: true
            visible: Dots.available && notes.text !== ""
            implicitHeight: notes.implicitHeight + 28

            Text {
                id: notes

                x: 58
                y: 14
                width: parent.width - 76
                text: Dots.known ? Dots.remote.notas : ""
                textFormat: Text.MarkdownText
                color: Fluent.text
                linkColor: Fluent.accent
                font: Fluent.font(13)
                wrapMode: Text.Wrap
                onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
            }
        }
        Card {
            inner: true
            label: L10n.t("Repositorio")
            subtext: `github.com/${Dots.local.repo}`

            TextButton {
                type: TextButton.Tonal
                text: L10n.t("Abrir")
                onClicked: Quickshell.execDetached(["xdg-open", Dots.known ? Dots.remote.pagina : `https://github.com/${Dots.local.repo}`])
            }
        }
    }

    ContentDialog {
        id: ask

        title: L10n.t("¿Actualizar los dots a la versión %1?").arg(Dots.remote?.version ?? "")
        message: (Dots.local.cambiados.length ? L10n.n(Dots.local.cambiados.length, "Has cambiado %1 archivo, que se sustituirá: ", "Has cambiado %1 archivos, que se sustituirán: ") + root.changed + ".\n\n" : "") + L10n.t("Antes se guarda una copia. El shell se reinicia y, si la versión nueva no arranca, vuelve sola a la de ahora. Tus atajos y ajustes no se tocan.")
        acceptLabel: L10n.t("Actualizar")
        cancelLabel: L10n.t("Cancelar")
        onAccepted: Dots.install()
    }
}
