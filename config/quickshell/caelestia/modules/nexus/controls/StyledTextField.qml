pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.nexus.fluent

// Misma interfaz que el campo de Caelestia: icono, texto de ayuda y validación
TextFieldBase {
    id: root

    enum TextFieldType {
        Outlined,
        Filled
    }

    property int type: StyledTextField.Outlined
    property int verticalPadding
    property int horizontalPadding: 11
    property int radius
    property string leadingIcon
    property string trailingIcon
    property string supportingText
    property string errorText
    property bool emptyIsValid: true
    property var validate // Expresión regular o función
    readonly property bool valid: !validate || (!text && emptyIsValid) || (validate instanceof RegExp ? validate.test(text) : !!validate(text))
    readonly property string helpText: isError && errorText ? errorText : supportingText

    implicitHeight: Fluent.controlHeight + (help.visible ? help.implicitHeight + 6 : 0)
    leftPadding: horizontalPadding + (leadingIcon ? 24 : 0)
    rightPadding: horizontalPadding + (trailingIcon ? 24 : 0)
    bottomPadding: help.visible ? help.implicitHeight + 6 : 0
    background.anchors.bottomMargin: bottomPadding
    background.anchors.fill: root

    onTextEdited: {
        if (isError)
            isError = false;
    }
    onEditingFinished: {
        if (!valid)
            isError = true;
    }

    MaterialIcon {
        x: 10
        y: (Fluent.controlHeight - height) / 2
        visible: root.leadingIcon
        text: root.leadingIcon
        size: 16
        color: Fluent.text2
    }

    MaterialIcon {
        anchors.right: parent.right
        anchors.rightMargin: 10
        y: (Fluent.controlHeight - height) / 2
        visible: root.trailingIcon
        text: root.trailingIcon
        size: 16
        color: Fluent.text2
    }

    StyledText {
        id: help

        anchors.bottom: parent.bottom
        width: parent.width
        visible: text
        text: root.helpText
        color: root.isError ? Fluent.critical : Fluent.text2
        font: Fluent.font(12)
        elide: Text.ElideRight
    }
}
