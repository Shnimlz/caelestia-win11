pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.utils

// Agente de polkit: quien pide la contraseña cuando algo necesita permiso de administrador. Se enseña dentro de la
// tarjeta de la operación si la tienes delante, y si no en un cuadro propio (win11/AuthDialog.qml).
// La contraseña va directa a polkit: ni se guarda ni se escribe en ningún registro.
Singleton {
    id: root

    property AuthFlow flow
    property Item host // la tarjeta a la vista donde cabe la petición
    property bool inside
    property bool wrong
    property bool tried // cambiar de cuenta también llega como fallo, y no lo es
    readonly property bool embedded: inside && host !== null

    function submit(password: string): void {
        wrong = false;
        tried = true;
        flow?.submit(password);
    }

    function cancel(): void {
        flow?.cancelAuthenticationRequest();
    }

    PolkitAgent {
        id: agent

        onAuthenticationRequestStarted: {
            root.wrong = root.tried = false;
            // Solo dentro si la ventana tiene el foco: al acabar de compilar puedes estar en otra cosa y no la verías
            root.inside = Paquetes.running && (root.host?.Window.active ?? false);
            root.flow = flow;
            const me = flow.identities.find(i => !i.isGroup && i.string === SysInfo.user);
            if (me && me !== flow.selectedIdentity)
                flow.selectedIdentity = me;
        }
        onFlowChanged: {
            if (!flow)
                root.flow = null;
        }
    }

    Connections {
        function onAuthenticationFailed(): void {
            root.wrong = root.tried;
            root.tried = false;
        }

        target: root.flow
    }

    // Si no pudo ser el agente, que lo sea el de siempre; si es porque ya hay otro, este se cierra solo
    Timer {
        running: true
        interval: 5000
        onTriggered: {
            if (!agent.isRegistered)
                Quickshell.execDetached(["/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1"]);
        }
    }
}
