import QtQuick
import qs.modules.nexus.common

PageBase {
    id: root

    title: "Aplicaciones"

    PageColumn {
        page: root

        NavRow {
            icon: "apps"
            text: "Aplicaciones instaladas"
            subtext: "Desinstalar, ver el tamaño y anclar a Inicio"
            onClicked: root.nState.openSubPage("apps.instaladas")
        }
        NavRow {
            icon: "open_in_new"
            text: "Aplicaciones predeterminadas"
            subtext: "Qué se abre como terminal, explorador, reproductor y navegador"
            onClicked: root.nState.openSubPage("apps.predeterminadas")
        }
        NavRow {
            icon: "rocket_launch"
            text: "Inicio de sesión"
            subtext: "Programas que se abren solos al entrar"
            onClicked: root.nState.openSubPage("apps.inicio")
        }
        NavRow {
            icon: "extension"
            text: "Extensiones del shell"
            subtext: "Plugins de Caelestia: instalar, activar y actualizar"
            onClicked: root.nState.openSubPage("plugins")
        }
    }
}
