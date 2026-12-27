pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import Caelestia.Config
import Caelestia.I18n

// Sustituye al `Tr` de Caelestia, que solo admite catálogos metidos en su binario (y no trae ninguno). Este lee
// el paquete de idioma instalado: `~/.local/share/caelestia/idiomas/<código>.json`, parte `shell`. Las claves son
// los textos en inglés; «texto|contexto» gana a «texto», y un plural es una lista [uno, varios].
TranslatorInternal {
    id: root

    readonly property string chosen: GlobalConfig.general.language || Qt.locale().name
    readonly property string code: chosen.split(/[_-]/)[0]
    readonly property var locale: Qt.locale(chosen)
    readonly property var words: {
        const text = code === "en" ? "" : pack.text();
        if (!text)
            return {};
        try {
            return JSON.parse(text).shell ?? {};
        } catch (e) {
            console.warn("Paquete de idioma dañado:", e);
            return {};
        }
    }
    readonly property FileView pack: FileView {
        path: root.code === "en" ? "" : `${Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share"}/caelestia/idiomas/${root.code}.json`
        blockLoading: true
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
    }

    function look(text: string, context: string): var {
        return (context && words[`${text}|${context}`]) || words[text];
    }

    function one(text: string, context: string): string {
        const w = look(text, context);
        return (Array.isArray(w) ? w[0] : w) || _tr(text, context, false);
    }

    function many(text: string, plural: string, n: int, context: string): string {
        const w = look(text, context);
        if (!w)
            return _trN(text, plural, n, context);
        const more = look(plural, context) || w;
        return (Array.isArray(w) ? w[n === 1 ? 0 : 1] : n === 1 ? w : more).replace(/%L?n/g, n);
    }

    // Textos que vienen marcados desde C++: \x01 {arg \x02} [contexto \x04] texto [\x03 plural \x03 n]
    function marked(text: string): string {
        let body = text.slice(1);
        let args = [];
        const a = body.lastIndexOf("\x02");
        if (a >= 0) {
            args = body.slice(0, a).split("\x02");
            body = body.slice(a + 1);
        }
        let context = "";
        const c = body.indexOf("\x04");
        if (c >= 0) {
            context = body.slice(0, c);
            body = body.slice(c + 1);
        }
        const parts = body.split("\x03");
        let out = parts.length > 2 ? many(parts[0], parts[1], Number(parts[2]), context) : one(parts[0], context);
        for (const arg of args)
            out = out.arg(arg.startsWith("\x01") ? marked(arg) : arg);
        return out;
    }

    function formatDateTime(date: date, fmt: var): string {
        return date.toLocaleString(locale, fmt);
    }

    function tr(text: string): string {
        return !text ? "" : text.startsWith("\x01") ? marked(text) : one(text, "");
    }

    function trCtx(text: string, context: string): string {
        return !text ? "" : text.startsWith("\x01") ? marked(text) : one(text, context);
    }

    function trN(text: string, plural: string, n: int): string {
        return !text ? "" : many(text, plural, n, "");
    }

    function trCtxN(text: string, plural: string, n: int, context: string): string {
        return !text ? "" : many(text, plural, n, context);
    }

    function trMarked(text: string): string {
        return text.startsWith("\x01") ? marked(text) : text;
    }
}
