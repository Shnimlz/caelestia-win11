import QtQuick
import qs.modules.launcher

// Icono de trazo fino, lo más parecido a Segoe Fluent Icons con la fuente que ya trae Caelestia
Text {
    property int size: 16

    color: Win11.text
    renderType: Text.NativeRendering
    font.family: "Material Symbols Rounded"
    font.pixelSize: size
    font.weight: Font.Light
}
