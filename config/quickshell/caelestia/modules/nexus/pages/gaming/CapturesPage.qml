import QtQuick
import Quickshell
import qs.services
import qs.utils
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    title: "Capturas"

    PageColumn {
        page: root

        Card {
            icon: "screen_record"
            label: Recorder.running ? Recorder.paused ? "Grabación en pausa" : `Grabando: ${Math.floor(Recorder.elapsed / 60)}:${String(Math.floor(Recorder.elapsed % 60)).padStart(2, "0")}` : "Grabar la pantalla"
            subtext: "Usa gpu-screen-recorder, que codifica en la gráfica"

            TextButton {
                visible: Recorder.running
                type: TextButton.Tonal
                text: Recorder.paused ? "Reanudar" : "Pausar"
                onClicked: Recorder.togglePause()
            }
            TextButton {
                type: Recorder.running ? TextButton.Tonal : TextButton.Filled
                text: Recorder.running ? "Detener" : "Iniciar grabación"
                onClicked: Recorder.running ? Recorder.stop() : Recorder.start()
            }
        }
        Card {
            icon: "volume_up"
            label: "Grabar con sonido"
            subtext: "Empieza una grabación con el audio del equipo"

            TextButton {
                type: TextButton.Tonal
                disabled: Recorder.running
                text: "Iniciar"
                onClicked: Recorder.start(["-s"])
            }
        }

        SectionHeader {
            text: "Carpetas"
        }

        RowButton {
            icon: "video_library"
            text: "Grabaciones"
            subtext: Paths.shortenHome(Paths.recsdir)
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", Paths.recsdir])
        }
        RowButton {
            icon: "photo_library"
            text: "Capturas de pantalla"
            subtext: Paths.shortenHome(`${Paths.pictures}/Screenshots`)
            trailingIcon: "open_in_new"
            onClicked: Quickshell.execDetached(["xdg-open", `${Paths.pictures}/Screenshots`])
        }
    }
}
