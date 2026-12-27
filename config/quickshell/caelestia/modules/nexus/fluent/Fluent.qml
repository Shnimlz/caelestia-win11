pragma Singleton

import QtQuick
import Quickshell
import Caelestia.Config
import qs.services

// Colores, medidas y tipografía de Configuración de Windows 11 (WinUI 3, escala 100 %). Sigue el modo
// claro u oscuro de Caelestia y usa su color primario como color de énfasis.
Singleton {
    id: root

    readonly property bool light: Colours.light

    // Fondos
    readonly property color mica: light ? "#f3f3f3" : "#202020"
    readonly property color solid: light ? "#ffffff" : "#2b2b2b"
    readonly property color flyout: light ? "#fbfbfb" : "#2c2c2c"
    readonly property color flyoutStroke: light ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(0, 0, 0, 0.38)
    readonly property color card: light ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(1, 1, 1, 0.051)
    readonly property color cardHover: light ? Qt.rgba(0.976, 0.976, 0.976, 0.5) : Qt.rgba(1, 1, 1, 0.0837)
    readonly property color cardPressed: light ? Qt.rgba(0.976, 0.976, 0.976, 0.3) : Qt.rgba(1, 1, 1, 0.0326)
    readonly property color cardStroke: light ? Qt.rgba(0, 0, 0, 0.0578) : Qt.rgba(0, 0, 0, 0.13)
    readonly property color cardInner: light ? Qt.rgba(0.965, 0.965, 0.965, 0.5) : Qt.rgba(1, 1, 1, 0.0326)
    readonly property color divider: light ? Qt.rgba(0, 0, 0, 0.0803) : Qt.rgba(1, 1, 1, 0.0837)

    // Relleno sutil: filas y botones sin fondo
    readonly property color hover: light ? Qt.rgba(0, 0, 0, 0.0373) : Qt.rgba(1, 1, 1, 0.0605)
    readonly property color pressed: light ? Qt.rgba(0, 0, 0, 0.0241) : Qt.rgba(1, 1, 1, 0.0419)

    // Controles: botones, listas desplegables, campos
    readonly property color control: light ? Qt.rgba(1, 1, 1, 0.7) : Qt.rgba(1, 1, 1, 0.0605)
    readonly property color controlHover: light ? Qt.rgba(0.976, 0.976, 0.976, 0.5) : Qt.rgba(1, 1, 1, 0.0837)
    readonly property color controlPressed: light ? Qt.rgba(0.976, 0.976, 0.976, 0.3) : Qt.rgba(1, 1, 1, 0.0326)
    readonly property color controlDisabled: light ? Qt.rgba(0.976, 0.976, 0.976, 0.3) : Qt.rgba(1, 1, 1, 0.0419)
    readonly property color controlFocused: light ? "#ffffff" : Qt.rgba(0.118, 0.118, 0.118, 0.7)
    readonly property color controlStroke: light ? Qt.rgba(0, 0, 0, 0.0578) : Qt.rgba(1, 1, 1, 0.0698)
    readonly property color controlEdge: light ? Qt.rgba(0, 0, 0, 0.1622) : Qt.rgba(1, 1, 1, 0.0931)
    readonly property color strongStroke: light ? Qt.rgba(0, 0, 0, 0.4458) : Qt.rgba(1, 1, 1, 0.5442)
    readonly property color thumb: light ? "#ffffff" : "#454545"

    readonly property color text: light ? Qt.rgba(0, 0, 0, 0.8956) : "#ffffff"
    readonly property color text2: light ? Qt.rgba(0, 0, 0, 0.6063) : Qt.rgba(1, 1, 1, 0.786)
    readonly property color text3: light ? Qt.rgba(0, 0, 0, 0.4458) : Qt.rgba(1, 1, 1, 0.5442)
    readonly property color textDisabled: light ? Qt.rgba(0, 0, 0, 0.3614) : Qt.rgba(1, 1, 1, 0.3628)

    readonly property color accent: Colours.palette.m3primary
    readonly property color onAccent: Colours.palette.m3onPrimary
    readonly property color accentHover: Qt.alpha(accent, 0.9)
    readonly property color accentPressed: Qt.alpha(accent, 0.8)
    readonly property color accentDisabled: light ? Qt.rgba(0, 0, 0, 0.2169) : Qt.rgba(1, 1, 1, 0.1581)

    // Estados
    readonly property color success: light ? "#0f7b0f" : "#6ccb5f"
    readonly property color caution: light ? "#9d5d00" : "#fce100"
    readonly property color critical: light ? "#c42b1c" : "#ff99a4"
    readonly property color successBack: light ? "#dff6dd" : "#393d1b"
    readonly property color cautionBack: light ? "#fff4ce" : "#433519"
    readonly property color criticalBack: light ? "#fde7e9" : "#442726"

    // Medidas
    readonly property int radius: 4
    readonly property int overlayRadius: 8
    readonly property int rowHeight: 68
    readonly property int controlHeight: 32

    // Curvas de WinUI
    readonly property int fast: 83
    readonly property int normal: 167
    readonly property int slow: 250

    readonly property string family: {
        const installed = Qt.fontFamilies();
        return ["Segoe UI Variable Text", "Segoe UI", "Selawik", "Open Sans", "Noto Sans"].find(f => installed.includes(f)) ?? "sans-serif";
    }
    readonly property real fontScale: GlobalConfig.appearance.font.scale

    function font(size: real, weight = Font.Normal): font {
        return Qt.font({
            family: root.family,
            pixelSize: Math.round(size * root.fontScale),
            weight: weight
        });
    }

    // --- La misma forma que `Colours`, para que las páginas de Caelestia tomen estos colores ---------
    readonly property var transparency: Colours.transparency
    readonly property QtObject palette: QtObject {
        readonly property color m3primary: root.accent
        readonly property color m3onPrimary: root.onAccent
        readonly property color m3primaryContainer: root.control
        readonly property color m3onPrimaryContainer: root.text
        readonly property color m3secondary: root.accent
        readonly property color m3onSecondary: root.onAccent
        readonly property color m3secondaryContainer: root.control
        readonly property color m3onSecondaryContainer: root.text
        readonly property color m3tertiary: root.caution
        readonly property color m3onTertiary: root.light ? "#ffffff" : "#000000"
        readonly property color m3tertiaryContainer: root.hover
        readonly property color m3onTertiaryContainer: root.text
        readonly property color m3error: root.critical
        readonly property color m3onError: root.light ? "#ffffff" : "#000000"
        readonly property color m3errorContainer: root.criticalBack
        readonly property color m3onErrorContainer: root.text
        readonly property color m3surface: root.mica
        readonly property color m3onSurface: root.text
        readonly property color m3onSurfaceVariant: root.text2
        readonly property color m3surfaceContainerLowest: root.control
        readonly property color m3surfaceContainerLow: root.card
        readonly property color m3surfaceContainer: root.card
        readonly property color m3surfaceContainerHigh: root.control
        readonly property color m3surfaceContainerHighest: root.flyout
        readonly property color m3outline: root.text2
        readonly property color m3outlineVariant: root.text3
        readonly property color m3scrim: "#000000"
    }
    readonly property QtObject tPalette: palette

    function layer(c: color, layer: var): color {
        return c;
    }

    function setMode(mode: string): void {
        Colours.setMode(mode);
    }
}
