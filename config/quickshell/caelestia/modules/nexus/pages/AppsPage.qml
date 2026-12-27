import QtQuick
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: L10n.t("Aplicaciones")

    PageColumn {
        page: root

        NavRow {
            icon: "apps"
            text: L10n.t("Aplicaciones instaladas")
            subtext: L10n.t("Desinstalar, ver el tamaño y anclar a Inicio")
            onClicked: root.nState.openSubPage("apps.instaladas")
        }
        NavRow {
            icon: "open_in_new"
            text: L10n.t("Aplicaciones predeterminadas")
            subtext: L10n.t("Qué se abre como terminal, explorador, reproductor y navegador")
            onClicked: root.nState.openSubPage("apps.predeterminadas")
        }
        NavRow {
            icon: "window"
            text: L10n.t("Programas de Windows")
            subtext: L10n.t("Abrir archivos .exe con un clic, con Proton")
            onClicked: root.nState.openSubPage("apps.windows")
        }
        NavRow {
            icon: "shopping_bag"
            text: L10n.t("Aplicaciones recomendadas")
            subtext: L10n.t("Explorador, navegador, oficina, edición y fondos animados")
            onClicked: root.nState.openSubPage("apps.recomendadas")
        }
        NavRow {
            icon: "rocket_launch"
            text: L10n.t("Inicio de sesión")
            subtext: L10n.t("Programas que se abren solos al entrar")
            onClicked: root.nState.openSubPage("apps.inicio")
        }
        NavRow {
            icon: "extension"
            text: L10n.t("Extensiones del shell")
            subtext: L10n.t("Plugins de Caelestia: instalar, activar y actualizar")
            onClicked: root.nState.openSubPage("plugins")
        }
    }
}
