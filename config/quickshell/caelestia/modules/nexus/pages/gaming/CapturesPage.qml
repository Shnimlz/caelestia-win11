import QtQuick
import Quickshell
import Caelestia.Services
import Caelestia.Config
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: L10n.t("Capturas")

    PageColumn {
        page: root

        Card {
            icon: "screen_record"
            label: Recorder.running ? Recorder.paused ? L10n.t("Grabación en pausa") : L10n.t("Grabando: %1:%2").arg(Math.floor(Recorder.elapsed / 60)).arg(String(Math.floor(Recorder.elapsed % 60)).padStart(2, "0")) : L10n.t("Grabar la pantalla")
            subtext: L10n.t("Usa gpu-screen-recorder, que codifica en la gráfica")

            TextButton {
                visible: Recorder.running
                type: TextButton.Tonal
                text: Recorder.paused ? L10n.t("Reanudar") : L10n.t("Pausar")
                onClicked: Recorder.togglePause()
            }
            TextButton {
                type: Recorder.running ? TextButton.Tonal : TextButton.Filled
                text: Recorder.running ? L10n.t("Detener") : L10n.t("Iniciar grabación")
                onClicked: Recorder.running ? Recorder.stopRecording() : Recorder.startRecording()
            }
        }
        Card {
            icon: "volume_up"
            label: L10n.t("Grabar con sonido")
            subtext: L10n.t("Empieza una grabación con el audio del equipo")

            TextButton {
                type: TextButton.Tonal
                disabled: Recorder.running || Recorder.starting
                text: L10n.t("Iniciar")
                onClicked: Recorder.startRecording(false, true)
            }
        }

        SectionHeader {
            text: L10n.t("Carpetas")
        }

        RowButton {
            icon: "video_library"
            text: L10n.t("Grabaciones")
            subtext: Paths.shortenHome(LibConfig.recordingsDir)
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", LibConfig.recordingsDir])
        }
        RowButton {
            icon: "photo_library"
            text: L10n.t("Capturas de pantalla")
            subtext: Paths.shortenHome(`${Paths.pictures}/Screenshots`)
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", `${Paths.pictures}/Screenshots`])
        }
    }
}
