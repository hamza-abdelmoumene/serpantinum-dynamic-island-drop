import QtQuick
import Quickshell
import qs.sdk

PluginWindow {
    id: pod
    required property var island
    required property string group
    readonly property var d: island.d
    readonly property bool leftSide: group === "leftPod"
    plugin: island.plugin
    screen: island.screen
    layer: "top"
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        left: pod.leftSide
        right: !pod.leftSide
    }
    readonly property bool shown: !island.docked && !island.dock && d.designed && !island.expanded && !island.m.sessionLocked && strip.list.length > 0
    visible: shown || background.opacity > 0
    implicitWidth: Math.min(island.screenW, strip.implicitWidth + island.u(24))
    implicitHeight: island.u(d.compactHeight)
    margins {
        left: leftSide ? Math.min(d.leftX, Math.max(0, island.screenW - implicitWidth)) : 0
        right: !leftSide ? Math.min(d.rightX, Math.max(0, island.screenW - implicitWidth)) : 0
        top: Math.min(leftSide ? d.leftY : d.rightY, Math.max(0, island.screenH - implicitHeight))
    }
    mask: Region {
        item: background
        radius: background.radius
    }
    CapsuleSurface {
        id: background
        anchors.fill: parent
        radius: Math.min(width / 2, height / 2, pod.d.customCorners ? pod.island.u(pod.d.radius) : pod.island.corner)
        design: pod.d
        fill: pod.d.bg || pod.plugin.theme[pod.island.m.inheritTheme ? "base" : pod.island.m.option("background")]
        opacity: pod.shown ? 1 : 0
        scale: .88 + .12 * opacity
        Behavior on opacity {
            NumberAnimation {
                duration: pod.d.animatePods ? pod.island.ms : 0
                easing.type: Easing.OutCubic
            }
        }
        StudioStrip {
            id: strip
            anchors.fill: parent
            anchors.leftMargin: pod.island.u(10)
            anchors.rightMargin: anchors.leftMargin
            m: pod.island.m
            group: pod.group
            d: pod.d
            onActivate: key => pod.island.activatePart(key)
        }

    }
}
