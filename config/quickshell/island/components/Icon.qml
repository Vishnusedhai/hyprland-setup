import QtQuick
import qs.services

// Material Design icon by code point (Theme.ic.*), via Symbols Nerd Font.
Text {
    property int cp: 0
    property real size: 18

    text: cp > 0 ? String.fromCodePoint(cp) : ""
    font.family: Theme.fontIcon
    font.pixelSize: size
    color: Theme.fgSurface
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
