import QtQuick
import Quickshell.Bluetooth
import "Activity.js" as Activity
import qs.sdk
import qs as Shell
import "Files.js" as Files
import "CoverPath.js" as CoverPath
import "NoticePolicy.js" as NoticePolicy
import "Players.js" as Players
import "Options.js" as Options
import "Studio.js" as Design

PluginMain {
    id: root

    readonly property alias archive: archiveJob
    ArchiveJob { id: archiveJob; host: root }
    readonly property alias history: historyStore
    HistoryStore { id: historyStore; host: root }
    readonly property alias clock: clockState
    readonly property alias bridge: textState
    FocusClock {
        id: clockState
        host: root
        devices: {
            if (!root.ready || !root.option("headphones") || !root.plugin.permissions.has("network")) return [];
            const adapter = Bluetooth.defaultAdapter;
            return adapter && adapter.enabled ? Activity.headphones(adapter.devices.values) : [];
        }
    }
    TextBridge { id: textState; host: root }
    readonly property alias live: activityFeed
    LiveTasks { id: activityFeed; host: root }
    readonly property alias hud: statusDisplay
    Indicators { id: statusDisplay; host: root }
    readonly property alias ai: client
    Assistant { id: client; host: root }
    readonly property bool activitiesEnabled: option("liveActivities")
    readonly property bool aiOff: option("disableAI")
    readonly property bool autoOpacity: option("autoOpacity")
    readonly property bool inheritTheme: option("followTheme")
    readonly property bool barMode: option("barMode")
    // The island waits behind the middle of the top edge of the screen and
    // always drops from there, see Edge.qml.
    readonly property bool edgeDrop: option("edgeDrop")
    property var barFaces: []
    function registerFace(face,add) {
        const others = barFaces.filter(b=>b && b!==face);
        if (add) others.push(face);
        barFaces=others;
    }
    function barFor(output) {
        return barMode && barFaces.find(f=>f && f.live && f.output===output) || null;
    }
    function visualDesign(raw) {
        return Design.appearance(raw, inheritTheme, autoOpacity, plugin ? plugin.theme.elementOpacity : 1);
    }
    function setManualOpacity(percent) {
        if (!plugin || autoOpacity || !Number.isFinite(percent)) return;
        const opacity = Math.max(0, Math.min(100, Math.round(percent)));
        if (design.opacity === opacity) return;
        Options.rememberOpacityMode(plugin);
        // Update a screen override only if one already exists.
        const key = "screen/" + panelOutput;
        if (panelOutput && Design.valid(screensData[key])) {
            saveDesign(panelOutput, Object.assign({}, designFor(panelOutput), {opacity}));
        } else {
            plugin.setSetting("studioLayout", Object.assign({}, layoutData, {opacity}));
        }
    }
    readonly property bool aiVisible: activitiesEnabled && !aiOff && option("aiIndicator") && !!(ai.primary || ai.feedback)
    readonly property alias notebook: notebookState
    Notebook { id: notebookState; host: root }
    readonly property alias sharedNotes: nativeStore
    SharedNotes { id: nativeStore; host: root }
    // Keep personal panels on a single output, while all screens show playback.
    property string panelOutput: ""
    property string page: "player"
    function option(key) { return Options.read(plugin, key); }
    readonly property var layoutData: plugin ? plugin.setting("studioLayout", {}) || {} : {}
    readonly property var screensData: plugin ? plugin.setting("studioScreens", {}) || {} : {}
    readonly property var shortcuts: plugin ? Design.links(plugin.setting("localLaunchers", [])) : []
    readonly property var design: visualDesign(designFor(panelOutput))
    function designFor(output) {
        return Design.screenDesign(layoutData, output ? screensData["screen/"+output] : null);
    }
    function saveDesign(output,data) {
        Options.rememberOpacityMode(plugin);
        const all=Object.assign({},screensData);
        if (!output) {
            // Resolve legacy copies against the old base before it changes.
            let migrated=false;
            for (const key of Object.keys(all)) {
                if (!key.startsWith("screen/") || !Design.valid(all[key]) || all[key].overrideVersion===1) continue;
                const patch=Design.screenPatch(layoutData,Design.screenDesign(layoutData,all[key]));
                if (patch) all[key]=patch;
                else delete all[key];
                migrated=true;
            }
            if (migrated) plugin.setSetting("studioScreens",all);
            plugin.setSetting("studioLayout",Design.clean(data));
            return;
        }
        const patch=data && Design.screenPatch(layoutData,data);
        if (patch) all["screen/"+output]=patch;
        else delete all["screen/"+output];
        plugin.setSetting("studioScreens",all);
    }
    readonly property var tabState: ({
        playing: visiblePlayer || resumePlayer, files: shelfEnabled, notice: !!notification,
        live: !!live.first || live.visited.length>0, activities: activitiesEnabled, aiOff: aiOff
    })
    // Keep contextual pages open when their last item expires. Ordinary
    // navigation should not recreate every button and interrupt its animation.
    readonly property string retainedTab: expanded && ["notice","tasks","phone"].includes(page) ? page : ""
    readonly property var visibleTabs: Design.availableTabs(design,tabState,retainedTab)
    readonly property bool pageAvailable: visibleTabs.some(t=>t.key===page)
    function canOpen(name,layout) {
        return Design.availableTabs(layout || design,tabState,name).some(t=>t.key===name);
    }
    // Wait for screen and settings bindings to settle before changing the
    // selection. The page loader already excludes unavailable pages.
    onVisibleTabsChanged: Qt.callLater(ensurePage)
    function ensurePage() {
        if (!expanded || pageAvailable) return;
        keyboardRequest=false;
        page=Design.landing(design,visibleTabs,tabState.playing);
        if (page==="settings") preferencesOpen=true;
    }
    readonly property color accent: design.highlight || (plugin ? plugin.theme[option("accent")] : "transparent")
    readonly property color background: design.bg || (plugin ? plugin.theme[inheritTheme ? "base" : option("background")] : "transparent")
    readonly property color foreground: design.fg || (plugin ? plugin.theme.text : "transparent")
    readonly property color buttonColor: design.button || (plugin ? plugin.theme.surface0 : "transparent")
    property string settingsStart: ""
    function showSettings(fromCommand,section) {
        settingsStart=section || "";
        if (sessionLocked || !plugin) return;
        if (fromCommand) panelOutput=commandOutput();
        hidden = false;
        keyboardRequest = false;
        preferencesOpen = true;
        expanded = true;
        if (fromCommand) ++commandSerial;
        sync();
    }
    property string studioStart: "arrange"
    function studio(section) {
        if (sessionLocked || !plugin) return;
        studioStart = !aiOff && section === "clients" ? "clients" : "arrange";
        expanded=false;
        preferencesOpen=false;
        plugin.windows.open("studio");
    }
    function launch(link) {
        const args=Design.argv(link);
        if (!sessionLocked && args.length && plugin.permissions.has("exec"))
            plugin.exec(args,code=>{ if (code && plugin) plugin.log.warn("Launcher exited with code " + code); });
    }
    function perform(name,output) {
        if (sessionLocked || name==="none") return;
        panelOutput=output;
        if (name==="settings") showSettings(false);
        else if (name==="playPause") togglePlayback();
        else if (name==="next") nextTrack();
        else if (name==="previous") previousTrack();
        else if (Design.tabs.includes(name)) showPage(name);
        else show();
    }
    readonly property color secondary: plugin ? plugin.theme.subtext0 : "transparent"
    readonly property color tint: accent
    Language { id: strings; plugin: root.plugin }
    function tr(key) { return strings.t(key); }
    function dateLocale() {
        return Qt.locale(option("language") === "systemLanguage" ? Shell.I18n.qtLocaleName : tr("languageCode"));
    }
    readonly property int motionMs: design.customMotion ? design.speed : Options.motionMs(plugin)
    readonly property int seekStep: option("seekStep")
    readonly property bool shelfEnabled: option("shelfEnabled")
    readonly property bool hasFiles: shelfEnabled && files.length > 0
    readonly property int pausedSec: option("pausedSec")
    readonly property bool showProgress: option("progress") && duration > 0
    readonly property string timedText: {
        if (!option("lyrics") || !target || !media || !plugin || target !== media.active) return "";
        // Display a synchronized line already available to the shell. Do not
        // start a search, spawn a downloader or switch the shell's source.
        const data = Shell.Lyrics;
        if (!data.hasLyrics || data.player !== target || data.lastFetchedKey !== data.currentTrackKey) return "";
        const index = data.findLineIndex(data.lyrics, position);
        return index >= 0 ? String(data.lyrics[index].text || "") : "";
    }
    readonly property string subtitle: {
        if (timedText) return timedText;
        if (option("secondLine") === "sourceName") return sourceName;
        if (option("secondLine") === "both" && artist && artist !== sourceName)
            return artist + " · " + sourceName;
        return artist || sourceName;
    }

    readonly property var media: plugin ? plugin.media : null
    readonly property bool audioAllowed: !!(plugin && plugin.audio)
    readonly property var players: {
        if (!media || !media.players) return [];
        const all = media.players.filter(p => p && p.dbusName);
        const real = all.filter(p => !/^org\.mpris\.MediaPlayer2\.playerctld(\.|$)/.test(p.dbusName));
        return real.length ? real : all;
    }
    readonly property var playingBuses: players.filter(p => p.isPlaying).map(p => p.dbusName)
    property string selected: ""
    property string recent: ""
    readonly property var player: Players.choose(players, selected, recent, media ? media.active : null)
    readonly property var stream: media && audioAllowed && !selected && !(player && player.isPlaying)
        ? Players.musicStream(Shell.Audio.apps) : null
    readonly property var target: stream ? null : player
    readonly property bool playing: !!stream || !!(target && target.isPlaying)
    readonly property string sourceName: stream ? stream.app : Players.name(target)
    readonly property string title: stream ? stream.title : (target ? String(target.trackTitle || "") : "")
    readonly property string artist: stream ? stream.artist : (target ? String(target.trackArtist || target.trackAlbum || "") : "")
    readonly property bool hasTrack: !!target || !!stream
    readonly property bool canToggle: !!(target && target.canTogglePlaying)
    readonly property real duration: target && target.lengthSupported !== false ? Players.duration(target.length) : 0
    readonly property real position: {
        if (!target || target.positionSupported === false) return 0;
        const value = target === media.active ? media.position : target.position;
        return Players.position(value, duration);
    }
    readonly property bool seekable: !!(target && target.canSeek && duration > 0 && target.positionSupported !== false)
    // The same local artwork path can be overwritten for successive tracks.
    // All windows observe this revision, independent of the expanded output.
    readonly property string coverTrack: Players.trackKey(target)
    property int coverRevision: 0
    property string lastCoverRaw: ""
    property bool reusedCover: false
    function refreshTrackArt() {
        ++coverRevision;
        Qt.callLater(rememberCover);
    }
    function rememberCover() {
        reusedCover = !!coverRaw && coverRaw === lastCoverRaw;
        lastCoverRaw = coverRaw;
    }
    onCoverTrackChanged: refreshTrackArt()
    onTargetChanged: refreshTrackArt()
    Connections {
        target: root.target
        ignoreUnknownSignals: true
        function onPostTrackChanged() { root.refreshTrackArt(); }
    }
    readonly property string coverRaw: {
        if (!target || !media) return "";
        const meta = target.metadata || {};
        return String(target.trackArtUrl || meta["mpris:artUrl"] || meta.artUrl ||
                      (target === media.active ? media.artUrl : "") || "");
    }
    readonly property var coverCache: target && media && target === media.active ? Shell.MprisController : null
    // The shell can finish rewriting an existing file after track metadata
    // changed. Its completion timestamp is published before the cache fields.
    Connections {
        target: root.coverCache
        ignoreUnknownSignals: true
        function onLastCompletedFetchAtChanged() {
            if (root.reusedCover) Qt.callLater(root.finishCoverWrite);
        }
    }
    function finishCoverWrite() {
        if (!reusedCover || coverRaw !== lastCoverRaw || !CoverPath.cached(coverCache, target, coverRaw)) return;
        reusedCover = false;
        ++coverRevision;
    }
    readonly property string cover: {
        if (!target || !media) return "";
        const local = CoverPath.local(coverRaw);
        if (local) return local;
        if (/^data:image\/(png|jpeg|webp);base64,/i.test(coverRaw)) return coverRaw;
        return CoverPath.cached(coverCache, target, coverRaw);
    }

    // The shell advances the active player. Only tick a different player while
    // a progress indicator is visible. Keep the shell’s player selection intact.
    Timer {
        interval: 1000
        repeat: true
        running: root.open && (root.expanded || root.showProgress) && root.playing && !!root.target
            && root.target !== root.media.active && root.target.positionSupported !== false
        onTriggered: if (root.target) root.target.positionChanged()
    }

    onPlayingBusesChanged: {
        const started = playingBuses.find(bus => !previousBuses.includes(bus));
        if (started) recent = started;
        previousBuses = playingBuses;
    }
    property var previousBuses: []
    onPlayersChanged: {
        if (selected && !players.some(p => p.dbusName === selected)) selected = "";
        if (recent && !players.some(p => p.dbusName === recent)) recent = "";
    }

    function togglePlayback() { if (canToggle) target.togglePlaying(); }
    function nextTrack() { if (target && target.canGoNext) target.next(); }
    function previousTrack() { if (target && target.canGoPrevious) target.previous(); }
    function seek(seconds) {
        if (seekable && isFinite(seconds)) target.position = Math.max(0, Math.min(duration, seconds));
    }

    property var addedAt: ({})
    Timer {
        running: root.option("expiry") > 0 && root.files.length > root.pins.length && !root.dragging
        interval: 10000
        repeat: true
        onTriggered: root.forgetFiles(Files.expired(root.files, root.pins, root.addedAt, Date.now(), root.option("expiry")))
    }
    property var files: []
    property var pins: []
    property int dragSequence: 0
    property bool dragging: false
    readonly property bool moveFiles: option("fileAction") === "move"
    MoveCheck {
        id: checkMove
        onMoved: urls => root.forgetFiles(urls)
    }
    function beginDrag(urls, action) {
        dragSequence++;
        dragging = true;
        checkMove.start(action === Qt.MoveAction ? urls : []);
        return dragSequence;
    }
    function finishDrag(sequence, action) {
        if (sequence !== dragSequence) return;
        dragging = false;
        checkMove.stop(action);
    }
    function forgetFiles(urls) {
        if (!files.some(url => urls.includes(url))) return;
        const nextPins = pins.filter(p => !urls.includes(p));
        if (nextPins.length !== pins.length) {
            pins = nextPins;
            plugin.setSetting("pinnedFiles", pins);
        }
        files = files.filter(f => !urls.includes(f));
        for (const url of urls) delete addedAt[url];
    }
    function addFiles(urls) {
        if (!shelfEnabled) return false;
        const valid = Files.uniqueUrls(urls);
        if (!valid.length) return false;
        const added = valid.filter(url => !files.includes(url));
        for (const url of valid) addedAt[url] = Date.now();
        if (added.length) files = added.concat(files);
        return true;
    }
    function pin(url) {
        if (!files.includes(url)) return;
        addedAt[url] = Date.now();
        pins = pins.includes(url) ? pins.filter(p => p !== url) : pins.concat([url]);
        plugin.setSetting("pinnedFiles", pins);
    }
    function removeFile(url) {
        forgetFiles([url]);
    }

    // Do not pop up a volume indicator while the mixer or a new sink initializes.
    readonly property var output: audioAllowed && option("volumeHud") ? plugin.audio : null
    readonly property var sink: output ? output.sink : null
    readonly property int volumePercent: output ? Math.round(output.volume * 100) : 0
    readonly property bool muted: !!(output && output.muted)
    property bool volumeVisible: false
    property bool watchingVolume: false
    function armVolume() {
        watchingVolume = false;
        volumeVisible = false;
        armDelay.restart();
    }
    function showVolume() {
        if (!ready || !output || !sink || !watchingVolume || hidden || preferencesOpen || sessionLocked) return;
        volumeVisible = true;
        dismissVolume.restart();
    }
    onOutputChanged: armVolume()
    onSinkChanged: armVolume()
    onVolumePercentChanged: showVolume()
    onMutedChanged: showVolume()
    Timer { id: armDelay; interval: 500; onTriggered: root.watchingVolume = !!root.sink }
    Timer { id: dismissVolume; interval: 1600; onTriggered: root.volumeVisible = false }

    readonly property var notices: plugin && option("notices") && plugin.notifications
        && !plugin.notifications.dnd && !sessionLocked ? plugin.notifications : null
    property string notice: ""
    property var notification: null
    readonly property bool preview: !!notices && option("noticePreview")
    function clearNotice() {
        notification = null;
        notice = "";
    }
    onNoticesChanged: if (!notices) clearNotice()
    onPreviewChanged: {
        clearNotice();
        if (!preview && page === "notice") expanded = false;
    }
    Connections {
        target: root.notices ? root.notices.model : null
        function onRowsInserted(parent, first, last) {
            if (first !== 0 || !root.notices || !root.ready) return;
            if (root.hidden || root.preferencesOpen) return;
            const fresh = NoticePolicy.present(root.notices.model.get(0), root.preview);
            if (!fresh) return;
            root.notification = fresh.item;
            root.notice = fresh.label;
            dismissNotice.restart();
        }
    }
    Timer { id: dismissNotice; interval: root.preview ? 5500 : 3500; onTriggered: root.clearNotice() }

    // A click on any output cancels both the panel and pending hover actions.
    property QtObject shelfOwner: null
    signal outsideClicked()
    function foldOutside() {
        if (sessionLocked || dragging) return;
        expanded = false;
        outsideClicked();
    }

    property bool keyboardRequest: false
    property int commandSerial: 0
    onExpandedChanged: {
        if (expanded) {
            closeOthers();
            return;
        }
        if (edgeDrop) retreat.restart();
        dropped = false;
        keyboardRequest = false;
        preferencesOpen = false;
    }
    readonly property bool sessionLocked: !!(plugin && Shell.ShellRouter.sessionLocked)
    onSessionLockedChanged: {
        if (!sessionLocked) return;
        if (plugin) plugin.windows.close("studio");
        clearNotice();
        volumeVisible = false;
        preferencesOpen = false;
        expanded = false;
    }
    property bool preferencesOpen: false
    onPreferencesOpenChanged: if (preferencesOpen) {
        keyboardRequest = false;
        volumeVisible = false;
    }
    property bool ready: false
    property bool hidden: false
    property bool expanded: false
    readonly property bool open: !!plugin && plugin.windows.isOpen("island")
    // A paused browser tab at startup is not a playback event. Keep resume
    // controls only for a player that actually played or was explicitly chosen.
    readonly property bool resumePlayer: !!target && (selected === target.dbusName || recent === target.dbusName)
    readonly property bool visiblePlayer: playing || (resumePlayer && (pausedSec === 0 || pauseDelay.running))
    readonly property bool playerPanel: visiblePlayer || (expanded && resumePlayer)
    function back() {
        if (!visibleTabs.length) { expanded=false; return; }
        ensurePage();
        preferencesOpen=false;
    }
    // Output whose tab peeks out below the edge.
    property string peek: ""
    // Output whose edge has the pointer. A compositor may not tell the panel
    // that it is under a resting pointer until that pointer moves.
    property string held: ""
    // Build the page while the tab rests, so that the drop itself never waits.
    property bool warm: false
    // Opened by resting on the edge and not used since.
    property bool dropped: false
    // Closed while the pointer was still on it.
    property bool dismissed: false
    readonly property int dropMs: Math.round(motionMs * 2.5)
    readonly property int retreatMs: Math.round(motionMs * 1.1)
    readonly property bool retreating: retreat.running
    // A dropped chat stays open when the pointer leaves: from the first click in
    // it, and while an answer is on its way. Reading for a moment counts as well.
    readonly property bool conversing: page === "chat" && (ai.busy || ai.rows.length > 0)
    readonly property bool chatPinned: edgeDrop && page === "chat" && !preferencesOpen && (!dropped || ai.busy)
    // Keep the window until its panel has slid back up.
    Timer {
        id: retreat
        interval: root.retreatMs + 40
    }
    onPeekChanged: {
        if (peek) return;
        warm = false;
        if (!expanded) retreat.restart();
    }
    onEdgeDropChanged: {
        expanded = false;
        peek = "";
        held = "";
    }
    function dropPage() {
        const layout = designFor(panelOutput);
        if (tabState.playing && canOpen("player", layout)) return "player";
        if (!["player", "notice"].includes(page) && canOpen(page, layout)) return page;
        return Design.landing(layout, Design.availableTabs(layout, tabState, ""), tabState.playing);
    }
    function warmUp() {
        if (!peek) return;
        const next = dropPage();
        if (next === "settings") return;
        page = next;
        warm = true;
    }
    function showTab(output) {
        if (!ready || !edgeDrop || sessionLocked || expanded || dragging) return false;
        hidden = false;
        panelOutput = output;
        peek = output;
        return true;
    }
    function drop(output) {
        if (!edgeDrop || sessionLocked) return;
        panelOutput = output;
        const next = dropPage();
        dropped = true;
        if (next === "settings") showSettings(false);
        else showPage(next);
        peek = "";
    }
    // An auto-hidden bar needs the top edge to come back.
    readonly property bool edgeWanted: {
        const bar = Shell.Config.rawSettings ? Shell.Config.rawSettings.bar : null;
        return ready && edgeDrop && !(bar && bar.autohide && (bar.position || "top") === "top");
    }
    onEdgeWantedChanged: if (plugin) plugin.windows[edgeWanted ? "open" : "close"]("edge")
    // A dropped panel covers the bar like one of the shell's popups does, and
    // only one of them is open at a time.
    function closeOthers() { if (edgeDrop && expanded) Shell.ShellRouter.closeGroup("popover", ""); }
    function makeRoom() { if (edgeDrop && expanded && !dragging) expanded = false; }
    Connections {
        target: root.edgeDrop ? Shell.ShellRouter.masterWindow : null
        ignoreUnknownSignals: true
        function onTargetActiveChanged() { if (target.targetActive !== "hidden") root.makeRoom(); }
    }
    Connections {
        target: root.edgeDrop ? Shell.DashboardController : null
        function onIsVisibleChanged() { if (Shell.DashboardController.isVisible) root.makeRoom(); }
    }
    Connections {
        target: root.edgeDrop ? Shell.LauncherController : null
        function onIsVisibleChanged() { if (Shell.LauncherController.isVisible) root.makeRoom(); }
    }
    Connections {
        target: root.edgeDrop ? Shell.ClipboardController : null
        function onIsVisibleChanged() { if (Shell.ClipboardController.isVisible) root.makeRoom(); }
    }
    // The user's own notes for the chat stay in the plugin's data folder, see
    // context.py. Switched on the first time, they are created and opened.
    readonly property bool personalContext: ready && option("personalContext")
    onPersonalContextChanged: if (personalContext) openContext(false)
    function openContext(always) {
        return plugin.exec(["python3", "-I", "-B", plugin.path + "/context.py", plugin.dataDir], (code, out) => {
            let made = {};
            try { made = JSON.parse(out); } catch (_) {}
            if (made.file && (made.fresh || always)) plugin.openUrl("file://" + made.file);
        });
    }
    readonly property bool wanted: ready && !hidden && !sessionLocked && (edgeDrop ? expanded || dragging || peek !== "" || retreat.running : expanded || visiblePlayer
        || design.designed || clock.active || dragging || hasFiles || aiVisible || !!live.first || hud.kind !== "" || option("idleHandle"))
    function updatePause() {
        if (playing || !resumePlayer || !pausedSec) pauseDelay.stop();
        else if (ready) pauseDelay.restart();
    }
    onPlayingChanged: updatePause()
    onPausedSecChanged: updatePause()
    onResumePlayerChanged: updatePause()
    Timer { id: pauseDelay; interval: 1000 * root.pausedSec }

    function sync() {
        if (!ready || !plugin || wanted === open) return;
        if (wanted) plugin.windows.open("island");
        else plugin.windows.close("island");
    }
    onWantedChanged: Qt.callLater(sync)
    onLoaded: {
        // Initialise the shell monitor tracker before the first shortcut.
        panelOutput=commandOutput();
        const saved = plugin.setting("pinnedFiles", []);
        pins = Files.uniqueUrls(Array.isArray(saved) ? saved : [], true);
        files = pins.slice();
        ready = true;
        armVolume();
        updatePause();
        sync();
    }
    onUnloading: ready = false
    function commandOutput() {
        const focused = Shell.Compositor.focusedScreen();
        return focused ? focused.name : "";
    }
    function showPage(name, fromCommand) {
        if (sessionLocked) return false;
        const display=fromCommand ? commandOutput() : panelOutput;
        if (!canOpen(name,designFor(display))) return false;
        panelOutput=display;
        hidden = false;
        page = name;
        keyboardRequest = !!fromCommand && (name === "chat" || name === "notes");
        preferencesOpen = false;
        expanded = true;
        if (fromCommand) ++commandSerial;
        sync();
        return true;
    }
    function showChat(fromCommand) {
        if (!showPage("chat",fromCommand)) return false;
        if (ai.feedback || ai.requestKey) ai.choose(ai.feedback ? ai.feedbackKey : ai.requestKey);
        return true;
    }
    function show(fromCommand) {
        if (sessionLocked) return;
        if (fromCommand) panelOutput=commandOutput();
        const landing=Design.landing(design,Design.availableTabs(design,tabState,""),tabState.playing);
        if (landing==="settings") showSettings(false);
        else if (landing==="chat") showChat(fromCommand);
        else showPage(landing,fromCommand);
    }
    function hide() { preferencesOpen = false; hidden = !edgeDrop; volumeVisible = false; clearNotice(); expanded = false; sync(); }
    function togglePanel(fromCommand) {
        if (!open || !expanded) show(fromCommand);
        else expanded = false;
    }

    Ipc {
        plugin: root.plugin
        function toggle() { root.togglePanel(true); return "ok"; }
        function open() { root.show(true); return "ok"; }
        function close() { root.hide(); return "ok"; }
        function playPause() { root.togglePlayback(); return "ok"; }
        function next() { root.nextTrack(); return "ok"; }
        function previous() { root.previousTrack(); return "ok"; }
        function task(source,id,state,done,total) { return root.live.receive(source,id,state,done,total); }
        function tasks() { return root.showPage("tasks", true) ? "ok" : "disabled"; }
        function timer() { return root.showPage("timer", true) ? "ok" : "disabled"; }
        function translate() { return root.showPage("translate", true) ? "ok" : "disabled"; }
        function phone() { return root.showPage("phone", true) ? "ok" : "disabled"; }
        function notes() { return root.showPage("notes", true) ? "ok" : "disabled"; }
        function calendar() { return root.showPage("calendar", true) ? "ok" : "disabled"; }
        function chat() { return root.showPage("chat", true) ? "ok" : "disabled"; }
        function settings() {
            if (root.sessionLocked) return "locked";
            root.showSettings(true);
            return "ok";
        }
        function context() { return root.openContext(true) ? "ok" : "disabled"; }
        function studio() {
            if (root.sessionLocked) return "locked";
            root.studio();
            return "ok";
        }
        function status() {
            return JSON.stringify({open: root.open, edgeDrop: root.edgeDrop, peek: root.peek, dropped: root.dropped, expanded: root.expanded, settings: root.preferencesOpen, studio: root.plugin.windows.isOpen("studio"), playing: root.playing,
                taskCount: root.live.rows.length, taskState: root.live.first?.state || "",
                taskPercent: root.live.first?.percent ?? -1,
                autoOpacity: root.autoOpacity, opacity: Math.round(root.design.opacity),
                page: root.page, barModules: root.barMode ? root.barFaces.filter(f=>f && f.live).length : 0, aiDisabled:root.aiOff, aiBusy: root.ai.busy, activity: root.ai.activity,
                hasChats: Object.values(root.ai.threads).some(rows => rows.length > 0) || Object.values(root.ai.drafts).some(text => !!text),
                players: root.players.length, hasTitle: !!root.title, source: root.sourceName,
                selected: !!root.selected, visiblePlayer: root.visiblePlayer, files: root.files.length, pins: root.pins.length});
        }
    }
}
