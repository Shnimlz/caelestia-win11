pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config

// Idioma de lo que añaden estos dots. Los textos están escritos en español en el propio código y un paquete
// de idioma (`idiomas/<código>.json`) los traduce:
//     L10n.t("Fuentes instaladas (%1)").arg(n)
// El resto del shell usa `Tr`, con los textos en inglés; el mismo paquete trae los dos catálogos
// (`dots` y `shell`). Si a un idioma le falta un texto nuestro, sale en inglés antes que en español.
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"}/caelestia/idiomas`
    readonly property string system: Qt.locale().name.split("_")[0]
    // Vacío: el del sistema
    readonly property string chosen: GlobalConfig.general.language
    readonly property string language: chosen ? chosen.split(/[_-]/)[0] : system
    readonly property var locale: Qt.locale(chosen || Qt.locale().name)

    readonly property var words: parse(pack.text())
    readonly property var english: language === "es" || language === "en" ? ({}) : parse(fallback.text())

    function parse(text: string): var {
        if (!text)
            return {};
        try {
            return JSON.parse(text).dots ?? {};
        } catch (e) {
            console.warn("Paquete de idioma dañado:", e);
            return {};
        }
    }

    function t(text: string): string {
        return words[text] || english[text] || text;
    }

    // Singular y plural: L10n.n(3, "%1 aplicación", "%1 aplicaciones")
    function n(count: int, one: string, many: string): string {
        return t(count === 1 ? one : many).arg(count);
    }

    // Número con decimales al modo del idioma: 0,3 o 0.3
    function num(value: real, decimals = 1): string {
        return Number(value).toLocaleString(locale, "f", decimals);
    }

    function set(code: string): void {
        GlobalConfig.general.language = code;
    }

    FileView {
        id: pack

        path: root.language === "es" ? "" : `${root.dir}/${root.language}.json`
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: fallback

        path: root.language === "es" || root.language === "en" ? "" : `${root.dir}/en.json`
        blockLoading: true
        printErrors: false
    }
}
