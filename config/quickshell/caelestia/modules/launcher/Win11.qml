pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Scheme
import qs.services

// Medidas y colores del menú Inicio de Windows 11 (WinUI 2, 100 % de escala). Sigue el modo claro u
// oscuro del tema; el acento es el color primario de Caelestia.
Singleton {
    id: root

    readonly property bool light: (Colours.mode === Colours.Light)

    // Por encima de 0.82, o la regla de desenfoque de `caelestia-drawers` lo ignora
    readonly property color background: light ? Qt.rgba(0.953, 0.953, 0.953, 0.9) : Qt.rgba(0.141, 0.141, 0.141, 0.9)
    readonly property color footer: light ? Qt.rgba(0.93, 0.93, 0.93, 0.6) : Qt.rgba(0.10, 0.10, 0.10, 0.45)
    readonly property color menu: light ? "#f9f9f9" : "#2c2c2c"
    readonly property color card: light ? Qt.rgba(1, 1, 1, 0.6) : Qt.rgba(1, 1, 1, 0.045)
    readonly property color outline: light ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(0.46, 0.46, 0.46, 0.4)
    readonly property color divider: light ? Qt.rgba(0, 0, 0, 0.08) : Qt.rgba(1, 1, 1, 0.07)
    readonly property color field: light ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(0, 0, 0, 0.26)

    readonly property color text: light ? Qt.rgba(0, 0, 0, 0.9) : "#ffffff"
    readonly property color text2: light ? Qt.rgba(0, 0, 0, 0.61) : Qt.rgba(1, 1, 1, 0.77)
    readonly property color text3: light ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(1, 1, 1, 0.54)

    readonly property color control: light ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(1, 1, 1, 0.061)
    readonly property color hover: light ? Qt.rgba(0, 0, 0, 0.045) : Qt.rgba(1, 1, 1, 0.075)
    readonly property color pressed: light ? Qt.rgba(0, 0, 0, 0.025) : Qt.rgba(1, 1, 1, 0.042)

    readonly property color accent: Colours.palette.primary

    // Segoe UI no es libre. Si algún día está instalada, o Selawik (su equivalente abierta, de la
    // propia Microsoft), se usa sola.
    readonly property string family: {
        const installed = Qt.fontFamilies();
        return ["Segoe UI Variable Text", "Segoe UI", "Selawik", "Open Sans", "Noto Sans"].find(f => installed.includes(f)) ?? "sans-serif";
    }

    function font(size: int, weight = Font.Normal): font {
        return Qt.font({
            family: root.family,
            pixelSize: size,
            weight: weight
        });
    }

    // «Hace 5 min», «Ayer a las 22:14», «12 dic»
    function ago(date: date): string {
        const now = new Date();
        const min = Math.floor((now - date) / 60000);
        if (min < 1)
            return L10n.t("Ahora mismo");
        if (min < 60)
            return L10n.t("Hace %1 min").arg(min);
        const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const days = Math.ceil((today - date) / 86400000);
        if (days <= 0)
            return L10n.t("Hace %1 h").arg(Math.floor(min / 60));
        const time = Qt.formatTime(date, "HH:mm");
        if (days === 1)
            return L10n.t("Ayer a las %1").arg(time);
        const es = L10n.locale;
        if (days < 7) {
            const day = date.toLocaleDateString(es, "dddd");
            return L10n.t("%1%2 a las %3").arg(day[0].toUpperCase()).arg(day.slice(1)).arg(time);
        }
        return date.toLocaleDateString(es, now.getFullYear() === date.getFullYear() ? "d MMM" : "d MMM yyyy");
    }
}
