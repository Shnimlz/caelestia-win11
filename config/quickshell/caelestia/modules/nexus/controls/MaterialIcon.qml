import QtQuick
import Caelestia.Config
import qs.modules.nexus.fluent

// Icono de trazo fino, lo más cercano a Segoe Fluent Icons. `size` en píxeles; `fontStyle` es la forma
// de Caelestia, que siguen usando sus páginas.
StyledText {
    property real fill: 0
    property int grade: 0
    property real size: 0
    property int weight: Font.Light
    property font fontStyle: Tokens.font.icon.medium

    font: size > 0 ? Qt.font({
        family: "Material Symbols Rounded",
        pixelSize: size,
        weight: weight
    }) : Qt.font({
        family: "Material Symbols Rounded",
        pointSize: fontStyle.pointSize,
        weight: weight
    })
}
