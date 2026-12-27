pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Resumen; lo que se puede cambiar abre su página
PageBase {
    id: root

    readonly property var s: data.value
    readonly property var checks: !s ? [] : [
        { icon: "local_fire_department", page: "seg.cortafuegos", name: L10n.t("Cortafuegos"), ok: s.firewall !== "", text: s.firewall ? L10n.t("Activo (%1). Bloquea las conexiones que no has pedido.").arg(s.firewall) : L10n.t("No hay ninguno que bloquee las conexiones que llegan"), weight: 2 },
        { icon: "verified_user", name: L10n.t("Arranque seguro"), ok: s.secureboot === true, text: s.secureboot === null ? L10n.t("Este equipo no arranca con UEFI") : s.secureboot ? L10n.t("Activado: solo arranca código firmado") : L10n.t("Desactivado en el firmware"), weight: 1 },
        { icon: "enhanced_encryption", name: L10n.t("Cifrado del disco"), ok: s.luks, text: s.luks ? L10n.t("Hay particiones cifradas con LUKS") : L10n.t("Tus discos no están cifrados: quien se lleve el equipo puede leerlos"), weight: 1 },
        { icon: "terminal", page: "seg.ssh", name: L10n.t("Acceso remoto (SSH)"), ok: !s.ssh, text: s.ssh ? L10n.t("El servidor SSH está encendido y acepta conexiones") : L10n.t("Apagado: nadie puede entrar por SSH"), weight: 1 },
        { icon: "memory", name: L10n.t("Protección del kernel"), ok: !["", "none"].includes(s.lockdown) || s.lsm.includes("apparmor") || s.lsm.includes("selinux"), text: L10n.t("Bloqueo: %1. Módulos: %2").arg(s.lockdown || L10n.t("no disponible")).arg(s.lsm.filter(m => m !== "capability").join(", ") || "ninguno"), weight: 1 },
        { icon: "developer_board", name: L10n.t("Procesador de seguridad (TPM)"), ok: s.tpm, text: s.tpm ? L10n.t("TPM 2.0 disponible") : L10n.t("No se encontró un TPM"), weight: 0 }
    ]
    readonly property var bad: checks.filter(c => !c.ok && c.weight > 0)

    title: L10n.t("Seguridad de Linux")

    Datos {
        id: data

        cmd: "seguridad"
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 12
            visible: root.s !== null
            severity: root.bad.some(c => c.weight > 1) ? "warning" : root.bad.length > 0 ? "info" : "success"
            title: root.bad.length === 0 ? L10n.t("No hace falta que hagas nada") : root.bad.length === 1 ? L10n.t("Hay 1 punto que puedes mejorar") : L10n.t("Hay %1 puntos que puedes mejorar").arg(root.bad.length)
            message: root.bad.map(c => c.name).join(", ")
        }

        Repeater {
            model: root.checks

            Card {
                id: check

                required property var modelData

                icon: modelData.icon
                clickable: !!modelData.page
                onClicked: root.nState.openSubPage(modelData.page)
                label: modelData.name
                subtext: modelData.text

                Rectangle {
                    implicitWidth: 20
                    implicitHeight: 20
                    radius: 10
                    color: check.modelData.ok ? Fluent.success : check.modelData.weight > 0 ? Fluent.caution : Fluent.text3

                    MaterialIcon {
                        anchors.centerIn: parent
                        text: check.modelData.ok ? "check" : check.modelData.weight > 0 ? "priority_high" : "remove"
                        size: 14
                        weight: Font.Bold
                        color: Fluent.light ? "#ffffff" : "#000000"
                    }
                }
            }
        }
    }
}
