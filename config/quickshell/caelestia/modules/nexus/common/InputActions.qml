pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Otra función para un botón del mouse o una tecla. Lo hace Hyprland, así que vale para cualquier marca y no
// escribe nada en el aparato. Los que gestiona el propio mouse por dentro (disparo, DPI) no se ven desde aquí: se
// ceden al equipo en MouseMemory y entonces llegan como F13 a F17.
ColumnLayout {
    id: root

    property bool mouse
    readonly property var keys: HyprSettings.get("keys", {})
    readonly property var internal: ({ // código de tecla → botón
            "code:191": L10n.t("Botón de disparo (junto al clic izquierdo)"),
            "code:192": L10n.t("Botón de subir DPI"),
            "code:193": L10n.t("Botón de bajar DPI"),
            "code:194": L10n.t("Botón de las luces"),
            "code:195": L10n.t("Botón de cambiar de perfil")
        })
    readonly property var mine: Object.keys(keys).filter(k => (k.startsWith("mouse:") || k in internal) === mouse && keys[k])

    readonly property var actions: [
        { text: L10n.t("Copiar"), value: "combo:CTRL|C" },
        { text: L10n.t("Pegar"), value: "combo:CTRL|V" },
        { text: L10n.t("Deshacer"), value: "combo:CTRL|Z" },
        { text: L10n.t("Atrás"), value: "combo:ALT|Left" },
        { text: L10n.t("Adelante"), value: "combo:ALT|Right" },
        { text: L10n.t("Reproducir o pausar"), value: "caelestia:mediaToggle" },
        { text: L10n.t("Canción siguiente"), value: "caelestia:mediaNext" },
        { text: L10n.t("Canción anterior"), value: "caelestia:mediaPrev" },
        { text: L10n.t("Subir el volumen"), value: "caelestia:volumeUp" },
        { text: L10n.t("Bajar el volumen"), value: "caelestia:volumeDown" },
        { text: L10n.t("Silenciar"), value: "caelestia:volumeMute" },
        { text: L10n.t("Recortar la pantalla"), value: "caelestia:winSnip" },
        { text: L10n.t("Minimizar la ventana"), value: "caelestia:aeroMinimize" },
        { text: L10n.t("Mostrar el escritorio"), value: "caelestia:aeroDesktop" },
        { text: L10n.t("Administrador de tareas"), value: "caelestia:taskManager" },
        { text: L10n.t("Nada"), value: "none" },
        { text: L10n.t("Abrir una aplicación…"), value: "ask:app" },
        { text: L10n.t("Otra combinación de teclas…"), value: "ask:combo" }
    ]

    function put(key: string, value: var): void {
        const next = Object.assign({}, keys);
        if (value)
            next[key] = value;
        else
            delete next[key]; // con `undefined` dentro, guardar fallaría y seguiría ahí
        HyprSettings.set("keys", next);
    }

    spacing: 4

    Repeater {
        model: ScriptModel {
            values: root.mine
        }

        ChoiceRow {
            id: row

            required property string modelData
            readonly property var key: root.keys[modelData] ?? ({})
            readonly property bool own: !root.actions.some(a => a.value === key.do)

            icon: root.mouse ? "mouse" : "keyboard"
            // El nombre se traduce al mostrarlo: guardado se quedaría en el idioma de aquel día
            label: root.internal[modelData] ?? (root.mouse ? L10n.t("Botón %1").arg(modelData.slice(6) - 271) : key.label || L10n.t("Tecla %1").arg(modelData.slice(5)))
            options: own ? [{ text: key.text ?? "", value: key.do }, ...root.actions] : root.actions
            current: key.do
            onChosen: v => {
                if (v === "ask:app") {
                    apps.key = modelData;
                    apps.open = true;
                } else if (v === "ask:combo") {
                    combo.key = modelData;
                    combo.open = true;
                } else
                    root.put(modelData, { label: key.label, do: v });
            }

            IconButton {
                parent: row.trailing
                type: IconButton.Text
                icon: "delete"
                onClicked: {
                    // Primero se suelta en Hyprland y luego se olvida
                    root.put(row.modelData, { do: "" });
                    root.put(row.modelData, undefined);
                }
            }
        }
    }

    Card {
        icon: "add"
        label: root.mouse ? L10n.t("Cambiar la función de un botón") : L10n.t("Cambiar la función de una tecla")
        subtext: root.mouse ? L10n.t("Sirve con los botones laterales y extra de cualquier mouse") : L10n.t("Por ejemplo, las multimedia o alguna que no uses")

        TextButton {
            type: TextButton.Tonal
            text: L10n.t("Agregar")
            onClicked: pick.open = true
        }
    }

    ContentDialog {
        id: pick

        title: root.mouse ? L10n.t("Pulsa aquí el botón del mouse") : L10n.t("Pulsa la tecla")
        message: root.mouse ? L10n.t("Si no pasa nada, ese botón ya está en la lista o lo gestiona el propio mouse (el de disparo o los de DPI, por ejemplo). Si el tuyo guarda sus ajustes, más abajo puedes cedérselos al equipo.") : ""
        acceptLabel: ""
        content: Rectangle {
            implicitHeight: 110
            radius: Fluent.radius
            color: Fluent.control
            border.width: 1
            border.color: Fluent.controlStroke
            focus: true
            Component.onCompleted: forceActiveFocus()

            function done(key: string, label: string): void {
                pick.open = false;
                if (!root.keys[key])
                    root.put(key, { label: label, do: "none" });
            }

            Keys.onPressed: event => {
                event.accepted = true;
                if (!root.mouse && event.key !== Qt.Key_Escape)
                    done(`code:${event.nativeScanCode}`, event.text.trim());
                else if (event.key === Qt.Key_Escape)
                    pick.open = false;
            }

            MouseArea {
                anchors.fill: parent
                enabled: root.mouse
                acceptedButtons: Qt.AllButtons
                onPressed: event => {
                    // Izquierdo, derecho y central se quedan como están: sin ellos no se podría deshacer
                    const n = Math.round(Math.log2(event.button));
                    if (n >= 3)
                        parent.done(`mouse:${272 + n}`, "");
                }
            }
            MaterialIcon {
                anchors.centerIn: parent
                text: root.mouse ? "mouse" : "keyboard"
                size: 36
                color: Fluent.text2
            }
        }
    }

    ContentDialog {
        id: combo

        property string key

        title: L10n.t("Pulsa la combinación")
        acceptLabel: ""
        content: Rectangle {
            implicitHeight: 90
            radius: Fluent.radius
            color: Fluent.control
            focus: true
            Component.onCompleted: forceActiveFocus()

            Keys.onPressed: event => {
                event.accepted = true;
                if ([Qt.Key_Control, Qt.Key_Shift, Qt.Key_Alt, Qt.Key_Meta, Qt.Key_AltGr].includes(event.key))
                    return;
                const mods = [[Qt.ControlModifier, "CTRL"], [Qt.ShiftModifier, "SHIFT"], [Qt.AltModifier, "ALT"], [Qt.MetaModifier, "SUPER"]].filter(m => event.modifiers & m[0]).map(m => m[1]);
                const name = event.key >= Qt.Key_Space && event.key <= Qt.Key_AsciiTilde ? String.fromCharCode(event.key) : event.key >= Qt.Key_F1 && event.key <= Qt.Key_F35 ? `F${event.key - Qt.Key_F1 + 1}` : L10n.t("Tecla %1").arg(event.nativeScanCode);
                root.put(combo.key, { label: root.keys[combo.key]?.label, do: `combo:${mods.join(" ")}|code:${event.nativeScanCode}`, text: [...mods, name].join(" + ") });
                combo.open = false;
            }

            MaterialIcon {
                anchors.centerIn: parent
                text: "keyboard"
                size: 34
                color: Fluent.text2
            }
        }
    }

    AppPicker {
        id: apps

        property string key

        onPicked: app => root.put(key, { label: root.keys[key]?.label, do: `app:${JSON.stringify([...app.command])}`, text: app.name })
    }
}
