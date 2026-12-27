import QtQuick
import qs.modules.nexus.fluent

// Tarjeta de ajustes. En Windows 11 cada una va suelta, así que `first` y `last` ya no redondean nada.
Rectangle {
    property bool first
    property bool last

    color: Fluent.card
    radius: Fluent.radius
    border.width: 1
    border.color: Fluent.cardStroke
}
