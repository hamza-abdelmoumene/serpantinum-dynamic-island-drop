import QtQuick
import qs.sdk
import qs as Shell

// The middle of the very top edge of the screen, above the bar. Rest the pointer
// on it and a small tab peeks out; stay and the island drops.
PluginWindow {
    id: edge
    readonly property var m: plugin.main
    readonly property string output: screen ? screen.name : ""
    // Closed under the pointer: do not drop again until it has left the edge.
    property bool spent: false
    readonly property bool holding: hover.hovered || files.containsDrag
    onHoldingChanged: {
        if (!m) return;
        if (holding) m.held = output;
        else if (m.held === output) m.held = "";
    }

    layer: "top"
    exclusiveZone: -1
    anchors.top: true
    implicitWidth: Math.round(plugin.s(240))
    implicitHeight: 3

    function stop() {
        rest.stop();
        settle.stop();
        stay.stop();
    }
    function reset() {
        stop();
        if (m && m.peek === output) m.peek = "";
    }
    Component.onDestruction: reset()

    HoverHandler {
        id: hover
        onHoveredChanged: {
            edge.spent = hovered && !!edge.m && edge.m.retreating && edge.m.dismissed;
            edge.reset();
            if (hovered && !edge.spent && edge.m && !edge.m.expanded && !Shell.Compositor.isFullscreenOn(edge.screen)) rest.start();
        }
    }
    Timer {
        id: rest
        interval: 130
        onTriggered: {
            if (!edge.m.showTab(edge.output)) return;
            settle.start();
            stay.start();
        }
    }
    // Once the tab is out, before the drop.
    Timer {
        id: settle
        interval: 240
        onTriggered: edge.m.warmUp()
    }
    Timer {
        id: stay
        interval: 360
        onTriggered: edge.m.drop(edge.output)
    }
    TapHandler {
        onTapped: {
            edge.stop();
            if (edge.m.expanded || edge.m.showTab(edge.output)) edge.m.drop(edge.output);
        }
    }
    DropArea {
        id: files
        anchors.fill: parent
        enabled: !!edge.m && edge.m.shelfEnabled && !edge.m.dragging
        // The panel opens under the pointer and takes the files itself.
        onEntered: drag => {
            drag.accepted = drag.hasUrls && !!(drag.supportedActions & Qt.CopyAction);
            if (!drag.accepted) return;
            drag.accept(Qt.CopyAction);
            if (edge.m.showTab(edge.output)) edge.m.drop(edge.output);
        }
        onDropped: drop => {
            if (edge.m.addFiles(drop.urls || [])) drop.accept(Qt.CopyAction);
        }
    }
}
