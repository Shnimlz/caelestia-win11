pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// SettingsCard: icono, título, descripción y el control a la derecha
ConnectedRect {
    id: root

    property string icon
    property url image
    property string label
    property string subtext
    property color subtextColor: Fluent.text2
    property bool clickable
    property bool chevron: clickable
    property string trailingIcon: "chevron_right"
    property bool disabled
    property bool inner // dentro de un Expander
    property bool subtextAnimate
    property int iconSize: 20
    property int labelLines: 2
    readonly property alias hovered: layer.containsMouse
    readonly property alias trailing: trailing
    default property alias content: trailing.data

    signal clicked

    Layout.fillWidth: true
    implicitHeight: Math.max(inner ? 52 : Fluent.rowHeight, row.implicitHeight + 24)
    color: inner ? "transparent" : clickable && !disabled ? layer.pressed ? Fluent.cardPressed : layer.containsMouse ? Fluent.cardHover : Fluent.card : Fluent.card
    border.width: inner ? 0 : 1

    Behavior on color {
        ColorAnimation {
            duration: Fluent.fast
        }
    }

    StateLayer {
        id: layer

        disabled: !root.clickable || root.disabled
        showHoverBackground: root.inner
        onClicked: root.clicked()
    }

    RowLayout {
        id: row

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.inner ? 58 : 16
        anchors.rightMargin: root.chevron ? 14 : root.inner ? 46 : 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        opacity: root.disabled ? 0.5 : 1

        Loader {
            Layout.preferredWidth: active ? 42 : 0
            Layout.alignment: Qt.AlignVCenter
            active: root.icon || root.image.toString()
            visible: active
            sourceComponent: root.image.toString() ? picture : glyph

            Component {
                id: glyph

                MaterialIcon {
                    text: root.icon
                    size: root.iconSize
                }
            }
            Component {
                id: picture

                Item {
                    implicitHeight: 24

                    Image {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 24
                        height: 24
                        sourceSize: Qt.size(48, 48)
                        source: root.image
                        asynchronous: true
                        fillMode: Image.PreserveAspectFit
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 80
            spacing: 1

            StyledText {
                Layout.fillWidth: true
                text: root.label
                wrapMode: Text.WordWrap
                maximumLineCount: root.labelLines
                elide: Text.ElideRight
            }

            StyledText {
                Layout.fillWidth: true
                visible: root.subtext
                text: root.subtext
                color: root.subtextColor
                font: Fluent.font(12)
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                animate: root.subtextAnimate
            }
        }

        RowLayout {
            id: trailing

            Layout.leftMargin: 16
            Layout.alignment: Qt.AlignVCenter
            spacing: 8
        }

        MaterialIcon {
            Layout.leftMargin: root.trailing.visibleChildren.length > 0 ? 12 : 0
            visible: root.chevron && root.trailingIcon
            text: root.trailingIcon
            size: 18
            color: Fluent.text2
        }
    }
}
