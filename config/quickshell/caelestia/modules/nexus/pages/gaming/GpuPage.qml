pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Lo que le falta a esta tarjeta para rendir todo lo que puede. Solo sale lo que su controlador admite.
PageBase {
    id: root

    readonly property var cards: admin.value ?? data.value ?? []
    readonly property var env: HyprSettings.get("env", {})
    readonly property bool nvidia: cards.some(c => c.marca === "nvidia")

    function setEnv(patch: var): void {
        HyprSettings.set("env", Object.assign({}, env, patch));
    }

    // Se abre la sesión de administrador la primera vez que se cambia algo
    property var pending: null
    function ask(o: var): void {
        if (admin.running)
            admin.send(o);
        else {
            pending = o;
            admin.start();
        }
    }

    title: L10n.t("Tarjeta gráfica")

    Datos {
        id: data

        script: "modules/nexus/grafica.py"
        cmd: "lista"
    }
    Admin {
        id: admin

        script: "modules/nexus/grafica.py"
        first: root.pending ?? ({ que: "lista" })
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: admin.error !== ""
            severity: "error"
            title: L10n.t("No se pudo cambiar")
            message: ({ "no-valido": L10n.t("La tarjeta no admite ese valor."), "no-aceptado": L10n.t("El controlador de NVIDIA lo rechazó.") })[admin.error] ?? admin.error
        }
        InfoBar {
            Layout.bottomMargin: 8
            title: L10n.t("Qué esperar")
            message: L10n.t("No hay opciones secretas que multipliquen los FPS. Aquí está lo que de verdad cambia algo y si tu equipo ya lo aprovecha.")
        }

        Repeater {
            model: root.cards

            ColumnLayout {
                id: card

                required property var modelData
                readonly property var g: modelData

                Layout.fillWidth: true
                spacing: 4

                SectionHeader {
                    text: card.g.nombre
                }

                Check {
                    visible: card.g.rebar !== null
                    icon: "memory"
                    ok: card.g.rebar === true
                    label: L10n.t("Resizable BAR")
                    subtext: card.g.rebar ? L10n.t("Activo: el procesador llega a toda la memoria de vídeo (%1)").arg(Medidas.gib(card.g.vram)) : L10n.t("Apagado. En la BIOS, activa «Above 4G Decoding» y «Re-Size BAR»: en muchos juegos sube varios FPS.")
                }
                Check {
                    visible: card.g.marca !== "intel"
                    icon: "sports_esports"
                    ok: card.g.juegos
                    label: L10n.t("Al máximo solo mientras juegas")
                    subtext: card.g.juegos ? L10n.t("GameMode la sube al abrir un juego y la baja al cerrarlo") : L10n.t("GameMode no toca esta tarjeta. Al activarlo, sube sola en los juegos que lo usen.")

                    TextButton {
                        visible: !card.g.juegos
                        disabled: admin.busy
                        text: L10n.t("Activar")
                        onClicked: root.ask({ que: "juegos", id: card.g.id })
                    }
                }
                ChoiceRow {
                    visible: card.g.nivel !== ""
                    icon: "speed"
                    label: L10n.t("Frecuencia")
                    subtext: L10n.t("Fijarla al máximo gasta y calienta más también en el escritorio; mejor deja que lo haga GameMode")
                    options: [{ text: L10n.t("Automática"), value: "auto" }, { text: L10n.t("Siempre al máximo"), value: "high" }]
                    current: card.g.nivel
                    onChosen: v => root.ask({ que: "poner", id: card.g.id, nivel: v, vatios: card.g.vatios })
                }
                StepperRow {
                    visible: card.g.max > card.g.min
                    icon: "bolt"
                    label: L10n.t("Límite de energía (W)")
                    subtext: card.g.max > card.g.defecto ? L10n.t("De fábrica, %1 W. Tu tarjeta admite hasta %2 W.").arg(card.g.defecto).arg(card.g.max) : L10n.t("Ya está en el máximo que admite tu tarjeta (%1 W). Bajarlo un poco la hace más silenciosa.").arg(card.g.max)
                    from: card.g.min
                    to: card.g.max
                    stepSize: 5
                    value: card.g.vatios
                    onMoved: v => {
                        watts.value = v;
                        watts.restart();
                    }

                    Timer {
                        id: watts

                        property int value

                        interval: 900
                        onTriggered: root.ask({ que: "poner", id: card.g.id, nivel: card.g.nivel || "auto", vatios: value })
                    }
                }
            }
        }

        SectionHeader {
            text: L10n.t("En los juegos que abras a partir de ahora")
        }

        ToggleRow {
            icon: "storage"
            text: L10n.t("Guardar más sombreadores")
            subtext: L10n.t("Hasta 10 GB en disco. Evita los tirones de volver a compilarlos.")
            checked: !!root.env.MESA_SHADER_CACHE_MAX_SIZE || !!root.env.__GL_SHADER_DISK_CACHE_SIZE
            onToggled: root.setEnv(root.nvidia ? { __GL_SHADER_DISK_CACHE_SIZE: checked ? "10737418240" : "", __GL_SHADER_DISK_CACHE_SKIP_CLEANUP: checked ? "1" : "" } : { MESA_SHADER_CACHE_MAX_SIZE: checked ? "10G" : "" })
        }
        ToggleRow {
            icon: "account_tree"
            text: L10n.t("OpenGL en varios hilos")
            subtext: L10n.t("Ayuda a juegos antiguos o de Java, como Minecraft o Project Zomboid. Si alguno falla, apágalo.")
            checked: !!root.env.mesa_glthread || !!root.env.__GL_THREADED_OPTIMIZATIONS
            onToggled: root.setEnv(root.nvidia ? { __GL_THREADED_OPTIMIZATIONS: checked ? "1" : "" } : { mesa_glthread: checked ? "true" : "" })
        }
        ToggleRow {
            visible: root.nvidia
            icon: "animation"
            text: L10n.t("Smooth Motion")
            subtext: L10n.t("Genera fotogramas intermedios con el controlador. Solo en las RTX 40 y 50.")
            checked: !!root.env.NVPRESENT_ENABLE_SMOOTH_MOTION
            onToggled: root.setEnv({ NVPRESENT_ENABLE_SMOOTH_MOTION: checked ? "1" : "" })
        }
        ChoiceRow {
            icon: "monitor_heart"
            label: L10n.t("Frecuencia de actualización variable (VRR)")
            subtext: L10n.t("FreeSync o G-Sync, si tu monitor lo tiene. Quita los tirones cuando bajan los FPS.")
            options: [{ text: L10n.t("Desactivado"), value: 0 }, { text: L10n.t("Solo en pantalla completa"), value: 2 }, { text: L10n.t("Siempre"), value: 1 }]
            current: HyprSettings.get("game.vrr", 0)
            onChosen: v => HyprSettings.set("game.vrr", v)
        }
    }

    component Check: Card {
        id: check

        property bool ok

        MaterialIcon {
            text: check.ok ? "check_circle" : "error"
            size: 20
            color: check.ok ? Fluent.success : Fluent.caution
        }
    }
}
