import QtQuick
import QtQuick.Effects
import Caelestia.Scheme
import qs.services
import qs.modules.nexus.fluent

// Mica: el fondo de pantalla muy desenfocado bajo un tinte. No mira las ventanas de detrás, así que se
// lee bien encima de cualquier cosa y, al ser una imagen fija, no gasta GPU.
Rectangle {
    id: root

    color: Fluent.mica
    clip: true

    Image {
        id: wall

        anchors.fill: parent
        anchors.margins: -60
        visible: false
        source: Fluent.transparency.enabled && /\.(png|jpe?g|webp|gif|bmp|avif|jxl)$/i.test(Wallpapers.current) ? `file://${Wallpapers.current}` : ""
        sourceSize: Qt.size(160, 90)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
    }

    MultiEffect {
        anchors.fill: wall
        visible: wall.status === Image.Ready
        source: wall
        blurEnabled: true
        blur: 1
        blurMax: 64
        blurMultiplier: 1.5
        saturation: 0.3
        autoPaddingEnabled: false
    }

    Rectangle {
        anchors.fill: parent
        visible: wall.status === Image.Ready
        color: Qt.alpha(Fluent.mica, Fluent.light ? 0.9 : 0.84)
    }
}
