import QtQuick
import Quickshell
import qs.modules.drawers

// Capa a pantalla completa de la ventana donde esté `host` (menús y diálogos). `host` sigue en su sitio,
// que es lo que permite saber en qué ventana está.
MouseArea {
    required property Item host

    parent: {
        const win = host?.QsWindow.window ?? null;
        const drawer = win as ContentWindow; // dentro de los paneles, para que el ratón siga llegando
        return drawer ? drawer.interactionWrapper : win?.contentItem ?? null;
    }
    anchors.fill: parent
    hoverEnabled: enabled
    onWheel: e => e.accepted = true
}
