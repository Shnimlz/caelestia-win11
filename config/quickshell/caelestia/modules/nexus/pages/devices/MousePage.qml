import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.fluent

PageBase {
    id: root

    property var names: []
    readonly property var m: HyprSettings.get("mouse", {})

    function put(patch: var): void {
        HyprSettings.set("mouse", Object.assign({ sensitivity: 0, accel: false, natural: false, left: false, scroll: 1 }, m, patch, { devices: names }));
    }

    title: L10n.t("Mouse")

    // Los ajustes por dispositivo de Hyprland ganan al general, así que se aplican también a cada ratón
    Process {
        running: true
        command: ["sh", "-c", "hyprctl devices -j | jq -c '[.mice[].name]'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.names = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    Datos {
        id: mice

        script: "modules/nexus/raton.py"
        cmd: "lista"
    }

    PageColumn {
        page: root

        Repeater {
            model: mice.value ?? []

            InfoRow {
                required property var modelData

                icon: "mouse"
                label: modelData.nombre
                value: modelData.id
            }
        }

        ChoiceRow {
            icon: "mouse"
            label: L10n.t("Botón principal del mouse")
            options: [{ text: L10n.t("Izquierdo"), value: false }, { text: L10n.t("Derecho"), value: true }]
            current: root.m.left ?? false
            onChosen: v => root.put({ left: v })
        }

        SliderRow {
            id: speed

            property real pending: ((root.m.sensitivity ?? 0) + 1) / 2

            icon: "speed"
            label: L10n.t("Velocidad del puntero de mouse")
            valueLabel: Math.round(value * 20)
            wheelStep: 0.05
            value: pending
            onMoved: v => {
                pending = v;
                apply.restart();
            }

            Timer {
                id: apply

                interval: 150
                onTriggered: root.put({ sensitivity: Math.round((speed.pending * 2 - 1) * 20) / 20 })
            }
        }

        ToggleRow {
            icon: "acute"
            text: L10n.t("Mejorar la precisión del puntero")
            subtext: L10n.t("Aceleración del mouse. Para juegos suele ser mejor apagada.")
            checked: root.m.accel ?? false
            onToggled: root.put({ accel: checked })
        }

        SectionHeader {
            text: L10n.t("Botones")
        }

        InputActions {
            Layout.fillWidth: true
            mouse: true
        }

        MouseMemory {
            Layout.fillWidth: true
            visible: mouseId !== ""
            mouseId: (mice.value ?? []).find(m => m.memoria)?.id ?? ""
        }

        SectionHeader {
            text: L10n.t("Desplazamiento")
        }

        ChoiceRow {
            icon: "swipe_vertical"
            label: L10n.t("Dirección de desplazamiento")
            options: [{ text: L10n.t("La rueda hacia abajo baja la página"), value: false }, { text: L10n.t("La rueda hacia abajo sube la página"), value: true }]
            current: root.m.natural ?? false
            onChosen: v => root.put({ natural: v })
        }
        StepperRow {
            icon: "unfold_more"
            label: L10n.t("Velocidad de la rueda")
            subtext: L10n.t("Multiplica cuánto avanza cada giro")
            from: 0.1
            to: 5
            stepSize: 0.1
            value: root.m.scroll ?? 1
            onMoved: v => root.put({ scroll: v })
        }

        SectionHeader {
            text: L10n.t("Relacionado")
        }

        NavRow {
            icon: "arrow_selector_tool"
            text: L10n.t("Puntero del mouse")
            subtext: L10n.t("Tamaño y estilo")
            onClicked: root.nState.open("accessibility/acc.puntero")
        }
    }
}
