import QtQuick
import qs.modules.nexus.fluent

// NumberBox: campo con flechas arriba y abajo
Rectangle {
    id: root

    property real value: 0
    property real from: 0
    property real to: 99
    property real stepSize: 1
    property int cLayer: 1
    property bool editable: true
    readonly property int decimals: stepSize < 1 ? Math.max(1, Math.ceil(-Math.log10(stepSize))) : 0

    signal valueModified

    function commit(v: real): void {
        const p = Math.pow(10, decimals);
        const next = Math.round(Math.max(from, Math.min(to, v)) * p) / p;
        if (next !== value) {
            value = next;
            valueModified();
        }
        input.text = Qt.binding(() => root.value.toFixed(root.decimals));
    }

    function increase(): void {
        commit(value + stepSize);
    }

    function decrease(): void {
        commit(value - stepSize);
    }

    implicitWidth: 144
    implicitHeight: Fluent.controlHeight
    color: "transparent"

    TextFieldBase {
        id: input

        anchors.fill: parent
        rightPadding: 72
        readOnly: !root.editable
        text: root.value.toFixed(root.decimals)
        validator: DoubleValidator {
            bottom: root.from
            top: root.to
            decimals: root.decimals
            locale: "C"
            notation: DoubleValidator.StandardNotation
        }
        inputMethodHints: Qt.ImhFormattedNumbersOnly
        onEditingFinished: root.commit(Number(text))
        Keys.onUpPressed: root.increase()
        Keys.onDownPressed: root.decrease()
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: ["keyboard_arrow_up", "keyboard_arrow_down"]

            IconButton {
                id: arrow

                required property string modelData
                required property int index

                implicitWidth: 32
                implicitHeight: 24
                type: IconButton.Text
                icon: modelData
                iconSize: 16
                disabled: !root.enabled || (index === 0 ? root.value >= root.to : root.value <= root.from)

                Timer {
                    property int step: 400

                    running: arrow.pressed
                    interval: step
                    repeat: true
                    triggeredOnStart: true
                    onRunningChanged: step = 400
                    onTriggered: {
                        if (arrow.index === 0)
                            root.increase();
                        else
                            root.decrease();
                        step = Math.max(50, step - 60);
                    }
                }
            }
        }
    }
}
