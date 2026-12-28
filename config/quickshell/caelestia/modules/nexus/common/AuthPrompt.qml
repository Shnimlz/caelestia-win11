pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Lo que pide polkit: qué se quiere hacer, con qué cuenta y su contraseña
ColumnLayout {
    id: root

    readonly property var flow: Auth.flow
    readonly property bool waiting: flow?.isResponseRequired ?? false

    function send(): void {
        if (!waiting)
            return;
        Auth.submit(field.text);
        field.clear();
    }

    spacing: 10
    onWaitingChanged: {
        if (waiting)
            field.forceActiveFocus();
    }
    Component.onCompleted: field.forceActiveFocus()
    Keys.onEscapePressed: Auth.cancel()

    StyledText {
        Layout.fillWidth: true
        text: root.flow?.message ?? ""
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
    }

    // Con varios administradores, se elige con cuál
    ChoiceBox {
        visible: options.length > 1
        options: root.flow?.identities.map(i => ({ text: i.displayName, value: i })) ?? []
        current: root.flow?.selectedIdentity
        onChosen: value => root.flow.selectedIdentity = value
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        TextFieldBase {
            id: field

            Layout.fillWidth: true
            readOnly: !root.waiting
            isError: Auth.wrong
            echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
            placeholderText: root.waiting ? L10n.t("Contraseña de %1").arg(root.flow?.selectedIdentity?.displayName ?? "") : L10n.t("Comprobando…")
            onAccepted: root.send()
        }
        TextButton {
            disabled: !root.waiting
            text: L10n.t("Continuar")
            onClicked: root.send()
        }
        TextButton {
            type: TextButton.Tonal
            text: L10n.t("Cancelar")
            onClicked: Auth.cancel()
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: text !== ""
        text: Auth.wrong ? L10n.t("Contraseña incorrecta. Vuelve a intentarlo.") : root.flow?.supplementaryMessage ?? ""
        textFormat: Text.PlainText
        color: Auth.wrong || root.flow?.supplementaryIsError ? Fluent.critical : Fluent.text2
        font: Fluent.font(12)
        wrapMode: Text.WordWrap
    }

    StyledText {
        Layout.fillWidth: true
        text: root.flow?.actionId ?? ""
        color: Fluent.text2
        font: Fluent.font(11)
        elide: Text.ElideRight
    }
}
