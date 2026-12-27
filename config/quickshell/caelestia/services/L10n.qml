pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Config
import "../qml/Caelestia/I18n/ts.js" as Ts

// Idioma de lo que añaden estos dots. Los textos están escritos en español en el código:
//     L10n.t("Fuentes instaladas (%1)").arg(n)
// El inglés viene siempre (`idiomas/en.xml`) y es lo que sale si no hay otra cosa. Los demás se descargan en
// Configuración > Idioma y región; el español no trae estos textos porque son los del código, solo los de Caelestia.
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"}/caelestia/idiomas`
    readonly property string system: Qt.locale().name.split("_")[0]
    // Vacío: el del sistema
    readonly property string chosen: GlobalConfig.general.language
    readonly property string wanted: (chosen || system).split(/[_-]/)[0]
    // Sin su paquete no hay traducción: inglés
    readonly property string language: wanted !== "en" && pack.text() ? wanted : "en"
    readonly property var locale: Qt.locale(chosen || (language === system ? Qt.locale().name : language))

    readonly property var words: language === "es" ? ({}) : Ts.parse(pack.text(), "dots")
    readonly property var english: language === "es" ? ({}) : Ts.parse(base.text(), "dots")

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

        path: root.wanted === "en" ? "" : `${root.dir}/${root.wanted}.xml`
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: base

        path: Quickshell.shellPath("idiomas/en.xml")
        blockLoading: true
    }
}
