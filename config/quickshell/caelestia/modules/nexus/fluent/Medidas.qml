pragma Singleton

import QtQuick
import Quickshell

// Tamaños y fechas en español
Singleton {
    function bytes(n: real): string {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (n >= 1000 && i < u.length - 1) {
            n /= 1000;
            i++;
        }
        return `${n.toLocaleString(Qt.locale("es_MX"), "f", n < 10 && i > 1 ? 1 : 0)} ${u[i]}`;
    }

    function gib(n: real): string {
        return `${(n / 1073741824).toLocaleString(Qt.locale("es_MX"), "f", 1)} GB`;
    }

    function date(ms: real): string {
        return new Date(ms).toLocaleDateString(Qt.locale("es_ES"), "d 'de' MMMM 'de' yyyy");
    }

    function dateTime(ms: real): string {
        const d = new Date(ms);
        const hoy = new Date();
        const dia = d.toDateString() === hoy.toDateString() ? "hoy" : d.toDateString() === new Date(hoy - 86400000).toDateString() ? "ayer" : d.toLocaleDateString(Qt.locale("es_ES"), "d MMM yyyy");
        return `${dia}, ${Qt.formatTime(d, "HH:mm")}`;
    }
}
