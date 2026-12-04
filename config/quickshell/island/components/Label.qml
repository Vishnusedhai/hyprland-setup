import QtQuick
import qs.services

// Text in the UI font.
Text {
    property real size: 13
    property bool bold: false
    font.family: Theme.font
    font.pixelSize: size
    font.weight: bold ? Font.DemiBold : Font.Normal
    color: Theme.fgSurface
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
}
