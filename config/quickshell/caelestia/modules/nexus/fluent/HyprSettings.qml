pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.utils

// Ajustes de Hyprland que cambia Configuración. Se aplican al momento con `hyprctl eval` y se guardan en
// ~/.config/caelestia/hypr-settings.json; de ahí sale hypr-settings.lua, que hypr-user.lua carga al final.
// Lo que no se ha tocado aquí no se escribe: manda la configuración del usuario.
Singleton {
    id: root

    property var data: ({})
    property bool ready
    readonly property string base: `${Paths.config}/hypr-settings`

    // Daltonismo: matrices de Machado (2009) en RGB lineal, por filas. Se simula lo que se pierde y ese error
    // se pasa a los canales que sí se distinguen.
    readonly property var blindness: ({
            protanopia: "0.152286,1.052583,-0.204868, 0.114503,0.786281,0.099216, -0.003882,-0.048116,1.051998",
            deuteranopia: "0.367322,0.860646,-0.227968, 0.280085,0.672501,0.047413, -0.011820,0.042940,0.968881",
            tritanopia: "1.255528,-0.076749,-0.178779, -0.078411,0.930809,0.147602, 0.004733,0.691367,0.303900"
        })

    function get(path: string, fallback = undefined): var {
        let node = data;
        for (const key of path.split("."))
            node = node?.[key];
        return node ?? fallback;
    }

    // Guarda y aplica. Con `value` undefined vuelve a mandar la configuración del usuario.
    function set(path: string, value: var): void {
        const next = JSON.parse(JSON.stringify(data));
        const keys = path.split(".");
        let node = next;
        for (const key of keys.slice(0, -1)) {
            if (!node[key])
                node[key] = {};
            node = node[key];
        }
        if (value === undefined)
            delete node[keys[keys.length - 1]];
        else
            node[keys[keys.length - 1]] = value;
        data = next;
        write();
        const code = lua(keys[0]);
        if (code)
            run(code);
    }

    function run(code: string): void {
        Quickshell.execDetached(["hyprctl", "eval", code]);
    }

    function num(v: var): string {
        return String(Number(v));
    }

    function str(v: var): string {
        return JSON.stringify(String(v));
    }

    function monitorLua(name: string, m: var): string {
        return `hl.monitor({ output = ${str(name)}, mode = ${str(m.mode)}, position = ${str(m.position)}, scale = ${num(m.scale)}, transform = ${num(m.transform ?? 0)} })`;
    }

    // El código de una parte de los ajustes, o de todos
    function lua(part = ""): string {
        const out = [];
        const want = p => (!part || part === p) && data[p];
        if (want("monitors"))
            for (const [name, m] of Object.entries(data.monitors))
                out.push(monitorLua(name, m));
        if (want("input")) {
            const i = data.input;
            const f = [];
            if (i.layout)
                f.push(`kb_layout = ${str(i.layout)}`);
            if (i.repeatRate)
                f.push(`repeat_rate = ${num(i.repeatRate)}`);
            if (i.repeatDelay)
                f.push(`repeat_delay = ${num(i.repeatDelay)}`);
            if (i.numlock !== undefined)
                f.push(`numlock_by_default = ${!!i.numlock}`);
            if (f.length > 0)
                out.push(`hl.config({ input = { ${f.join(", ")} } })`);
        }
        if (want("mouse")) {
            const m = data.mouse;
            const f = [`sensitivity = ${num(m.sensitivity ?? 0)}`, `accel_profile = ${str(m.accel ? "adaptive" : "flat")}`, `natural_scroll = ${!!m.natural}`, `scroll_factor = ${num(m.scroll ?? 1)}`];
            out.push(`hl.config({ input = { ${[...f, `left_handed = ${!!m.left}`].join(", ")} } })`);
            for (const name of m.devices ?? [])
                out.push(`hl.device({ name = ${str(name)}, ${f.join(", ")}, left_handed = ${!!m.left} })`);
        }
        // Variables para lo que se abra a partir de ahora; vacía, como si no estuviera
        if (want("env"))
            for (const [name, v] of Object.entries(data.env))
                if (/^\w+$/.test(name) && (v || part)) // al arrancar, las vacías ni se nombran
                    out.push(`hl.env(${str(name)}, ${str(v)})`);
        if (want("game") && data.game.vrr !== undefined)
            out.push(`hl.config({ misc = { vrr = ${num(data.game.vrr)} } })`);
        // Botones del mouse y teclas con otra función
        if (want("keys"))
            for (const [key, k] of Object.entries(data.keys)) {
                out.push(`hl.unbind(${str(key)})`);
                const act = action(k);
                if (act)
                    out.push(`hl.bind(${str(key)}, ${act}, { repeating = ${/^caelestia:volume/.test(k.do)} })`);
            }
        if (want("windows")) {
            const w = data.windows;
            for (const [app, on] of Object.entries(w.bars ?? {}))
                out.push(`require("ventanas").bar(${str(app)}, ${!!on})`);
            if (["normal", "hybrid", "windows"].includes(w.mode))
                out.push(`require("ventanas").set(${str(w.mode)})`);
            if (w.wobble !== undefined)
                out.push(`hl.config({ decoration = { wobble = { enabled = ${!!w.wobble} } } })`);
            if (w.animations !== undefined)
                out.push(`hl.config({ animations = { enabled = ${!!w.animations} } })`);
            if (w.snap !== undefined)
                out.push(`hl.config({ general = { snap = { enabled = ${!!w.snap} } } })`);
            if (w.layout)
                out.push(`hl.config({ general = { layout = ${str(w.layout)} } })`);
        }
        if (want("cursor") && data.cursor.size)
            out.push(`hl.exec_cmd("hyprctl setcursor " .. ${str(data.cursor.theme || "default")} .. " ${num(data.cursor.size)}")`);
        if (want("screen"))
            out.push(`hl.config({ decoration = { screen_shader = ${str(shaderNeeded() ? `${base}.frag` : "")} } })`);
        return out.join("\n");
    }

    // `do`: caelestia:<atajo> | combo:<MODS>|<tecla> | app:<orden en JSON> | none | "" (como venía)
    function action(k: var): string {
        const [kind, ...rest] = String(k.do ?? "").split(":");
        const arg = rest.join(":");
        if (kind === "caelestia")
            return `hl.dsp.global(${str(k.do)})`;
        if (kind === "combo")
            return `hl.dsp.send_shortcut({ mods = ${str(arg.split("|")[0])}, key = ${str(arg.split("|")[1])}, window = "activewindow" })`;
        if (kind === "app")
            return `hl.dsp.exec_cmd(${str(JSON.parse(arg).map(a => `'${a.replace(/'/g, "'\\''")}'`).join(" "))})`;
        return kind === "none" ? "hl.dsp.no_op()" : "";
    }

    function shaderNeeded(): bool {
        const s = data.screen;
        return !!s && (!!s.night || !!s.filter);
    }

    function shader(): string {
        const s = data.screen ?? {};
        const k = Math.max(0, Math.min(1, s.strength ?? 0.5));
        const lines = [];
        if (s.filter === "invertir")
            lines.push("c = 1.0 - c;");
        else if (s.filter === "gris")
            lines.push("c = vec3(dot(c, vec3(0.2126, 0.7152, 0.0722)));");
        else if (blindness[s.filter])
            lines.push("vec3 l = pow(c, vec3(2.2));", `vec3 e = l - l * mat3(${blindness[s.filter]});`, `l += e * mat3(${s.filter === "tritanopia" ? "1.0,0.0,0.7, 0.0,1.0,0.7, 0.0,0.0,0.0" : "0.0,0.0,0.0, 0.7,1.0,0.0, 0.7,0.0,1.0"});`, "c = pow(clamp(l, 0.0, 1.0), vec3(1.0 / 2.2));");
        if (s.night)
            lines.push(`c *= vec3(1.0, ${(1 - 0.32 * k).toFixed(3)}, ${(1 - 0.68 * k).toFixed(3)});`);
        return `#version 300 es
// Generado por Configuración: luz nocturna y filtros de color
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
layout(location = 0) out vec4 fragColor;
void main() {
    vec4 px = texture(tex, v_texcoord);
    vec3 c = px.rgb;
    ${lines.join("\n    ")}
    fragColor = vec4(c, px.a);
}
`;
    }

    function write(): void {
        // El sombreador va primero: Hyprland lo lee en cuanto se aplica
        if (shaderNeeded())
            frag.setText(shader());
        json.setText(`${JSON.stringify(data, null, 4)}\n`);
        luaFile.setText(`-- Generado por Configuración (modules/nexus). Se reescribe al cambiar un ajuste; para lo tuyo usa\n-- hypr-user.lua. Bórralo, junto con hypr-settings.json, para volver a los valores de tu configuración.\n${lua()}\n`);
    }

    FileView {
        id: json

        path: `${root.base}.json`
        printErrors: false
        blockWrites: true
        onLoaded: {
            try {
                root.data = JSON.parse(text());
            } catch (e) {
                console.warn("Configuración: hypr-settings.json no es válido");
            }
            root.ready = true;
        }
        onLoadFailed: root.ready = true
    }

    FileView {
        id: luaFile

        path: `${root.base}.lua`
        printErrors: false
        blockWrites: true
        preload: false
    }

    FileView {
        id: frag

        path: `${root.base}.frag`
        printErrors: false
        blockWrites: true
        preload: false
    }
}
