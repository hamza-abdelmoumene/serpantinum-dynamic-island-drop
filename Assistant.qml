pragma ComponentBehavior: Bound
import QtQuick
import Quickshell.Io
import "Chat.js" as Chat

Item {
    id: ai
    required property var host
    readonly property var plugin: host.plugin
    readonly property bool allowed: !host.aiOff && !!plugin && plugin.permissions.has("exec")
    readonly property bool online: !!plugin && plugin.permissions.has("network")
    readonly property bool watching: host.ready && allowed && host.option("aiWatch") && host.option("liveActivities") && !host.sessionLocked && !host.hidden
    readonly property bool opened: !host.aiOff && host.expanded && host.page === "chat" && !host.preferencesOpen
    property int selectors: 0
    readonly property bool active: host.ready && allowed && (watching || opened || busy || selectors>0)
    property var services: []
    property bool scanned: false
    readonly property var connections: {
        const all = plugin ? plugin.setting("apiConnections", []) : [];
        return Array.isArray(all) ? all.filter(c=>c && Chat.isApi(c.id) && typeof c.name==="string") : [];
    }
    function connection(k) { return connections.find(c=>c.id===k); }
    function installed(k) { return !!providers[k] && providers[k].installed !== false && providers[k].state !== "missing"; }
    function brand(k) {
        if (host.aiOff) return "";
        const c=connection(k);
        return c ? c.service || "" : installed(k) ? k : "";
    }
    function name(k,shortForm) {
        const c = connection(k), p = providers[k];
        if (c) return c.name;
        if (!installed(k)) return host.tr("chooseAI");
        return (shortForm && p.short) || p.name || k;
    }
    function accessFor(k) {
        return installed(k) && providers[k].available && providers[k].access !== false && k!=="ollama" &&
            (k!=="antigravity" || providers[k].direct);
    }
    readonly property var clients: Object.keys(providers).filter(k=>installed(k))
    readonly property var selectable: clients.filter(k=>providers[k].available).concat(connections.map(c=>c.id))
    readonly property bool apiSelected: !!connection(provider)
    readonly property bool present: apiSelected || installed(provider)

    readonly property string provider: host.option("provider")
    readonly property string model: {
        const stored = plugin ? plugin.setting("aiModels", {}) : {};
        const value = stored && typeof stored[provider] === "string" ? stored[provider] : "";
        return Chat.modelId(provider, value);
    }
    readonly property string thread: provider + "/" + model
    readonly property var rows: threads[thread] || []
    readonly property string draft: drafts[thread] || ""
    readonly property bool busy: !!requestKey
    readonly property bool current: busy && requestThread === thread
    readonly property var activity: Chat.activity(watching ? providers : {}, requestKey)
    readonly property string primary: activity[0] || ""
    readonly property bool available: apiSelected ? !!model : !!(installed(provider) && providers[provider].available)
    readonly property bool handoff: provider === "antigravity" && !(providers.antigravity && providers.antigravity.direct)
    readonly property bool canSend: allowed && (online || provider === "ollama") && available && !busy && !request.running
    // Kept outside appearance profiles. Only the per-client confirmation
    // writes a persistent full grant. Old/unknown values default to chat.
    readonly property bool supportsAccess: !!accessFor(provider)
    readonly property string access: supportsAccess && allowed ? storedMode(provider) : "chat"
    readonly property var accessChoices: plugin ? plugin.setting("clientGrants", {}) || {} : {}
    readonly property var folders: plugin ? plugin.setting("clientFolders", {}) || {} : {}
    function storedMode(key) {
        const entry = accessChoices[key];
        if (!entry || entry.client !== key || entry.schema !== 1) return "chat";
        return ["ask", "auto", "full"].includes(entry.mode) ? entry.mode : "chat";
    }
    function folder(key) { return typeof folders[key] === "string" ? folders[key] : ""; }
    function saveFolder(key, path) {
        if (busy || !accessFor(key)) return;
        const next = Object.assign({}, folders);
        next[key] = path.trim();
        plugin.setSetting("clientFolders", next);
    }
    function setAccess(key, mode, confirmedClient) {
        if (busy || !accessFor(key) ||
                !["chat","ask","auto","full"].includes(mode)) return;
        if (mode === "full" && (!allowed || confirmedClient !== key)) return;
        const next = Object.assign({}, accessChoices);
        next[key] = {schema:1, client:key, mode:mode};
        plugin.setSetting("clientGrants", next);
    }
    function preferAccess(mode) { if (supportsAccess) setAccess(provider, mode, ""); }
    function resetAccess() { if (!busy) plugin.setSetting("clientGrants", {}); }
    property var providers: ({})
    property var drafts: ({})
    property var threads: ({})
    property int requestSerial: 0
    property string requestKey: ""
    property string requestThread: ""
    property string payload: ""
    property string answer: ""
    property string feedback: ""
    property string feedbackBrand: ""
    property string feedbackName: ""
    property string feedbackKey: ""
    property string feedbackThread: ""
    // Local task links refer to the exact chat, even after a model switch.
    // A new chat detaches the old one instead of erasing a running request.
    property int archiveSerial: 0
    signal threadMoved(string before, string after)
    function moveThread(before, after) {
        const next = Object.assign({}, threads), saved = Object.assign({}, drafts);
        if (next[before]) next[after] = next[before];
        if (saved[before]) saved[after] = saved[before];
        delete next[before];
        delete saved[before];
        if (requestThread === before) requestThread = after;
        if (feedbackThread === before) feedbackThread = after;
        threads = next;
        drafts = saved;
        threadMoved(before, after);
    }
    function dropArchive(key) {
        if (!key || key[0]!=="~" || key===requestThread) return;
        const next=Object.assign({},threads), saved=Object.assign({},drafts);
        delete next[key];
        delete saved[key];
        threads=next;
        drafts=saved;
    }
    function freshChat() {
        if (rows.length || draft || current) {
            // These temporary keys cannot be model IDs or saved to disk.
            moveThread(thread, "~" + (++archiveSerial));
        }
        resetInput();
    }
    property string monitorError: ""
    property bool cancelled: false
    property bool completed: false
    signal restored()
    signal scrolled()
    signal resetInput()

    function workState(key) {
        return key === requestKey ? "busy" : providers[key]?.activity || clientState(key);
    }
    function clientState(key) {
        if (requestKey === key) return "busy";
        if (!allowed) return "blocked";
        if (connection(key)) return "configured";
        return providers[key] ? providers[key].state : scanned ? "missing" : "checking";
    }
    function choose(key) {
        if (selectable.includes(key) && provider !== key) plugin.setSetting("provider", key);
    }
    function saveDraft(value) {
        const next = Object.assign({}, drafts);
        delete next[thread];
        next[thread] = value;
        drafts = next;
    }
    function updateRows(key, entries) {
        const next = Object.assign({}, threads);
        delete next[key];
        next[key] = entries.slice(-40);
        threads = next;
        scrolled();
    }
    function clear() {
        if (current) return;
        threadMoved(thread, "");
        updateRows(thread, []);
        saveDraft("");
        resetInput();
    }
    function send(text, allowArgv, mode, confirmedFull) {
        if (mode === undefined) mode = access;
        const fullGrant = mode === "full" && (access === "full" || (access === "ask" && confirmedFull === true));
        if (!["chat", "auto", "full"].includes(mode) || (!supportsAccess && mode !== "chat")
                || (mode === "full" && !fullGrant)) return false;
        text = text.trim();
        if (!canSend || !text || text.length > 8000 || handoff && allowArgv !== true) return false;
        answer = "";
        cancelled = completed = false;
        requestSerial = requestSerial >= 2147483647 ? 1 : requestSerial + 1;
        payload = JSON.stringify({requestId: requestSerial, provider: provider, model: model, prompt: text, connection: connection(provider),
            contextFolder: provider === "claude" && host.option("personalContext") ? plugin.dataDir : "",
            access: mode, confirmedFull: fullGrant, workspace: mode === "chat" ? "" : folder(provider),
            allowArgv: handoff && allowArgv === true, history: handoff || mode !== "chat" ? [] : Chat.history(rows)});
        requestThread = thread;
        requestKey = provider;
        saveDraft("");
        updateRows(thread, rows.concat([{role: "user", text: text}]));
        request.running = true;
        startup.restart();
        return true;
    }
    function cancel() {
        if (!busy || cancelled) return;
        cancelled = true;
        payload = "";
        if (request.running) request.signal(15);
        else finish("stopped");
    }
    function receive(line) {
        if (cancelled || !busy) return;
        let item;
        try { item = JSON.parse(line); } catch (_) { return; }
        if (!item || item.requestId !== requestSerial) return;
        if (item.event === "text" || item.event === "replace") {
            if (typeof item.text !== "string") return;
            answer = (item.event === "text" ? answer : "") + item.text;
            scrolled();
        } else if (item.event === "error") {
            finish(item.code || "failed");
        } else if (item.event === "done" || item.event === "handoff") {
            finish(item.event);
        }
    }
    function finish(code) {
        if (!busy) return;
        startup.stop();
        const wasOpen = opened && current;
        const key = requestThread;
        const entries = (threads[key] || []).slice();
        if (answer) entries.push({role: "assistant", text: answer});
        if (code !== "done") entries.push({role: "status", text: code});
        if (allowed && !wasOpen && code !== "stopped") {
            feedbackBrand = brand(requestKey);
            feedbackName = name(requestKey,true);
            feedbackKey = requestKey;
            feedbackThread = requestThread;
            feedback = code === "done" || code === "handoff" ? code : "failed";
            dismiss.restart();
        }
        completed = true;
        answer = payload = requestKey = requestThread = "";
        updateRows(key, entries);
    }
    // Catalog requests outlive the picker. A late callback cannot replace the
    // choices for a different provider, or restore data after revocation.
    property string catalogProvider: ""
    property string catalogState: ""
    property var catalog: []
    property int catalogSequence: 0
    // Keep a handle to each lookup. plugin.exec cannot cancel a CLI process.
    property var modelJob: null
    Component {
        id: lookup
        Process {
            id: job
            required property var complete
            property bool answered: false
            onStarted: if (ai.modelJob !== job || !ai.allowed) signal(15)
            stdout: SplitParser {
                onRead: line => {
                    if (job.answered) return;
                    job.answered = true;
                    job.complete(0,line);
                }
            }
            onExited: (code,status) => {
                if (!answered) complete(code,"");
                if (ai.modelJob === job) ai.modelJob = null;
                destroy();
            }
        }
    }
    function stopLookup() {
        const old = modelJob;
        modelJob = null;
        if (old && old.running) old.signal(15);
    }
    function clearModels() {
        stopLookup();
        if (managementOp === "models") stopManagement();
        ++catalogSequence;
        delayedModels.stop();
        catalogDeadline.stop();
        catalogProvider = "";
        catalogState = "";
        catalog = [];
    }
    function loadModels(key, refresh) {
        if (!Chat.clientId(key) || busy) return;
        clearModels();
        catalogProvider = key;
        if (!allowed) { catalogState = "blocked"; return; }
        if (connection(key)) {
            if (!online) { catalogState = "network"; return; }
            catalogState = "loading";
            if (manager.running && !managementOp) delayedModels.restart();
            else if (!manage("models",connection(key),"")) catalogState = "unavailable";
            return;
        }
        if (!online && (["antigravity","cursor","aider"].includes(key) || key==="opencode" && refresh)) { catalogState = "network"; return; }
        const serial = catalogSequence;
        catalogState = "loading";
        catalogDeadline.restart();
        function finish(code, output) {
            if (serial !== catalogSequence || !allowed) return;
            ++catalogSequence;
            catalogDeadline.stop();
            let data;
            try { data = JSON.parse(output); } catch (_) { data = null; }
            if (code !== 0 || !data || !Array.isArray(data.models)) {
                catalogState = code === -1 || code === 127 ? "python" : "unavailable";
                return;
            }
            catalog = data.models.filter(row => row && typeof row.id === "string"
                && row.id && Chat.modelValid(row.id) && typeof row.label === "string" && row.label);
            catalogState = catalog.length ? data.source : data.source === "missing" ? "missing" : "unavailable";
        }
        try {
            const command = ["python3", "-B", plugin.path + "/models.py", key];
            if (refresh) command.push("refresh");
            modelJob = lookup.createObject(ai,{command:command,complete:finish});
            modelJob.running = true;
        } catch (_) { finish(1, ""); }
    }
    Timer {
        id: catalogDeadline
        interval: 8500
        onTriggered: {
            ++ai.catalogSequence;
            ai.stopLookup();
            ai.catalogState = "unavailable";
        }
    }
    // Discovery reads executable locations only. Never probe a server on a timer.
    Timer {
        interval: 12000
        repeat: true
        running: ai.active && !ai.watching
        onTriggered: ai.checkInstalled()
    }
    property int scanSerial: 0
    function checkInstalled() {
        if (!active || watching) return;
        const serial = ++scanSerial;
        plugin.exec(["python3", "-B", plugin.path + "/assistant.py", "list"], (code, out) => {
            if (!ai.active || ai.watching || serial!==scanSerial) return;
            if (code !== 0) ai.monitorError = "python";
            else ai.acceptStatus(out);
        });
    }
    function acceptStatus(line) {
        if (!allowed) return;
        try {
            const item = JSON.parse(line);
            if (item.event === "providers" && item.data) {
                scanned = true;
                if (Array.isArray(item.services) && JSON.stringify(services) !== JSON.stringify(item.services)) services = item.services;
                if (JSON.stringify(providers) !== JSON.stringify(item.data)) providers = item.data;
                monitorError = "";
            }
        } catch (_) { monitorError = "failed"; }
    }
    onActiveChanged: {
        if (active) Qt.callLater(checkInstalled);
        else { ++scanSerial; providers = {}; scanned = false; }
    }
    onWatchingChanged: {
        providers = {};
        monitorError = "";
        if (!watching) Qt.callLater(checkInstalled);
    }
    onAllowedChanged: if (!allowed) {
        stopManagement();
        clearModels();
        cancel();
        services = [];
        providers = {};
        feedback = feedbackKey = managementError = "";
    }
    onOnlineChanged: if (!online) {
        if (requestKey !== "ollama") cancel();
        if (managementOp==="models") stopManagement();
        if (["antigravity","aider","cursor","opencode"].includes(catalogProvider) || Chat.isApi(catalogProvider)) { clearModels(); catalogState = "network"; }
    }
    onOpenedChanged: if (opened) feedback = ""
    Connections {
        target: ai.host
        function onUnloading() { ai.stopManagement(); ai.clearModels(); ai.cancel(); }
    }
    Timer { id: dismiss; interval: 3600; onTriggered: ai.feedback = "" }
    Timer {
        id: startup
        interval: 3000
        onTriggered: if (!request.running && ai.busy) ai.finish("python")
    }

    Timer {
        id: delayedModels
        interval: 60
        onTriggered: {
            const cfg = ai.connection(ai.catalogProvider);
            if (!cfg || ai.catalogState !== "loading" || !ai.online || !ai.allowed) return;
            if (manager.running) restart();
            else if (!ai.manage("models",cfg,"")) ai.catalogState = "unavailable";
        }
    }
    property string managementOp: ""
    property string managementError: ""
    property string managementId: ""
    property int managementSerial: 0
    property var startManagement: null
    readonly property bool managing: !!managementOp || manager.running
    signal managed(string op, string key)
    function manage(op,cfg,secret) {
        if (!allowed || managing || busy || (op==="models" && !online)) return false;
        managementOp = op;
        managementId = cfg.id || "";
        managementError = "";
        managementSerial = catalogSequence;
        // Only the short-lived stdin writer sees the new credential.
        startManagement = function() {
            manager.write(JSON.stringify({op:op,connection:cfg,key:secret})+"\n");
            secret = "";
        };
        manager.running = true;
        manageTimeout.restart();
        return true;
    }
    function stopManagement() {
        startManagement = null;
        managementOp = "";
        manageTimeout.stop();
        if (manager.running) manager.signal(15);
    }
    function result(line) {
        if (!allowed || !managementOp) return;
        const op = managementOp;
        manageTimeout.stop();
        managementOp = "";
        startManagement = null;
        let data;
        try { data=JSON.parse(line); } catch (_) { data={error:"failed"}; }
        if (op==="models" && (managementSerial!==catalogSequence || !online)) return;
        if (data.error) {
            managementError = ["keyError","apiStatus","apiEndpoint"].includes(data.error) ? data.error : "ai_"+data.error;
            if (op==="models") catalogState="unavailable";
            return;
        }
        if (op==="models") {
            catalog = (data.models || []).filter(r=>r && r.id && Chat.modelValid(r.id));
            catalogState = "live";
            managed(op,managementId);
            return;
        }
        const item=data.connection;
        const id=data.removed || (item && item.id);
        if (!Chat.isApi(id) || (op!=="save" && id!==managementId)) return;
        const updated=connections.filter(c=>c.id!==id);
        if (item) updated.push(item);
        plugin.setSetting("apiConnections",updated);
        if (op==="delete") {
            const saved=Object.assign({},plugin.setting("aiModels",{}));
            delete saved[id];
            plugin.setSetting("aiModels",saved);
            clearModels();
        }
        managed(op,id);
    }
    Timer {
        id: manageTimeout
        interval: 50000
        onTriggered: { ai.stopManagement(); ai.managementError="ai_timeout"; ai.catalogState="unavailable"; }
    }
    Process {
        id: manager
        command: ["python3","-I","-B",ai.plugin ? ai.plugin.path+"/api_bridge.py" : ""]
        stdinEnabled: true
        stdout: SplitParser { onRead: line => ai.result(line) }
        onStarted: {
            const fn=ai.startManagement;
            ai.startManagement=null;
            if (!fn || !ai.allowed || (ai.managementOp==="models" && !ai.online)) { signal(15); return; }
            fn();
        }
        onExited: if (ai.managementOp) ai.result('{"error":"failed"}')
    }

    // Process is needed for stdin, incremental replies and targeted cancellation.
    // The bridge takes stdin. Only the explicitly confirmed agentapi handoff uses CLI argv.
    Process {
        id: monitor
        command: ["python3", "-B", ai.plugin ? ai.plugin.path + "/assistant.py" : "", "watch"]
        running: ai.watching
        stdout: SplitParser { onRead: line => { if (ai.watching) ai.acceptStatus(line); } }
        onExited: if (ai.watching) {
            ai.monitorError = "python";
            ai.providers = {};
        }
    }
    Process {
        id: request
        command: ["python3", "-B", ai.plugin ? ai.plugin.path + "/assistant.py" : "", "chat"]
        stdinEnabled: true
        stdout: SplitParser { onRead: line => ai.receive(line) }
        onStarted: {
            if (!ai.allowed || !ai.busy || ai.cancelled) { request.signal(15); return; }
            write(ai.payload + "\n");
            ai.payload = "";
        }
        onExited: {
            if (ai.busy && !ai.completed) ai.finish(ai.cancelled ? "stopped" : "failed");
        }
    }
}
