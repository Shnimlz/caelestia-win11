pragma Singleton

import QtQuick
import Quickshell
import qs.modules.launcher.services

// Los seis temas que se ofrecen en Inicio y Personalización: uno por familia, en su versión oscura
Singleton {
    readonly property var names: ["dynamic", "catppuccin", "tokyonight", "rosepine", "gruvbox", "nord", "dracula", "everforest"]
    readonly property var list: names.map(n => {
        const all = [...Schemes.list].filter(s => s.name === n);
        return all.find(s => /^(mocha|main|night|medium|default|tonalspot)$/.test(s.flavour)) ?? all[0];
    }).filter(s => s).slice(0, 6)
}
