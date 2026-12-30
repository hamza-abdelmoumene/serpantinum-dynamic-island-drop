pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.sdk
import qs as Shell
import "IslandMetrics.js" as Metrics

// Use the same usable output as the island, including reserved bar space.
// Only the background accepts input here, even if this overlay maps last.
PluginWindow {
    id: backdrop
    required property PluginWindow island
    required property Rectangle capsule
    required property DetachedPod leftSatellite
    required property DetachedPod rightSatellite
    required property bool armed
    signal pressed()

    // Fold on press, but keep the surface until Wayland delivers the release.
    // Otherwise Qt can treat the next right click as a two-button chord.
    visible: armed || catcher.pressed
    plugin: island.plugin
    screen: island.screen
    anchors { top: true; bottom: true; left: true; right: true }
    layer: "overlay"
    exclusiveZone: island.exclusiveZone
    WlrLayershell.namespace: "serpantinum-plugin-dynamic-island-dismiss"

    // On another display a fullscreen client can hide the compact island.
    readonly property bool obscured: island.suppressed || (visible && !island.expanded && Shell.Compositor.isFullscreenOn(screen))
    readonly property var origin: Metrics.frameOrigin(island, width, height)

    mask: Region {
        width: backdrop.width
        height: backdrop.height
        Region {
            intersection: Intersection.Subtract
            x: backdrop.origin.x + backdrop.capsule.x
            y: backdrop.origin.y + backdrop.capsule.y
            width: backdrop.obscured ? 0 : backdrop.capsule.width
            height: backdrop.capsule.height
            radius: backdrop.capsule.radius
        }
        Region {
            intersection: Intersection.Subtract
            x: backdrop.leftSatellite.margins.left
            y: backdrop.leftSatellite.margins.top
            width: !backdrop.obscured && backdrop.leftSatellite.shown ? backdrop.leftSatellite.width : 0
            height: backdrop.leftSatellite.height
        }
        Region {
            intersection: Intersection.Subtract
            x: backdrop.width - backdrop.rightSatellite.margins.right - width
            y: backdrop.rightSatellite.margins.top
            width: !backdrop.obscured && backdrop.rightSatellite.shown ? backdrop.rightSatellite.width : 0
            height: backdrop.rightSatellite.height
        }
    }
    MouseArea {
        id: catcher
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onPressed: backdrop.pressed()
    }
}
