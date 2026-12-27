import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    property real pending: GlobalConfig.appearance.font.scale

    title: "Tamaño del texto"

    PageColumn {
        page: root

        ConnectedRect {
            Layout.fillWidth: true
            Layout.bottomMargin: 8
            implicitHeight: 130

            Column {
                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Así se verá el texto"
                    color: Fluent.text
                    font.family: Fluent.family
                    font.pixelSize: 20 * root.pending
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Mueve el control y pulsa Aplicar cuando te guste."
                    color: Fluent.text2
                    font.family: Fluent.family
                    font.pixelSize: 14 * root.pending
                }
            }
        }

        Card {
            icon: "format_size"
            label: "Tamaño del texto"

            StyledText {
                text: `${Math.round(root.pending * 100)} %`
            }
            StyledSlider {
                Layout.preferredWidth: 220
                value: (root.pending - 0.8) / 0.7
                onInteraction: v => root.pending = Math.round((0.8 + v * 0.7) * 20) / 20
            }
            TextButton {
                type: TextButton.Filled
                disabled: root.pending === GlobalConfig.appearance.font.scale
                text: "Aplicar"
                onClicked: GlobalConfig.appearance.font.scale = root.pending
            }
        }
    }
}
