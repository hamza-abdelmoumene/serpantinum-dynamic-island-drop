pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.sdk
import "Studio.js" as Design

ColumnLayout {
    id: root
    required property var plugin
    required property var m
    required property bool atBottom
    required property bool showBars
    required property bool showTrack
    required property int available
    required property int ms
    required property bool panelExpanded
    required property bool configuring
    readonly property bool tools: !configuring && m.page !== "player"
    property bool choosing: false
    readonly property PreferencesView settingsView: settingsLoader.item as PreferencesView
    readonly property ChatPanel chatPanel: toolLoader.item as ChatPanel
    readonly property NotesPanel notesPanel: toolLoader.item as NotesPanel
    readonly property bool menuOpen: {
        if (configuring) return !!settingsView && settingsView.menuOpen;
        if (tools) return !!chatPanel && (chatPanel.picking || chatPanel.choosingAccess);
        return showTrack && choosing;
    }
    function focusInput() {
        if (!panelExpanded || configuring || !m.keyboardRequest) return;
        if (chatPanel) chatPanel.focusInput();
        else if (notesPanel) notesPanel.focusInput();
    }
    signal reveal()
    signal pageMoved()
    function u(n) { return Math.round(plugin.s(n)); }
    onConfiguringChanged: choosing = false
    onShowTrackChanged: if (!showTrack) choosing = false
    Connections {
        target: root.m
        function onExpandedChanged() { if (!root.m.expanded) root.choosing = false; }
        function onPlayersChanged() { if (!root.m.players.length) root.choosing = false; }
    }
    spacing: u(11)

    RowLayout {
        id: header
        Layout.fillWidth: true
        spacing: root.u(3)
        Flickable {
            id: headerNav
            Layout.fillWidth: true
            Layout.minimumWidth: 1
            Layout.preferredHeight: navRow.implicitHeight
            clip: true
            contentWidth: navRow.implicitWidth
            contentHeight: navRow.implicitHeight
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentWidth > width
            function followTab() {
                if (!interactive) {contentX=0;return;}
                const item=navRow.children.find(c=>c.visible && c.selected);
                if (item) contentX=Math.max(0,Math.min(contentWidth-width,item.x+item.width/2-width/2));
            }
            onContentWidthChanged: Qt.callLater(followTab)
            Connections { target: root.m; function onPageChanged(){ Qt.callLater(headerNav.followTab); } }
            Row {
                id: navRow
                spacing: root.u(3)
        PluginButton {
            id: expandArea
            visible: root.configuring
            text: root.m.tr("settings")
            icon: "󰅁"
            accentColor: root.plugin.theme.surface0
            textColor: root.plugin.theme.text
            onClicked: root.m.back()
        }
        Repeater {
            model: root.m.visibleTabs.concat(root.m.shortcuts)
            PluginButton {
                id: pageButton
                required property var modelData
                readonly property bool selected: root.m.page === modelData.key
                readonly property string label: modelData.name || root.m.tr(modelData.key)
                visible: !root.configuring
                text: Design.tabLabel(root.m.design, selected, root.m.hasFiles, root.width >= root.u(420)) ? label : ""
                maxTextWidth: root.u(86)
                // Move adjacent tabs smoothly as the active label changes.
                clip: true
                Behavior on implicitWidth {
                    enabled: root.panelExpanded && root.ms > 0
                    NumberAnimation { duration: Math.round(root.ms * 0.72); easing.type: Easing.OutCubic }
                }
                readonly property bool branded: modelData.key==="chat" && !modelData.icon && root.m.ai.present
                icon: branded ? "　" : modelData.icon || Design.icons[modelData.key]
                BrandIcon {
                    visible: pageButton.branded
                    anchors.left: parent.left
                    anchors.leftMargin: pageButton.horizontalPadding
                    anchors.verticalCenter: parent.verticalCenter
                    brand: pageButton.branded ? root.m.ai.brand(root.m.ai.provider) : ""
                    ink: pageButton.textColor
                    size: pageButton.iconFontSize
                }
                iconFontSize: root.u(root.m.design.iconSize)
                textFontSize: root.u(root.m.design.fontSize - 1)
                implicitHeight: root.u(30)
                cornerRadius: root.plugin.theme.borderRadius
                horizontalPadding: root.u(6)
                accentColor: selected ? root.m.accent : root.m.buttonColor
                textColor: selected ? root.plugin.theme.crust : root.m.foreground
                Accessible.role: Accessible.PageTab
                Accessible.name: label
                Accessible.selected: selected
                Accessible.onPressAction: clicked()
                onClicked: {
                    root.choosing = false;
                    if (modelData.key==="shortcut") root.m.launch(modelData);
                    else root.m.showPage(modelData.key);
                }
            }
        }
            }
        }
        IconAction {
            visible: headerNav.interactive
            plugin: root.plugin
            size: root.u(22)
            icon: headerNav.atXEnd ? "󰅁" : "󰅂"
            label: root.m.tr("moreTabs")
            onClicked: headerNav.contentX=headerNav.atXEnd ? 0 : Math.min(headerNav.contentWidth-headerNav.width,headerNav.contentX+headerNav.width*0.75)
        }
        FileBadge {
            plugin: root.plugin
            visible: root.m.hasFiles && !root.configuring
            onShowShelf: root.reveal()
        }
        PluginButton {
            visible: root.configuring
            text: root.width >= root.u(350) ? root.m.tr("builder") : ""
            icon: "󰙀"
            horizontalPadding: root.u(10)
            accentColor: root.plugin.theme.surface0
            textColor: root.plugin.theme.text
            Accessible.name: root.m.tr("studio")
            onClicked: root.m.studio()
        }
        IconAction {
            id: settingsButton
            visible: !root.configuring
            plugin: root.plugin
            label: root.m.tr("settings")
            icon: "󰒓"
            size: root.u(28)
            onClicked: root.m.showSettings(false)
        }
        IconAction {
            id: expandButton
            plugin: root.plugin
            label: root.m.tr("collapse")
            icon: "󰅀"
            rotation: root.m.expanded !== root.atBottom ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: root.ms; easing.type: Easing.OutCubic } }
            size: root.u(28)
            onClicked: root.m.togglePanel()
        }
        IconAction {
            id: closeButton
            plugin: root.plugin
            label: root.m.tr("close")
            icon: "󰅖"
            size: root.u(28)
            onClicked: root.m.hide()
        }
    }
    ColumnLayout {
        id: body
        objectName: "islandPageBody"
        Layout.fillWidth: true
        spacing: root.spacing
        opacity: pageShift.alpha
        transform: PageSlide {
            id: pageShift
            position: !root.panelExpanded ? -1 : root.configuring ? root.m.visibleTabs.length : root.m.visibleTabs.findIndex(t=>t.key===root.m.page)
            distance: root.u(30)
            ms: root.ms
            onPositionChanged: root.pageMoved()
        }
        Loader {
            id: settingsLoader
            objectName: "islandSettingsLoader"
            Layout.fillWidth: true
            active: root.configuring
            visible: active
            sourceComponent: PreferencesView {
                plugin: root.plugin
                limit: root.available - root.u(86)
            }
        }

        Loader {
            // IslandLayer owns the entrance. Destroy private views as soon as
            // their screen closes instead of retaining a second animated copy.
            id: toolLoader
            onLoaded: if (root.m.keyboardRequest) Qt.callLater(root.focusInput)
            objectName: "islandToolLoader"
            Layout.fillWidth: true
            active: root.tools && (root.panelExpanded || root.m.warm) && root.m.pageAvailable
            visible: active
            sourceComponent: root.m.page === "timer" ? clockView :
                root.m.page === "translate" ? textView : root.m.page === "notes" ? noteView :
                root.m.page === "calendar" ? agendaView : root.m.page === "phone" ? phoneView :
                root.m.page === "tasks" ? tasksView : root.m.page === "notice" ? noticeView :
                root.m.page === "chat" ? chatView : null
        }
        Component { id: tasksView; LivePanel { m: root.m; limit: root.available - root.u(70) } }
        Component { id: clockView; ClockPanel { m: root.m } }
        Component { id: textView; TextPanel { m: root.m } }
        Component { id: phoneView; PhonePanel { m: root.m; limit: root.available - root.u(70) } }
        Component { id: noticeView; MessagePanel { m: root.m; limit: root.available - root.u(70) } }
        Component { id: noteView; NotesPanel { m: root.m; limit: root.available - root.u(70) } }
        Component { id: agendaView; AgendaPanel { m: root.m; limit: root.available - root.u(70) } }
        Component { id: chatView; ChatPanel { m: root.m; limit: root.available - root.u(70) } }
        PluginText {
            visible: root.m.pageAvailable && !root.configuring && !root.tools && !root.showTrack
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: root.m.tr("silentPlayer")
            color: root.m.secondary
        }
        ColumnLayout {
            id: detail
            Layout.fillWidth: true
            visible: root.m.pageAvailable && !root.configuring && !root.tools && root.showTrack
            spacing: root.u(10)
            RowLayout {
                id: track
                Layout.fillWidth: true
                spacing: root.u(14)
                Cover {
                    visible: root.m.option("showCover") && root.width >= root.u(220)
                    plugin: root.plugin
                    url: visible && root.visible ? root.m.cover : ""
                    Layout.preferredWidth: root.u(72)
                    Layout.preferredHeight: Layout.preferredWidth
                }
                ColumnLayout {
                    spacing: root.u(2)
                    Layout.fillWidth: true
                    PluginText {
                        id: fullTitle
                        color: root.m.foreground
                        onTextChanged: if (visible && root.ms) titleEnter.restart()
                        ParallelAnimation {
                            id: titleEnter
                            NumberAnimation { target: fullTitle; property: "opacity"; from: 0.2; to: 1; duration: root.ms; easing.type: Easing.OutQuad }
                            NumberAnimation { target: titleRise; property: "y"; from: root.u(6); to: 0; duration: root.ms; easing.type: Easing.OutCubic }
                        }
                        transform: Translate { id: titleRise }
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        font.pixelSize: root.u(17)
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        text: root.m.title || root.m.sourceName
                    }
                    PluginText {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        font.pixelSize: root.u(12)
                        color: root.m.secondary
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        text: root.m.subtitle || root.m.tr(root.m.playing ? "playing" : "paused")
                    }
                }
                SpectrumBars {
                    plugin: root.plugin
                    active: root.showBars && root.width >= root.u(260)
                    visible: active
                    Layout.preferredHeight: root.u(32)
                }
            }
            PluginButton {
                id: sourceButton
                visible: root.showTrack && root.m.players.length > 0
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                accentColor: root.plugin.theme.surface0
                textColor: root.plugin.theme.text
                icon: root.choosing ? "󰅃" : "󰅀"
                text: (root.m.selected ? "" : root.m.tr("auto") + " · ") + root.m.sourceName
                Accessible.name: root.m.tr("source") + " " + text
                Accessible.role: Accessible.Button
                Accessible.onPressAction: clicked()
                onClicked: root.choosing = !root.choosing
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                opacity: sourceShift.alpha
                transform: PageSlide {
                    id: sourceShift
                    position: root.choosing ? 1 : 0
                    ms: root.ms
                    distance: root.u(13)
                    vertical: true
                }
                Sources {
                    id: sources
                    Layout.fillWidth: true
                    visible: root.choosing
                    plugin: root.plugin
                    m: root.m
                    onChosen: root.choosing = false
                }
                Transport {
                    id: transport
                    Layout.fillWidth: true
                    visible: root.showTrack && !root.choosing
                    plugin: root.plugin
                    m: root.m
                }
            }

        }
    }

}
