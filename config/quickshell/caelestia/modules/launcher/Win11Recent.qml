pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import qs.services

// Archivos recientes del sistema: el mismo registro que usan los diálogos de abrir y guardar.
Singleton {
    id: root

    property var files: []

    function decode(s: string): string {
        return s.replace(/&(amp|lt|gt|quot|apos);/g, (_, e) => ({
                    amp: "&",
                    lt: "<",
                    gt: ">",
                    quot: "\"",
                    apos: "'"
                })[e]);
    }

    function icon(mime: string): string {
        const kind = mime.split("/")[0];
        for (const name of [mime.replace("/", "-"), mime === "inode/directory" ? "folder" : "", `${kind}-x-generic`, "text-x-generic"]) {
            const path = name ? Quickshell.iconPath(name, true) : "";
            if (path)
                return path;
        }
        return "";
    }

    function parse(xml: string): var {
        const out = [];
        const re = /<bookmark href="(file:[^"]+)"[^>]*?modified="([^"]+)" visited="([^"]+)">([\s\S]*?)<\/bookmark>/g;
        let m;
        while ((m = re.exec(xml)) !== null) {
            const stamp = m[2] > m[3] ? m[2] : m[3];
            const path = decodeURIComponent(root.decode(m[1]).replace(/^file:\/\//, ""));
            out.push({
                path: path,
                name: path.replace(/\/$/, "").split("/").pop(),
                mime: (m[4].match(/mime-type type="([^"]+)"/) ?? [])[1] ?? "",
                // El motor de JS solo entiende milisegundos
                date: new Date(stamp.replace(/(\.\d{3})\d*Z$/, "$1Z"))
            });
        }
        out.sort((a, b) => b.date - a.date);
        // Los temporales de otros programas no son «documentos» y los borrados no se pueden abrir
        const shown = [];
        for (const f of out) {
            if (shown.length >= 60)
                break;
            if (f.name && f.mime !== "inode/directory" && !f.path.startsWith("/tmp/") && CUtils.fileExists(f.path))
                shown.push(Object.assign(f, {
                    icon: root.icon(f.mime)
                }));
        }
        return shown;
    }

    function open(file: var): void {
        Quickshell.execDetached(["xdg-open", file.path]);
    }

    function openFolder(file: var): void {
        Quickshell.execDetached(["xdg-open", file.path.replace(/\/[^/]*$/, "") || "/"]);
    }

    FileView {
        path: `${Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`}/recently-used.xbel`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.files = root.parse(text())
    }
}
