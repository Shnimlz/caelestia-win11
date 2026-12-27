pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

// Solo informa: nada de esta página cambia la seguridad del equipo
PageBase {
    id: root

    readonly property var s: data.value
    readonly property var checks: !s ? [] : [
        { icon: "local_fire_department", name: "Cortafuegos", ok: s.firewall !== "", text: s.firewall ? `Activo (${s.firewall}). Bloquea las conexiones que no has pedido.` : "Ninguno en marcha. Con ufw: sudo ufw enable", weight: 2 },
        { icon: "verified_user", name: "Arranque seguro", ok: s.secureboot === true, text: s.secureboot === null ? "Este equipo no arranca con UEFI" : s.secureboot ? "Activado: solo arranca código firmado" : "Desactivado en el firmware", weight: 1 },
        { icon: "enhanced_encryption", name: "Cifrado del disco", ok: s.luks, text: s.luks ? "Hay particiones cifradas con LUKS" : "Tus discos no están cifrados: quien se lleve el equipo puede leerlos", weight: 1 },
        { icon: "terminal", name: "Acceso remoto (SSH)", ok: !s.ssh, text: s.ssh ? "El servidor SSH está encendido y acepta conexiones" : "Apagado: nadie puede entrar por SSH", weight: 1 },
        { icon: "memory", name: "Protección del kernel", ok: !["", "none"].includes(s.lockdown) || s.lsm.includes("apparmor") || s.lsm.includes("selinux"), text: `Bloqueo: ${s.lockdown || "no disponible"}. Módulos: ${s.lsm.filter(m => m !== "capability").join(", ") || "ninguno"}`, weight: 1 },
        { icon: "developer_board", name: "Procesador de seguridad (TPM)", ok: s.tpm, text: s.tpm ? "TPM 2.0 disponible" : "No se encontró un TPM", weight: 0 }
    ]
    readonly property var bad: checks.filter(c => !c.ok && c.weight > 0)

    title: "Seguridad de Linux"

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
            title: root.bad.length === 0 ? "No hace falta que hagas nada" : root.bad.length === 1 ? "Hay 1 punto que puedes mejorar" : `Hay ${root.bad.length} puntos que puedes mejorar`
            message: root.bad.map(c => c.name).join(", ")
        }

        Repeater {
            model: root.checks

            Card {
                id: check

                required property var modelData

                icon: modelData.icon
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
