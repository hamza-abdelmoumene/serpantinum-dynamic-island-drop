.pragma library

const languages = {"en": "English", "fr": "Français", "ua": "Українська", "ru": "Русский", "de": "Deutsch", "es": "Español", "it": "Italiano", "hy": "Հայերեն", "vi": "Tiếng Việt", "ko": "한국어", "pt": "Português", "az": "Azərbaycanca", "ar": "العربية", "ja": "日本語", "zh": "简体中文", "zh_tw": "繁體中文", "pl": "Polski", "tr": "Türkçe", "id": "Bahasa Indonesia", "nl": "Nederlands", "fa": "فارسی", "hi": "हिन्दी", "bg": "Български", "hr": "Hrvatski", "sr": "Српски (ћирилица)", "bn": "বাংলা"}

const pages = [
    { key: "appearance", fields: [
        { key: "language", initial: "systemLanguage", choices: ["systemLanguage"].concat(Object.keys(languages)) },
        { key: "autoOpacity", initial: true },
        { key: "followTheme", initial: false },
        { key: "barMode", initial: false, hint: "barHint" },
        { key: "edgeDrop", initial: true, hint: "edgeDropHint" },
        { key: "accent", initial: "blue", swatches: ["blue", "mauve", "teal", "peach", "green", "pink"] },
        { key: "placement", initial: "topCenter", choices: ["topLeft", "topCenter", "topRight", "bottomLeft", "bottomCenter", "bottomRight"] },
        { key: "islandWidth", initial: 324, min: 280, max: 500, step: 2, unit: "px" },
        { key: "topGap", initial: 10, min: 0, max: 150, step: 2, unit: "px" },
        { key: "shape", initial: "round", choices: ["round", "theme", "soft"] },
        { key: "background", initial: "base", choices: ["base", "mantle", "crust", "surface0"] },
        { key: "motion", initial: "smooth", choices: ["off", "quick", "smooth", "relaxed"] },
        { key: "idleHandle", initial: true, hint: "idleDesc" },
        { key: "splitActivities", initial: true },
        { key: "gestures", initial: true, hint: "gestureHint" },
        { key: "idleClock", initial: true, when: "idleHandle" },
        { key: "autoCollapse", initial: true, hint: "autoCollapseHint" },
        { key: "collapseDelay", initial: 2, min: 1, max: 10, step: 1, unit: "sec", when: "autoCollapse" }
    ] },
    { key: "player", fields: [
        { key: "compactStyle", initial: "minimal", choices: ["minimal", "controls"] },
        { key: "showCover", initial: true },
        { key: "secondLine", initial: "artist", choices: ["artist", "sourceName", "both"] },
        { key: "progress", initial: true },
        { key: "spectrum", initial: true },
        { key: "barsCount", initial: 7, min: 4, max: 12, when: "spectrum" },
        { key: "seekStep", initial: 10, min: 5, max: 30, step: 5, unit: "sec" },
        { key: "pausedSec", initial: 15, min: 0, max: 120, step: 5, unit: "sec", hint: "pausedDesc" },
        { key: "lyrics", initial: false, hint: "lyricsDesc" }
    ] },
    { key: "files", fields: [
        { key: "shelfEnabled", initial: true, hint: "shelfDesc" },
        { key: "fileAction", initial: "copy", choices: ["copy", "move"], hint: "fileActionDesc", when: "shelfEnabled" },
        { key: "revealMs", initial: 180, min: 0, max: 800, step: 20, unit: "ms", when: "shelfEnabled" },
        { key: "lingerMs", initial: 300, min: 0, max: 1500, step: 50, unit: "ms", when: "shelfEnabled" },
        { key: "maxRows", initial: 4, min: 1, max: 6, when: "shelfEnabled" },
        { key: "imagePreview", initial: true, when: "shelfEnabled" },
        { key: "expiry", initial: 0, min: 0, max: 120, step: 5, unit: "minutes", when: "shelfEnabled", hint: "expiryHint" },
        { key: "showFileIcon", initial: true, when: "shelfEnabled" }
    ] },
    { key: "signals", fields: [
        { key: "disableAI", initial: false },
        { key: "liveActivities", initial: true },
        { key: "buildWatch", initial: false, when: "liveActivities", hint: "buildHint" },
        { key: "taskInput", initial: false, when: "liveActivities", hint: "taskHint" },
        { key: "taskPriority", initial: "build", choices: ["build","download","agent"], when: "liveActivities" },
        { key: "headphones", initial: true, hint: "headphoneHint" },
        { key: "volumeHud", initial: false, hint: "volumeDesc" },
        { key: "capsHud", initial: true },
        { key: "notices", initial: false, hint: "noticesDesc" },
        { key: "noticePreview", initial: false, hint: "previewDesc", when: "notices" },
        { key: "downloads", initial: false, when: "liveActivities", hint: "downloadDesc" },
        { key: "downloadNames", initial: false, when: "downloads" }
    ] },
    { key: "assistants", fields: [
        { key: "provider", initial: "codex", choices: [] },
        { key: "saveHistory", initial: false, hint: "saveHint" },
        { key: "aiWatch", initial: false, when: "liveActivities", hint: "watchDesc" },
        { key: "aiIndicator", initial: true, hint: "indicatorDesc" },
        { key: "personalContext", initial: false, hint: "personalHint" },
        { key: "enterSends", initial: true, hint: "enterDesc" }
    ] }
]

const fields = {}
for (const page of pages) {
    for (const field of page.fields) fields[field.key] = field;
}

// Read the raw profiles: Studio.clean fills in both fields even for a new layout.
function hasSurface(layout) {
    return !!layout && (Number.isFinite(layout.opacity) || Number.isFinite(layout.frost));
}

function automaticOpacity(plugin) {
    const selected = plugin.setting("autoOpacity", null);
    if (typeof selected === "boolean") return selected;
    if (hasSurface(plugin.setting("studioLayout", null))) return false;
    const screens = plugin.setting("studioScreens", null);
    return !screens || !Object.keys(screens).some(key => key.startsWith("screen/") && hasSurface(screens[key]));
}

// A first save adds opacity and frost even when only a tab was edited.
// Record the current mode before changing the data used for inference.
function rememberOpacityMode(plugin) {
    if (typeof plugin.setting("autoOpacity", null) !== "boolean")
        plugin.setSetting("autoOpacity", automaticOpacity(plugin));
}

function read(plugin, key) {
    if (key === "autoOpacity" && plugin) return automaticOpacity(plugin);
    const field = fields[key];
    const value = plugin ? plugin.setting(key, field.initial) : field.initial;
    if (key === "provider") return typeof value === "string" && /^[a-z][a-z0-9_-]{0,47}$/.test(value) && value !== "constructor" ? value : field.initial;
    if (typeof field.initial === "boolean")
        return typeof value === "boolean" ? value : field.initial;
    if (typeof field.initial === "number")
        return Number.isFinite(value) ? Math.max(field.min, Math.min(field.max, Math.round(value))) : field.initial;
    return (field.choices || field.swatches).includes(value) ? value : field.initial;
}

function motionMs(plugin) {
    return ({off: 0, quick: 140, smooth: 245, relaxed: 380})[read(plugin, "motion")];
}
