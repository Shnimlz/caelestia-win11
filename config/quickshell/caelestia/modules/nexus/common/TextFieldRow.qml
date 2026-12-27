import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

Card {
    id: root

    property string value
    property string errorText
    property bool smallField
    property string description: subtext
    property alias placeholderText: input.placeholderText
    property alias maximumLength: input.maximumLength
    property alias validate: input.validate
    property alias validator: input.validator
    readonly property alias field: input

    signal valueEdited(value: string)
    signal editingFinished(value: string)

    function clear(): void {
        input.clear();
    }

    Component.onDestruction: {
        if (value !== input.text)
            editingFinished(input.text);
    }

    subtextColor: input.isError && errorText ? Fluent.critical : Fluent.text2

    StyledTextField {
        id: input

        Layout.preferredWidth: root.smallField ? 100 : 260
        Layout.maximumWidth: root.width / 2
        errorText: root.errorText
        text: root.value
        onTextEdited: root.valueEdited(text)
        onEditingFinished: root.editingFinished(text)
    }
}
