import QtQuick
import Caelestia.State
import qs.services
import qs.modules.nexus.common

PageBase {
    id: root

    title: L10n.t("Juegos")

    PageColumn {
        page: root

        NavRow {
            icon: "sports_esports"
            text: L10n.t("Modo de juego")
            subtext: RuntimeState.gameMode ? L10n.t("Activado") : L10n.t("Optimiza el equipo para jugar")
            onClicked: root.nState.openSubPage("juego.modo")
        }
        NavRow {
            icon: "screen_record"
            text: L10n.t("Capturas")
            subtext: L10n.t("Graba la pantalla y haz capturas")
            onClicked: root.nState.openSubPage("juego.capturas")
        }
    }
}
