pragma Singleton

import QtQuick
import Quickshell
import qs.services

// Tamaños y fechas en español
Singleton {
    function bytes(n: real): string {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1000 && i < u.length - 1) {
            n /= 1000;
            i++;
        }
        return `${n.toLocaleString(L10n.locale, "f", n < 10 && i > 1 ? 1 : 0)} ${u[i]}`;
    }

    function gib(n: real): string {
        return `${(n / 1073741824).toLocaleString(L10n.locale, "f", 1)} GB`;
    }

    function date(ms: real): string {
        return new Date(ms).toLocaleDateString(L10n.locale, L10n.t("d 'de' MMMM 'de' yyyy"));
    }

    function dateTime(ms: real): string {
        const d = new Date(ms);
        const hoy = new Date();
        const dia = d.toDateString() === hoy.toDateString() ? L10n.t("hoy") : d.toDateString() === new Date(hoy - 86400000).toDateString() ? L10n.t("ayer") : d.toLocaleDateString(L10n.locale, "d MMM yyyy");
        return `${dia}, ${Qt.formatTime(d, "HH:mm")}`;
    }
}
