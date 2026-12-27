pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// DPI y hercios que el mouse guarda dentro (raton.py). La contraseña se pide una vez y vale mientras se vea la página.
ColumnLayout {
    id: root

    property string mouseId
    property var info: null
    property int profile
    property var draft: null // lo que se está cambiando
    property string failure
    property bool busy
    // Cuántos DPI vale cada paso del sensor.
    // shortcut: 45 es lo de la mayoría de modelos Holtek; si alguno marca otra cosa, añadir aquí su id
    readonly property real scale: ({ "04d9:fc5c": 85 })[mouseId] ?? 45
    readonly property var stored: info?.perfiles[profile] ?? null
    readonly property bool dirty: JSON.stringify(draft) !== JSON.stringify(stored)

    function dpi(code: int): int {
        return Math.round(code * scale / 50) * 50;
    }

    function send(o: var): void {
        busy = true;
        failure = "";
        server.write(JSON.stringify(o) + "\n");
    }

    function change(f: var): void {
        const d = JSON.parse(JSON.stringify(draft));
        f(d);
        draft = d;
    }

    onStoredChanged: draft = stored
    spacing: 4

    Process {
        id: server

        command: ["pkexec", "--disable-internal-agent", Quickshell.shellPath("modules/nexus/raton.py")]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const r = JSON.parse(line);
                root.busy = false;
                if (r.ok) {
                    const first = root.info === null;
                    root.info = r.datos;
                    if (first)
                        root.profile = r.datos.perfil;
                } else
                    root.failure = ({
                            "incompatible": L10n.t("Este mouse no guarda sus ajustes de la forma esperada, así que no se escribirá nada en él."),
                            "no-confirmado": L10n.t("El mouse no aceptó el cambio y se dejó como estaba."),
                            "no-hay": L10n.t("El mouse ya no está conectado.")
                        })[r.error] ?? r.error;
            }
        }
        onStarted: root.send({ que: "leer" })
        onExited: {
            root.busy = false;
            root.info = null;
        }
    }

    Card {
        visible: root.info === null
        icon: "tune"
        label: L10n.t("DPI y frecuencia guardados en el mouse")
        subtext: root.failure || L10n.t("Leerlos y cambiarlos pide la contraseña. El protocolo no es oficial: se comprueba cada valor antes y después de escribir.")
        subtextColor: root.failure ? Fluent.critical : Fluent.text2

        LoadingIndicator {
            visible: server.running
            implicitSize: 18
        }
        TextButton {
            visible: !server.running
            type: TextButton.Tonal
            text: L10n.t("Continuar")
            onClicked: server.running = true
        }
    }

    Expander {
        visible: root.info !== null
        icon: "tune"
        label: L10n.t("DPI y frecuencia guardados en el mouse")
        subtext: root.failure || L10n.t("Los DPI son aproximados: el mouse guarda pasos del sensor")
        open: true

        ChoiceRow {
            inner: true
            label: L10n.t("Perfil")
            subtext: root.profile === root.info?.perfil ? L10n.t("Es el que está usando el mouse") : ""
            options: [0, 1, 2, 3, 4].map(i => ({ text: String(i + 1), value: i }))
            current: root.profile
            onChosen: v => root.profile = v
        }
        ChoiceRow {
            inner: true
            label: L10n.t("Frecuencia de sondeo")
            subtext: L10n.t("Cuántas veces por segundo avisa de su posición")
            options: [125, 250, 500, 1000].map(v => ({ text: `${v} Hz`, value: v }))
            current: root.draft?.hz
            onChosen: v => root.change(d => d.hz = v)
        }

        Repeater {
            model: 5

            StepperRow {
                id: stage

                required property int index
                readonly property var s: root.draft?.etapas[index] ?? [0, 1]

                inner: true
                label: L10n.t("Nivel %1").arg(index + 1)
                subtext: root.draft?.activa === index ? L10n.t("Nivel activo") : ""
                from: root.dpi(1)
                to: root.dpi(255)
                stepSize: 50
                value: root.dpi(s[1])
                onMoved: v => root.change(d => d.etapas[index][1] = Math.max(1, Math.round(v / root.scale)))

                StyledSwitch {
                    parent: stage.trailing
                    checked: stage.s[0] === 1
                    disabled: root.draft?.activa === stage.index
                    onToggled: root.change(d => d.etapas[stage.index][0] = checked ? 1 : 0)
                }
            }
        }

        Card {
            inner: true
            label: root.busy ? L10n.t("Hablando con el mouse…") : ""

            TextButton {
                type: TextButton.Tonal
                disabled: root.busy || !root.dirty
                text: L10n.t("Descartar")
                onClicked: root.draft = root.stored
            }
            TextButton {
                disabled: root.busy || !root.dirty
                text: L10n.t("Guardar en el mouse")
                onClicked: root.send({ que: "poner", perfil: root.profile, activa: root.draft.activa, hz: root.draft.hz, etapas: root.draft.etapas })
            }
        }
    }
}
