import QtQuick
import qs.reusables

Item {
    id: surface
    required property var design
    required property color fill
    required property real radius
    // Over the bar, its clock and icons must not shine through.
    property bool solid: false
    readonly property color paint: solid ? fill : Qt.alpha(surface.fill, surface.design.opacity / 100)
    Loader {
        anchors.fill: parent
        active: surface.design.frost > 0 && surface.visible
        sourceComponent: WallpaperBlur {
            radius: surface.radius
            standalone: true
            alwaysOn: true
            blurStrength: surface.design.frost / 60
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: surface.radius
        color: surface.paint
    }
}
