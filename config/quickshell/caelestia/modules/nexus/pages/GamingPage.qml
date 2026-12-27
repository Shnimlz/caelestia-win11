import QtQuick
import Caelestia.State
import qs.modules.nexus.common

PageBase {
    id: root

    title: "Juegos"

    PageColumn {
        page: root

        NavRow {
            icon: "sports_esports"
            text: "Modo de juego"
            subtext: RuntimeState.gameMode ? "Activado" : "Optimiza el equipo para jugar"
            onClicked: root.nState.openSubPage("juego.modo")
        }
        NavRow {
            icon: "screen_record"
            text: "Capturas"
            subtext: "Graba la pantalla y haz capturas"
            onClicked: root.nState.openSubPage("juego.capturas")
        }
    }
}
