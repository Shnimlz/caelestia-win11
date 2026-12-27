pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services

// Perfil y códec de cada dispositivo de sonido, lo que en pwvucontrol está en «Tarjetas»
ColumnLayout {
    id: root

    property string address // solo la de este Bluetooth
    property var cards: []
    readonly property var shown: cards.filter(c => !address || c.name.includes(address.replace(/:/g, "_").toUpperCase()))

    // PipeWire describe los perfiles en inglés: se traduce lo que decide algo, el códec y si hay micrófono
    function label(key: string, text: string): string {
        const codec = text.match(/codec ([^)]+)/)?.[1] ?? "";
        if (key === "off")
            return L10n.t("Apagado");
        if (key.startsWith("a2dp"))
            return L10n.t("Música: %1").arg(codec || "A2DP");
        if (key.startsWith("headset"))
            return L10n.t("Llamadas, con micrófono: %1").arg(codec || "HFP");
        return text;
    }

    spacing: 4

    Process {
        id: read

        running: true
        command: ["sh", "-c", `LC_ALL=C pactl -f json list cards | jq -c '[.[]|{name,label:(.properties["device.description"] // .name),active:.active_profile,bt:(.name|startswith("bluez")),
            profiles:[.active_profile as $a|.profiles|to_entries[]|select(.value.available or .key==$a)|{key,text:.value.description}]}]'`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.cards = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    // PipeWire avisa cuando se conecta algo o cambia un perfil
    Process {
        running: true
        command: ["env", "LC_ALL=C", "pactl", "subscribe"]
        stdout: SplitParser {
            onRead: line => {
                if (line.includes(" card #"))
                    settle.restart();
            }
        }
    }
    Timer {
        id: settle

        interval: 250
        onTriggered: read.running = true
    }

    Repeater {
        model: ScriptModel {
            objectProp: "name"
            values: root.shown
        }

        ChoiceRow {
            required property var modelData

            icon: modelData.bt ? "headphones" : /hdmi|displayport/i.test(modelData.label) ? "tv" : "speaker"
            label: root.address ? L10n.t("Códec de audio") : modelData.label
            subtext: modelData.bt ? L10n.t("Con el micrófono encendido, el sonido baja a calidad de llamada") : ""
            options: modelData.profiles.map(p => ({ text: root.label(p.key, p.text), value: p.key }))
            current: modelData.active
            onChosen: v => Quickshell.execDetached(["pactl", "set-card-profile", modelData.name, v])
        }
    }
}
