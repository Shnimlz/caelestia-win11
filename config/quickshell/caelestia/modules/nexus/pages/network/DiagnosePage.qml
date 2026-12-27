pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.nexus.common
import qs.modules.nexus.controls
import qs.modules.nexus.fluent

PageBase {
    id: root

    readonly property var r: data.busy ? null : data.value
    readonly property var steps: {
        const d = r;
        const ms = x => x.ms ? `${L10n.num(x.ms, x.ms < 10 ? 1 : 0)} ms` : "";
        const lost = x => x.perdida > 0 && x.perdida < 100 ? L10n.t("se pierde el %1% de los paquetes").arg(L10n.num(x.perdida, 0)) : "";
        return [
            { icon: "settings_ethernet", name: L10n.t("Adaptador de red"), ok: d?.adaptador.ok, good: d ? `${d.adaptador.name}${d.adaptador.vel ? `, ${d.adaptador.vel} Mbps` : ""}` : "", bad: L10n.t("No hay ninguno conectado. Revisa el cable o el Wi-Fi.") },
            { icon: "badge", name: L10n.t("Dirección IP"), ok: d?.direccion.ok, good: d?.direccion.ip ?? "", bad: L10n.t("El router no te dio una dirección. Prueba a restablecer la red o a reiniciar el router.") },
            { icon: "router", name: L10n.t("Router"), ok: d?.puerta.ok, optional: d?.internet.ok, good: d ? [d.direccion.gw, ms(d.puerta), lost(d.puerta)].filter(x => x).join(", ") : "", bad: d?.internet.ok ? L10n.t("No contesta a las pruebas, pero deja pasar la conexión. Es normal en algunos routers.") : L10n.t("El router no responde. Reinícialo o revisa el cable.") },
            { icon: "public", name: "Internet", ok: d?.internet.ok, good: d ? [ms(d.internet), lost(d.internet)].filter(x => x).join(", ") : "", bad: L10n.t("Hay red local pero no Internet. Suele ser cosa del proveedor o del router.") },
            { icon: "dns", name: "DNS", ok: d?.dns.ok, good: d ? ms(d.dns) : "", bad: L10n.t("Los nombres de las páginas no se resuelven. Prueba otros servidores DNS en el adaptador.") },
            { icon: "web", name: L10n.t("Acceso a la Web"), ok: d?.portal.ok, good: L10n.t("sin portales de acceso"), bad: d?.portal.codigo && d.portal.codigo !== "000" ? L10n.t("Algo intercepta la conexión: puede que debas iniciar sesión en la página de la red.") : L10n.t("Las páginas web no responden.") },
            { icon: "language", name: "IPv6", ok: d?.ipv6.ok, optional: true, good: d ? ms(d.ipv6) : "", bad: L10n.t("Tu red no tiene IPv6. No hace falta para navegar.") }
        ];
    }
    // El primer paso que falla es la causa; los de después fallan por arrastre
    readonly property var cause: r ? steps.find(s => !s.optional && !s.ok) ?? null : null

    title: L10n.t("Diagnóstico de red")

    Datos {
        id: data

        script: "modules/nexus/red.py"
        cmd: "diagnostico"
    }

    PageColumn {
        page: root

        InfoBar {
            Layout.bottomMargin: 8
            visible: root.r !== null
            severity: root.cause ? "error" : "success"
            title: root.cause ? L10n.t("El problema está aquí: %1").arg(root.cause.name) : L10n.t("Tu red funciona bien")
            message: root.cause?.bad ?? ""
        }

        Repeater {
            model: root.steps

            Card {
                id: step

                required property var modelData
                required property int index

                icon: modelData.icon
                label: modelData.name
                subtext: root.r === null ? L10n.t("Comprobando…") : modelData.ok ? modelData.good : modelData.bad

                LoadingIndicator {
                    visible: root.r === null
                    implicitSize: 18
                }
                MaterialIcon {
                    visible: root.r !== null
                    text: step.modelData.ok ? "check_circle" : step.modelData.optional ? "remove_circle" : "cancel"
                    size: 20
                    fill: 1
                    color: step.modelData.ok ? Fluent.success : step.modelData.optional ? Fluent.text3 : Fluent.critical
                }
            }
        }

        TextButton {
            Layout.topMargin: 12
            text: L10n.t("Comprobar de nuevo")
            disabled: data.busy
            onClicked: data.reload()
        }
    }
}
