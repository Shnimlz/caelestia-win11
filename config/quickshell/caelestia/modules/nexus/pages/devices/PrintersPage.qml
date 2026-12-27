pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent
import qs.modules.taskmgr

PageBase {
    id: root

    readonly property var info: data.value ?? ({ cups: true, instalado: true, lista: [] })
    property string problem

    function state(p: var): string {
        const s = { idle: L10n.t("Lista"), printing: L10n.t("Imprimiendo"), disabled: L10n.t("En pausa") }[p.estado] ?? p.estado;
        const why = /offline|connecting/.test(p.motivo) ? L10n.t("sin conexión") : /media-empty|media-needed/.test(p.motivo) ? L10n.t("falta papel") : /toner|marker-supply/.test(p.motivo) ? L10n.t("queda poca tinta") : /jam/.test(p.motivo) ? L10n.t("papel atascado") : "";
        return [s, why, p.id === info.defecto ? L10n.t("predeterminada") : "", p.cola.length ? L10n.n(p.cola.length, "%1 documento en cola", "%1 documentos en cola") : ""].filter(x => x).join("  •  ");
    }

    title: L10n.t("Impresoras y escáneres")

    Datos {
        id: data

        script: "modules/nexus/equipo.py"
        cmd: "impresoras"
    }
    Datos {
        id: near

        script: "modules/nexus/equipo.py"
        cmd: "cerca"
    }
    Timer {
        interval: 5000
        repeat: true
        running: root.visible && !act.running
        onTriggered: data.reload()
    }

    // CUPS acepta la orden si estás en su grupo de administradores; si no, se repite con polkit
    Process {
        id: act

        property var retry: null

        function go(...cmd): void {
            root.problem = "";
            retry = cmd;
            exec(cmd);
        }

        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            const again = retry;
            retry = null;
            if (code !== 0 && again && again[0] !== "pkexec")
                return Qt.callLater(() => {
                    exec(["pkexec", ...again]);
                });
            if (code !== 0 && code !== 126 && code !== 127)
                root.problem = errors.text.trim() || L10n.t("No se pudo completar la operación.");
            data.reload();
        }
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: data.value !== null && !root.info.cups
            severity: "warning"
            title: root.info.instalado ? L10n.t("El servicio de impresión está apagado") : L10n.t("Falta el servicio de impresión (CUPS)")
            message: root.info.instalado ? L10n.t("Enciéndelo para ver y usar impresoras.") : L10n.t("Instala el paquete cups para usar impresoras.")
            action: root.info.instalado ? L10n.t("Encender") : ""
            onClicked: act.go("pkexec", "systemctl", "enable", "--now", "cups.socket")
        }
        InfoBar {
            Layout.bottomMargin: 8
            visible: root.problem !== ""
            severity: "error"
            title: L10n.t("No se pudo")
            message: root.problem
        }

        Card {
            icon: "add"
            label: L10n.t("Agregar una impresora o un escáner")
            subtext: near.busy ? L10n.t("Buscando en tu red…") : (near.value ?? []).length ? L10n.n(near.value.length, "Se encontró %1", "Se encontraron %1") : L10n.t("No se encontró ninguna. Comprueba que esté encendida y en la misma red.")

            LoadingIndicator {
                visible: near.busy
                implicitSize: 18
            }
            TextButton {
                text: L10n.t("Buscar de nuevo")
                type: TextButton.Tonal
                disabled: near.busy || !root.info.cups
                onClicked: near.reload()
            }
            TextButton {
                text: L10n.t("Agregar manualmente")
                type: TextButton.Tonal
                disabled: !root.info.cups
                onClicked: manual.open = true
            }
        }

        Repeater {
            model: near.busy ? [] : near.value ?? []

            Card {
                id: found

                required property var modelData

                icon: "print"
                label: modelData.modelo || modelData.nombre
                subtext: modelData.nombre

                TextButton {
                    text: L10n.t("Agregar dispositivo")
                    disabled: act.running
                    onClicked: act.go("lpadmin", "-p", found.modelData.nombre.replace(/[^\w-]+/g, "_").slice(0, 60), "-D", found.modelData.modelo || found.modelData.nombre, "-E", "-v", found.modelData.uri, "-m", "everywhere")
                }
            }
        }

        SectionHeader {
            text: L10n.t("Impresoras")
        }

        StyledText {
            visible: data.value !== null && root.info.lista.length === 0
            text: L10n.t("No hay impresoras instaladas")
            color: Fluent.text2
        }

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: root.info.lista
            }

            Expander {
                id: printer

                required property var modelData
                readonly property var p: modelData

                icon: "print"
                label: p.nombre
                subtext: root.state(p)

                Card {
                    inner: true
                    label: L10n.t("Acciones")

                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Predeterminada")
                        disabled: printer.p.id === root.info.defecto
                        onClicked: act.go("lpoptions", "-d", printer.p.id)
                    }
                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Página de prueba")
                        onClicked: act.go("lp", "-d", printer.p.id, "/usr/share/cups/data/testprint")
                    }
                    TextButton {
                        type: TextButton.Tonal
                        text: printer.p.estado === "disabled" ? L10n.t("Reanudar") : L10n.t("Pausar")
                        onClicked: act.go(printer.p.estado === "disabled" ? "cupsenable" : "cupsdisable", printer.p.id)
                    }
                    TextButton {
                        type: TextButton.Tonal
                        text: L10n.t("Quitar")
                        onClicked: {
                            remove.target = printer.p;
                            remove.open = true;
                        }
                    }
                }

                Repeater {
                    model: printer.p.cola

                    Card {
                        id: job

                        required property var modelData

                        inner: true
                        label: L10n.t("Documento %1").arg(modelData.id.split("-").pop())
                        subtext: `${modelData.de}, ${Medidor.bytes(modelData.bytes)}`

                        TextButton {
                            type: TextButton.Tonal
                            text: L10n.t("Cancelar")
                            onClicked: act.go("cancel", job.modelData.id)
                        }
                    }
                }

                InfoRow {
                    inner: true
                    label: L10n.t("Conexión")
                    value: printer.p.uri
                }
                InfoRow {
                    inner: true
                    visible: printer.p.lugar !== ""
                    label: L10n.t("Ubicación")
                    value: printer.p.lugar
                }
            }
        }

        SectionHeader {
            text: L10n.t("Opciones relacionadas")
        }
        RowButton {
            icon: "tune"
            text: L10n.t("Administración avanzada (CUPS)")
            subtext: "http://localhost:631"
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", "http://localhost:631/admin"])
        }
    }

    ContentDialog {
        id: remove

        property var target: null

        title: L10n.t("¿Quitar %1?").arg(target?.nombre ?? "")
        message: L10n.t("Se cancelan los documentos que tenga en cola.")
        acceptLabel: L10n.t("Quitar")
        cancelLabel: L10n.t("Cancelar")
        accentCancel: true
        onAccepted: act.go("lpadmin", "-x", target.id)
    }

    ContentDialog {
        id: manual

        property string address

        title: L10n.t("Agregar una impresora por su dirección")
        message: L10n.t("Escribe la dirección IP o el nombre de la impresora. Tiene que admitir IPP, como casi todas desde 2012.")
        acceptLabel: L10n.t("Agregar")
        cancelLabel: L10n.t("Cancelar")
        acceptAllowed: /^[\w.:-]+(\/[\w./-]*)?$/.test(address.replace(/^ipps?:\/\//, ""))
        onAccepted: {
            const host = address.replace(/^ipps?:\/\//, "");
            act.go("lpadmin", "-p", `Impresora_${host.replace(/[^\w]+/g, "_").slice(0, 40)}`, "-E", "-v", `ipp://${host.includes("/") ? host : `${host}/ipp/print`}`, "-m", "everywhere");
        }
        content: StyledTextField {
            placeholderText: "192.168.1.40"
            onTextEdited: manual.address = text.trim()
        }
    }
}
