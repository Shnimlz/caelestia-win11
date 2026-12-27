pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Otros usuarios"

    Datos {
        id: data

        cmd: "usuarios"
    }

    PageColumn {
        page: root

        Card {
            icon: "person_add"
            label: "Agregar otro usuario"
            subtext: "Crea una cuenta local. La terminal te pedirá permiso y su contraseña."

            TextButton {
                type: TextButton.Filled
                text: "Agregar cuenta"
                onClicked: add.open = true
            }
        }

        Repeater {
            model: data.value ?? []

            Card {
                required property var modelData

                icon: "person"
                label: modelData.user === SysInfo.user ? `${modelData.user} (tú)` : modelData.user
                subtext: `${modelData.admin ? "Administrador" : "Usuario estándar"} · ${modelData.shell.split("/").pop()}`
            }
        }
    }

    ContentDialog {
        id: add

        property string name

        title: "Agregar un usuario"
        message: "El nombre solo puede llevar minúsculas, números y guiones."
        acceptLabel: "Siguiente"
        acceptAllowed: /^[a-z_][a-z0-9_-]{0,31}$/.test(name)
        onAccepted: Terminal.run(`sudo useradd -m '${name}' && sudo passwd '${name}'`, `Nueva cuenta: ${name}`)
        content: StyledTextField {
            placeholderText: "Nombre de usuario"
            onTextChanged: add.name = text
        }
    }
}
