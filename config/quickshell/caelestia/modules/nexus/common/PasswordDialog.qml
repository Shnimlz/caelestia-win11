pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Contraseña nueva para una cuenta, o cuenta nueva con su contraseña. La de administrador la pide el sistema.
ContentDialog {
    id: root

    property string user
    property bool creating
    property string fullName
    property string first
    property string second
    property bool admin
    property string result // lo que pasó, para enseñarlo en la página
    property bool ok
    readonly property bool validName: /^[a-z_][a-z0-9_-]{0,31}$/.test(user)

    signal finished

    function ask(who: string): void {
        user = who;
        creating = false;
        open = true;
    }

    function add(): void {
        user = fullName = "";
        admin = false;
        creating = true;
        open = true;
    }

    title: creating ? L10n.t("Agregar un usuario") : user === SysInfo.user ? L10n.t("Cambiar tu contraseña") : L10n.t("Cambiar la contraseña de %1").arg(user)
    message: creating ? "" : L10n.t("Después el sistema te pedirá la contraseña de un administrador para confirmarlo.")
    acceptLabel: creating ? L10n.t("Crear") : L10n.t("Cambiar")
    acceptAllowed: validName && first !== "" && first === second
    onOpenChanged: {
        first = second = "";
        if (open)
            result = "";
    }
    onAccepted: {
        proc.secret = first;
        proc.command = [Quickshell.shellPath("modules/nexus/cuentas.py"), ...(creating ? ["crear", user, fullName, admin ? "1" : "0"] : ["contrasena", user])];
        proc.running = true;
    }

    content: ColumnLayout {
        spacing: 10

        StyledTextField {
            Layout.fillWidth: true
            visible: root.creating
            placeholderText: L10n.t("Nombre de usuario")
            errorText: L10n.t("Solo minúsculas, números y guiones")
            validate: /^[a-z_][a-z0-9_-]{0,31}$/
            onTextChanged: root.user = text
        }
        StyledTextField {
            Layout.fillWidth: true
            visible: root.creating
            placeholderText: L10n.t("Nombre completo (opcional)")
            onTextChanged: root.fullName = text
        }
        StyledTextField {
            Layout.fillWidth: true
            placeholderText: L10n.t("Contraseña nueva")
            echoMode: TextInput.Password
            onTextChanged: root.first = text
        }
        StyledTextField {
            Layout.fillWidth: true
            placeholderText: L10n.t("Repite la contraseña")
            echoMode: TextInput.Password
            onTextChanged: root.second = text
        }
        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: root.second && root.first !== root.second ? L10n.t("Las contraseñas no coinciden") : root.first && root.first.length < 8 ? L10n.t("Es corta: con 8 caracteres o más es bastante más segura") : ""
            color: root.second && root.first !== root.second ? Fluent.critical : Fluent.caution
            font: Fluent.font(12)
        }
        ToggleRow {
            visible: root.creating
            text: L10n.t("Administrador")
            subtext: L10n.t("Puede instalar programas y cambiar el sistema")
            checked: root.admin
            onToggled: root.admin = checked
        }
    }

    Process {
        id: proc

        property string secret

        stdinEnabled: true
        stderr: StdioCollector {
            id: why
        }
        onStarted: {
            write(secret + "\n");
            secret = "";
        }
        onExited: code => {
            root.ok = code === 0;
            root.result = code === 0 ? (root.creating ? L10n.t("Cuenta creada: %1").arg(root.user) : L10n.t("Contraseña cambiada")) : code === 3 ? L10n.t("No se cambió nada: se canceló la contraseña.") : why.text.trim() || L10n.t("No se pudo cambiar");
            root.finished();
        }
    }
}
