# Dynamic Island Drop

[MrQuster's Dynamic Island](https://github.com/MrQuster/serpantinum-dynamic-island), hidden until you want it. Rest the pointer on the top middle of the screen and the island drops from the edge, over the bar. Move away and it slides back up.

![The island drops from the top edge of the screen: player, focus timer and running tasks](preview.png)

This is a modified version of Dynamic Island 0.4.2. The music player, chat, notes, timer, translation, calendar, phone and file shelf are MrQuster's work and work the same way. Please report problems with the drop here, not to the original.

## Install

You need Serpantinum 2.8.0 or newer and `python3`. Disable or remove the original Dynamic Island first: use only one of the two.

```sh
serpantinum plugin install Hamza-Abdelmoumene/serpantinum-dynamic-island-drop
```

## What is different

- Rest the pointer on the top middle of the screen. A small tab peeks out, and a moment later the island drops. A click on the edge drops it at once, and a quick pass does nothing.
- It opens on the player while music is playing, and otherwise on the page you used last.
- If you only looked, it goes back soon after the pointer leaves. After a click it follows **Collapse delay**. A chat you use stays open.
- Drag files to the same place to put them on the shelf.
- It stays away while an app is fullscreen, and closes when you open another popup of the shell.
- It works with the bar on any side. With a top bar that hides itself, the edge belongs to the bar, so use a shortcut there instead.
- While it waits, no capsule is shown. Turn off **Settings → Style → Drop from the top edge** to get the original behaviour back, with its placements.

Shortcuts work as before:

```sh
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop toggle
```

### Personal context for the chat

Off by default. Switch it on under **Settings → AI → Personal context**, and Claude gets your own notes with each question: what you study, how you like answers, what you are working on. Other assistants never get them.

- The notes are in `~/.local/share/serpantinum/plugin-data/hamza-abdelmoumene.dynamic-island-drop/context.md`. The file is created and opened the first time. Later: `serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop context`.
- They are not part of the plugin's settings, so they do not leave with a preset. They are sent to Claude when you ask something, so do not write passwords there.
- For notes that change, such as the tasks of today, put a Python program named `context.py` in the same folder. It runs before each question and prints `{"text": "...", "tools": []}`. `tools` may name Claude connectors that a chat can use, such as `mcp__claude_ai_Google_Calendar__list_events`. A chat uses them without asking, so list only ones that read.

API keys saved in the original are not shared with this version. Add them again if you use them.

## Credits

Dynamic Island is by [MrQuster](https://github.com/MrQuster), under the MIT license. The drop from the top edge is by Hamza-Abdelmoumene, under the same license.

# About Dynamic Island

The rest of this page is the original's own documentation.

The compact island uses the shell theme and stays behind fullscreen applications. Click the clock or media capsule to expand it. Shortcuts open on the focused display. Chat and Notes focus the input immediately. Press Escape to release the keyboard. A left click outside the island immediately folds the panel or hover shelf, even when timed collapse is off. The first click dismisses the island and does not activate the window underneath. After opening a panel by shortcut, the collapse timer waits for the first pointer visit. Move the pointer away for two seconds to collapse it. Returning cancels the timer. An open settings dropdown, model picker or player list pauses auto-collapse. Closing the list starts a fresh countdown if the pointer is outside. The Style settings control placement, size, animation speed and the collapse delay. Use the pencil for notes, the calendar for events and the gear for settings.

## Dynamic Island 0.4.2

- **Tasks** now shows separate sessions for the same AI client. Left-click a row to follow that conversation inside the island. The short suffix helps distinguish sessions. The full ID and client identify the conversation.
- Antigravity and Claude Code use the same working animation as Codex when a live task is confirmed. Recent file changes alone never start the animation.
- **Back** returns to Tasks. **New chat** opens a blank island chat when the Chat tab is enabled. It leaves the selected task running. Return through Tasks to reopen it. Only a matching island chat can be continued here.

## Dynamic Island 0.4.1

- Studio and the expanded island now use the same tab visibility and order. Hiding the active tab selects an available page. Saved profiles restore tabs and widgets, and display layouts inherit shared settings.
- Disconnecting a monitor with the island open no longer triggers a callback on a destroyed window.
- Serpantinum now lists Python 3 and the optional tools used by individual integrations.

## Dynamic Island 0.4.0

- **Live Activities** groups downloads, builds and AI activity. Click the live row to see concurrent tasks. Choose a preferred source under **System → Show first**. Errors and completions briefly take priority. Monitoring builds, downloads and external AI clients is opt-in. Turning off AI removes its rows and controls. [Brand icons](brands/NOTICE.md) are bundled locally.
- Build detection checks the current user's process names and status without reading command lines. Very short builds can be missed. A disappearing process does not prove success. Download size and speed are measured from partial files. A recent session timestamp alone only indicates recent activity.
- **Builder** opens inside plugin settings. Drag items or use the keyboard-accessible arrows, adjust spacing, size, placement and motion, then apply the layout globally or to a display. Reset requires confirmation. The compact and expanded previews reflect current data, including playback, cover changes, timers and tasks. The preview uses existing sources, sends no commands and stays idle when data is unavailable.
- Enable **Task updates via IPC** to report progress from your own scripts. Send `task <build|download> <numeric ID> <start|running|paused|success|error> [done total]`. Use a nonnegative integer ID and omit both counters when the total is unknown. Up to 32 reports are kept in memory. Refresh active tasks within ten minutes. Final states expire after six seconds.

```sh
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop task build 8 running 34 50
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop tasks
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop task build 8 success 50 50
```

## Dynamic Island 0.3.5

- An explicit opacity mode takes priority. If the mode was never set, saved layouts with opacity or wallpaper blur keep manual control, including per-screen layouts. New installations follow the shell.
- The API key field uses the shell font. If a provider rejects a key, the message asks you to check the key. CLI sign-in errors keep their own message.

## Dynamic Island 0.3.4

- Choose one of six fixed positions under **Settings → Style → Placement**. Older free-position layouts follow this setting, which defaults to top center.
- To dock, add Dynamic Island in **Serpantinum → Settings → Bar → General**, then enable **Style → Bar module** in the plugin. Outputs without a module use the fixed position. Left click opens the panel, right click opens settings and middle click toggles playback. The shell owns bar placement.
- **Use Serpantinum opacity** follows the shell’s element opacity by default. Turn it off in Style for a 0–100% background slider. The saved layout opacity and wallpaper blur return. **Use shell colors** is independent. The bar module uses the existing bar background in automatic mode.
- **System → Disable AI** removes the AI settings page, chat, activity and permission controls. It cancels plugin requests and stops discovery and monitoring. Existing settings and grants are retained. A task already handed off to another application belongs to that application.
- The selector lists detected clients. Search by name, use the wheel or swipe. Unsupported installations such as desktop-only Cursor or Copilot CLI have a status instead of a send action. Refresh OpenCode to query its CLI. Codex uses its local catalog, Claude and Gemini CLI use aliases. Detection checks executable paths without starting clients.
- Use **Chat → assistant → +** to add an API connection. Choose a preset or a custom OpenAI Chat Completions, Anthropic Messages, Gemini or Ollama endpoint. Include the API prefix in the base URL, e.g. `http://127.0.0.1:1234/v1` for LM Studio. Only loopback permits HTTP. Select a saved connection to request models. Refresh checks its model listing. If unavailable, enter the model ID in search and press ✓. A listed model may require specific account permissions or another endpoint. A message is sent only when you press Send.
- Credentials require `secret-tool` (libsecret) and an unlocked Secret Service. The settings contain connection metadata, including the address and model, so never embed a secret in those fields. Use the gear to replace a key or confirm deletion. Remove saved keys before uninstalling the plugin. A changed destination requires a new connection. Only connect to trusted servers. The bridge ignores proxy environment variables and refuses redirects. API chats have no system tools.
- The adapter registry is in `adapters.py`. Add a binary and capabilities there, implement its CLI invocation and output handling in `assistant.py` and listing in `models.py`. API presets are defined in `api_bridge.py`. The new languages include machine-assisted translations.

## Stable hover on Sway · 0.3.3

The island stays anchored when the file shelf opens. A separate transparent window handles outside clicks and leaves the island and its side capsules interactive.

## Controls and resets · 0.3.1

By default, left-click opens the island, right-click opens settings and double-clicking the clock opens the calendar. Settings transitions and button feedback follow the motion preference.

Each Studio tab has a reset button. Preview layout resets before applying them, or use Undo. Resetting the layout in Profiles keeps saved profiles. Launch and AI access require a second click to confirm. The former clears saved shortcuts, the latter clears client permissions and working folders. Both take effect immediately.

## Studio · 0.3.0

Use the gear or the `settings` IPC command for the five settings tabs in the island. Choose **Builder** there, select **Dynamic Island Studio** in the menu or use the `studio` IPC command to edit layouts. This separate window stays open when the pointer leaves. Layout edits are previewed using the current island state. Studio opens the focused display’s layout if customized. Select **All displays** to edit the shared layout. Drag rows by their handles and press **Apply** to save. Undo walks back recent layout edits. Under Position, choose a display and restore its defaults to inherit the global layout.

- **Widgets** assigns each item to the main, left or right capsule. Auto hides unavailable data. **Tabs** sets the starting page, visibility, order, labels and icons. Off removes the page and disables its shortcuts. If you hide the current tab, the island selects an available page or opens settings when none remain. Display profiles inherit the shared layout except for fields you customize for that display.
- **Style**, **Position** and **Gestures** control colors, wallpaper blur, dimensions, transitions and pointer actions. The preview illustrates the layout and scales it to fit.
- **Profiles** includes four presets and up to 24 named local styles. Export fills the JSON box for copying. Paste JSON there and import it to preview a layout. Check custom labels before sharing. Local commands, folders, grants and conversations stay out of the export.
- The island settings, **Launch** and **AI access** save separately and immediately. Only add trusted launches. A command is a JSON argument list, for example `["kate","/tmp/example.txt"]`. There is no implicit shell expansion.
- A changing MPRIS duration while Firefox buffers a track no longer cancels a pending seek.

## Dynamic Island 0.2.1

The marketplace installs the latest approved version. The GitHub command above installs directly from this repository.

- Choose Timer for a countdown, stopwatch or 25-minute focus session. Start the five-minute break when ready. The compact panel can show a separate timer, assistant activity and Bluetooth headphone battery alongside music. Battery data depends on the connected device and the default adapter. Timers stop on plugin reload.
- Scroll over music to change volume, scroll sideways to change tracks and middle-click for play/pause. Double-click the clock for the calendar. Gestures and separate activities can be disabled in settings.
- Drop text on the island or open Translate. Translation requires Live Translate 1.2 and IPC permission. Press Translate to send the text to the configured service. Screen area opens the OCR editor. Notes creates a shared note. Chat appends to a draft and waits for you to send it.
- Select several files with the checkboxes or right-click. Drag the group or choose ZIP. Archives use regular local files only, up to 256 files and 512 MiB total. They stay in the plugin data directory under `archives/`. Expiry removes only unpinned shelf links. Original files and generated archives remain on disk.
- Chat displays partial replies when the client provides them. Some clients, including agy, only return the final response. Saving history is off by default. Enabling it saves completed turns and drafts from memory in `private/chat.json` under plugin data, locally without encryption. The store keeps up to 16 conversations of 40 messages each, subject to a total size limit. Disabling it removes that file when command access is available. Other clients may keep their own history.
- Settings now keep the navigation fixed while scrolling the selected section. Transitions respect the animation speed, including Off.

## Chat access

Use the shield above the composer. The island starts in **Chat only**. Your choice is separate for each client and remains in local plugin settings across reloads. Ollama only generates text. Legacy Antigravity handoff uses its existing separate confirmation.

- **Chat only** uses the original chat profile in a temporary directory. It requests a text answer and applies each client's available restrictions.
- **Ask each time** lets you choose chat, auto or full for each submitted task. The decision covers the entire task. Cancelling keeps the draft.
- **Auto** allows client tools. Codex uses workspace-write, agy uses auto mode with its sandbox, and Gemini requests sandboxed auto-edit. Claude Code uses restricted file tools. OpenCode allows read, search and edit tools and denies external directories. Client versions and local policies affect these controls. The island does not retry with broader permissions if the client fails.
- **Full access** in the shield menu or Studio requires confirmation for the selected client. It applies to all its models and future tasks until revoked. It requests unrestricted tools from the client under your own account. The client can read, transmit, modify or delete files and run commands without further prompts from the island. This does not grant administrator privileges. For one task only, use **Ask each time** and confirm **Allow once**. To revoke a saved grant, change that client’s mode or reset all clients in Studio.

Auto and full tasks receive only the current prompt. Their working folders are `~/Dynamic Island/<client>/auto` and `~/Dynamic Island/<client>/full`. Files there remain after closing the chat. Studio can override the working folder per client with an existing user-owned directory that is not a symlink or writable by others. Full access can reach other paths too. The chat history setting is independent of these files.

## External conversations and privacy

Enable **Live Activities**, **Watch AI activity** and the activity indicator to see external tasks. Monitoring is off by default. It requires `python3` and **Run commands** (`exec`). Monitoring and reading a selected local conversation require no network permission, API key or extra Python packages. The plugin checks local processes and session metadata roughly every 2.5 seconds. It does not start an external client to check its status.

| Client | Local source and limitations |
| --- | --- |
| Codex | The latest unfinished turn in the local thread database identifies a working session. |
| Antigravity | A running or busy cascade and a held Linux session lock are required. A stale step or a timestamp alone is insufficient. The viewer reads supported local conversation databases. |
| OpenCode | Session busy and idle times identify activity. Archived and suspended sessions are excluded. |
| Claude Code | A busy session must match the running process ID and its start time. History requires an unambiguous matching JSONL transcript. |
| Gemini CLI | Recent activity only. A matching JSONL metadata header can identify a session. A legacy JSON timestamp alone cannot identify a conversation. |
| Other clients and APIs | Requests sent from the island use their own local chat. Detecting a client or server does not establish an external conversation. |

**External conversations are read-only.** Only opening a task starts its transcript reader. It refreshes the selected conversation while the view is open. Local formats and permissions vary. The viewer shows up to 60 recent user and assistant messages within 64,000 characters. Large records and unsupported formats may be omitted. If the source is missing or ambiguous, the island reports that history is unavailable.

External messages stay out of the island’s saved chat history and model requests. Up to eight recently opened links are kept in memory. Hiding the island, locking the screen or stopping monitoring clears external links. A reload clears these links and temporary local branches. Saving ordinary island chats is a separate option that stores unencrypted data in `private/chat.json`.

## Permissions and data

| Permission | What uses it |
| --- | --- |
| `media` | MPRIS players, local artwork, metadata, playback controls and seeking. |
| `audio` | Optional volume and mute indicators (off by default), the visualizer and fallback playback metadata from PipeWire. |
| `notifications` | Optional notification display and actions. Notifications and text previews are off by default. |
| `exec` | Bundled Python helpers for client discovery, model lists, chat, activity monitoring, reading a selected local conversation, optional download indicators, private notes and optional chat files, shelf archives and KDE Connect. |
| `ipc` | In-process communication with Live Translate. |
| `network` | Bluetooth headphone status and requests through configured online AI clients, the Antigravity model catalog and KDE Connect transfers. Local Ollama uses the loopback endpoint at `127.0.0.1:11434`. |

- **Notes** opens Serpantinum's Quick Actions notebook. Edits, pins and confirmed deletions apply to both views. The plugin accesses the native `quickactions/notes.json` file and the shell's loaded Notes panel. There is no dedicated Notes API in 2.8.0. Keep backups of important notes. The calendar and pinned file paths use plugin settings. Notes and shelf contents are not added to AI prompts.
- **Chat** requires a configured API connection or a separately installed and configured client. Messages and thread context go to the selected client. By default drafts stay in memory until reload. Clients may keep their own logs and use account quota. The older Antigravity `agentapi` handoff requires explicit confirmation because the prompt is visible in process arguments.
- **Files** remain at their original paths when placed on the shelf. The receiving app handles copy or move on drag-out. Phone transfers require an available paired device, a selected file and an explicit send action.
- **Programs**. Python 3 is required. Optional programs include `xdg-open` for links, `xdg-user-dir` for the downloads folder, `kdeconnect-cli` and `busctl` for phone integration, and `secret-tool` with Secret Service for API keys. Chat clients are optional. The plugin can use `codex`, `claude`, `opencode`, `agy`, legacy `agentapi`, `gemini`, `ollama` or `aider`. Cursor model discovery supports `cursor-agent` or Cursor’s `agent`. The plugin does not install these programs.

## По-русски

Плагин для Serpantinum 2.8.0 и новее, API 1. Для установки из GitHub используйте команду выше. Для разработки из постоянного каталога плагина выполните

```sh
serpantinum plugin validate .
serpantinum plugin link .
```

Включите Dynamic Island в настройках плагинов. Используйте только одну установленную копию.

## Изменения в 0.4.2

- В «Задачах» у каждого сеанса ИИ своя строка. Нажмите на неё левой кнопкой мыши, чтобы открыть диалог внутри островка. Короткий суффикс помогает различать сеансы. Для открытия используются имя клиента и полный идентификатор.
- При подтверждённой работе Antigravity и Claude Code появляется такая же анимация, как у Codex. Изменение времени записи файла само по себе её не запускает.
- «Назад» возвращает к задачам. Если вкладка «Чат» включена, кнопка «Новый чат» открывает пустой диалог островка. Текущая задача продолжает работать, к ней можно вернуться через «Задачи».

## Изменения в 0.4.1

- Видимость и порядок вкладок в конструкторе и раскрытом островке совпадают. При отключении активной вкладки островок выбирает доступную страницу. Профили восстанавливают вкладки и виджеты, а экраны наследуют общие настройки.
- При отключении монитора с раскрытым островком отложенный вызов больше не обращается к удалённому окну.
- Serpantinum показывает Python 3 и необязательные программы для отдельных функций.

## Изменения в 0.4.0

- **Активные задачи** объединяют загрузки, сборки и работу ИИ. Нажмите на строку в капсуле, чтобы увидеть все задачи. В разделе «Система» выберите, что показывать первым. Ошибки и завершённые задачи ненадолго получают приоритет. Отслеживание сборок, загрузок и внешних ИИ-клиентов включается отдельно. При отключении ИИ его строки и элементы управления исчезают. [Логотипы](brands/NOTICE.md) хранятся локально.
- Для сборок плагин проверяет имена и состояние процессов текущего пользователя без чтения командной строки. Короткую сборку можно пропустить. Если код выхода неизвестен, исчезновение процесса не считается успехом. Для загрузок плагин измеряет размер и скорость по временным файлам. Если о сеансе ИИ известно только время обновления, он показывается как недавний.
- В настройках плагина откройте «Конструктор». Перетаскивайте элементы или используйте кнопки со стрелками с клавиатуры. Меняйте размеры, отступы, положение и скорость переходов для всех экранов или отдельного монитора. Сброс требует подтверждения. В компактном и раскрытом предпросмотре видны текущие данные, включая обложку, воспроизведение, таймеры и задачи. Предпросмотр использует существующие источники и не отправляет команды. Без данных он остаётся в состоянии покоя.
- Включите «Задачи через IPC», чтобы передавать ход работы из скриптов. Формат команды — `task <build|download> <номер> <start|running|paused|success|error> [готово всего]`. Номер — целое число от нуля. Если объём работы неизвестен, пропустите оба счётчика. В памяти хранится до 32 таких задач. Обновляйте активные задачи чаще чем раз в десять минут. Итог виден шесть секунд.

```sh
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop task build 8 running 34 50
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop tasks
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop task build 8 success 50 50
```

## Изменения в 0.3.5

- Выбранный режим непрозрачности сохраняется. Если режим ещё не задан, макеты с заданной непрозрачностью или размытием остаются в ручном режиме. Это касается и макетов отдельных экранов. При новой установке действует настройка оболочки.
- Поле API-ключа использует шрифт оболочки. Если провайдер отклонил ключ, плагин предлагает проверить его. Для входа в клиент командной строки остаётся отдельная подсказка.

## Изменения в 0.3.4

- Выберите одну из шести фиксированных позиций в разделе **Настройки → Вид → Расположение**. Старые макеты со свободным размещением используют эту настройку. По умолчанию островок закреплён сверху по центру.
- Добавьте Dynamic Island в **Serpantinum → Настройки → Панель → Основные**. Затем в настройках островка включите **Вид → В системной панели**. На экранах без модуля островок останется на выбранной фиксированной позиции. Левый клик открывает меню, правый открывает настройки, средний переключает воспроизведение.
- В разделе «Вид» по умолчанию включена «Непрозрачность как в Serpantinum». Отключите её, чтобы вернуть настройки макета и менять непрозрачность фона ползунком от 0 до 100%. Цвета оболочки включаются отдельно. В режиме панели при автоматической настройке используется фон самой панели.
- **Система → Отключить ИИ** убирает чат и настройки ИИ, останавливает мониторинг, поиск клиентов и запросы плагина. При включении восстанавливаются прежние настройки и разрешения. Плагин не управляет задачами, уже переданными другому приложению.
- Список клиентов обновляется автоматически. У приложений без поддержки чата есть отдельная пометка. В меню можно искать по имени, листать колесом и тачпадом. Кнопка обновления у OpenCode запрашивает список через CLI.
- В чате откройте список помощников и нажмите **+**. Укажите сервис или совместимый API. Для локального LM Studio подойдёт `http://127.0.0.1:1234/v1`. Подключение по HTTP допускается только на этом компьютере. После сохранения выберите подключение, чтобы запросить список моделей, или введите идентификатор в поиске и нажмите галочку. Доступность списка не гарантирует права на каждую модель. Для Sonar и Z.ai укажите модель вручную.
- Вставляйте ключ только в скрытое поле. Адрес и выбранная модель сохраняются в настройках. Для ключей нужны `secret-tool` из libsecret и разблокированное хранилище Secret Service. Через шестерёнку можно заменить ключ или удалить подключение вместе с ключом. Перед удалением плагина удалите ненужные подключения. Новый адрес требует отдельного подключения. Доверяйте только проверенным серверам. У чатов через API нет доступа к командам системы.
- Новые локализации частично переведены автоматически.

## Наведение в Sway · 0.3.3

Островок остаётся на месте при появлении файловой полки. Клики снаружи обрабатывает отдельное прозрачное окно. Оно пропускает нажатия на островок и боковые капсулы.

## Управление и сброс · 0.3.1

По умолчанию левый клик открывает островок, правый — настройки, двойной клик по часам — календарь. Переходы в настройках и отклик кнопок учитывают выбранный режим анимации.

В каждой вкладке конструктора есть кнопка сброса. Изменения макета можно посмотреть и отменить до применения. В «Профилях» сброс макета сохраняет именованные профили. В «Запуске» повторное нажатие сразу удаляет ярлыки, в «Доступе ИИ» — сбрасывает права и рабочие папки клиентов.

## Конструктор · 0.3.0

Шестерёнка или команда IPC `settings` открывает пять вкладок настроек внутри островка. Кнопка «Конструктор» открывает отдельное окно редактирования макета. Его можно открыть и из меню Serpantinum или командой IPC `studio`. Если у активного экрана есть свои настройки, конструктор открывает его макет. Для изменения общего макета выберите «Все экраны». Для сохранения макета нажмите «Применить». В разделе «Позиция» кнопка «По умолчанию» возвращает выбранному экрану общую раскладку.

- В «Виджетах» перетащите строку за маркер и выберите капсулу. В режиме «Авто» виджет появляется при наличии данных. Предпросмотр показывает текущие данные и подстраивается под размер окна.
- Во «Вкладках» меняются порядок, видимость, подписи, значки и стартовая страница. Отключённые страницы недоступны и по горячим клавишам. Если отключить текущую вкладку, островок выберет доступную или откроет настройки, когда все вкладки отключены. Каждый экран наследует общий макет с учётом своих индивидуальных изменений. В отдельных разделах настраиваются цвета, размытие, размеры, анимации и действия мыши.
- В «Профилях» есть четыре готовых варианта и до 24 своих. Экспорт заполняет поле JSON для копирования. Для импорта вставьте JSON в это поле и проверьте результат. Перед отправкой проверьте свои подписи. Команды, рабочие папки, права и переписка в профиль не попадают.
- Настройки внутри островка и изменения в разделах «Запуск» и «Доступ ИИ» сохраняются сразу. Добавляйте только доверенные команды. Аргументы задаются массивом JSON, например `["kate","/tmp/example.txt"]`.
- Перемотка в Firefox продолжает работать, когда длительность песни меняется при загрузке.

## Новое в версии 0.2.1

- Вкладка таймера объединяет обратный отсчёт, секундомер, фокус на 25 минут и перерыв на 5 минут. В компактном режиме рядом с музыкой можно показывать таймер, активность ИИ и заряд Bluetooth-наушников, если устройство сообщает его.
- Колесо над плеером меняет громкость, горизонтальная прокрутка переключает треки, средняя кнопка ставит на паузу и возобновляет воспроизведение. Двойной щелчок по часам открывает календарь.
- Перетащите текст в островок и выберите перевод, заметки или черновик чата. Для перевода нужен Live Translate 1.2 с разрешённой связью между плагинами. Кнопка выбора области открывает редактор распознанного текста.
- На полке можно отметить несколько файлов и перетащить их вместе или собрать в ZIP. Архивы остаются в каталоге данных плагина в папке `archives/`. Автоочистка снимает только незакреплённые ссылки.
- В настройках ИИ можно включить локальное сохранение переписки и черновиков. Файл `private/chat.json` хранится без шифрования. При отключении опции он удаляется, для этого нужен доступ к запуску команд.

## Управление

- Откройте островок через меню Serpantinum. При воспроизведении он показывает трек. Для выбора плеера и управления нужны метаданные и команды MPRIS. Для некоторых других источников доступны только сведения о музыкальном потоке PipeWire. Островки на всех экранах синхронно обновляют обложку, в том числе при смене трека с тем же путём к файлу. Плагин не скачивает обложки сам и зависит от данных плеера и кэша оболочки. Строка песни возможна при наличии синхронизированного текста у оболочки.
- В разделе «Настройки → Вид → Язык» можно выбрать любой из 26 языков или следовать языку Serpantinum. По умолчанию островок использует тему оболочки и её формат часов. В компактном режиме он скрывается за полноэкранными приложениями. В разделе внешнего вида можно отключить «Часы в простое», чтобы вернуть полоску, или скрыть весь островок в простое. Закрепления остаются видны. При воспроизведении или активности помощника показывается соответствующая панель. Через 2 секунды после ухода курсора панель сворачивается. Возврат указателя отменяет отсчёт. Пока открыт список в настройках, выбор модели или плеера, островок остаётся раскрытым. Если после закрытия списка указатель снаружи, отсчёт начинается заново. Если курсор снаружи, каждое изменение текста начинает отсчёт заново. Во время перетаскивания и ввода через IME таймер приостановлен. После открытия командой отсчёт начнётся только после первого наведения и ухода указателя. Команды открывают островок на активном экране. В чате и заметках сразу можно печатать. Чтобы вернуть клавиатуру приложению, нажмите Esc. Левый клик за пределами островка сразу сворачивает открытую панель или полку, даже если автосворачивание выключено. Первый клик закрывает островок и не передаётся окну под ним. В разделе внешнего вида можно отключить автосворачивание или выбрать задержку от 1 до 10 секунд. Размер, положение, фон, акцент, форма и скорость анимации настраиваются. Тот же параметр управляет переходами внутри островка. Режим без анимации сразу завершает сдвиг страниц.
- Наведите указатель или перетащите локальные файлы на островок, чтобы открыть полку. На полке хранятся ссылки на пути. Закреплённые пути переживают перезапуск. Управляющие символы в именах из старых закреплений отображаются в виде кодов, например %09 для табуляции. Новые файлы с такими именами не принимаются. Снятие с полки не удаляет оригинал. Для перетаскивания из полки по умолчанию запрашивается копирование. Перемещение можно выбрать в настройках. Итоговое действие зависит от принимающего приложения. В режиме переноса получатель может выбрать копирование. Полка убирает ссылки только после подтверждённого переноса всего набора: все исходные пути наблюдались в начале и затем исчезли. Если переместилась лишь часть, приложение отказалось, файл уже отсутствовал или приёмник не подтвердил действие, все ссылки и пины остаются. Устаревшую ссылку можно убрать вручную.
- Вкладка «Заметки» показывает записи Serpantinum из раздела быстрых действий. В списке доступны названия, даты, поиск по названию и закрепления. Откройте запись для редактирования и предпросмотра Markdown. Плагин сохраняет изменения после паузы в 650 мс или при уходе с вкладки. Удаление с подтверждением действует в обеих панелях. Календарь остаётся в настройках плагина.
- Для записей с предыдущей версии есть кнопка «Импорт из островка». Она переносит тексты без дублей и оставляет резервную копию в старых настройках. При конфликте можно сохранить черновик отдельной записью. Несохранённый черновик доступен в памяти до перезагрузки плагина.
- В Serpantinum 2.8.0 используется штатный файл quickactions/notes.json из каталога состояния, определённого оболочкой. Если его ещё нет, запуск команд и Python 3 позволяют создать файл с правами 0600. Без этого разрешения создайте первую запись в штатной панели. Существующий файл сохраняет свои права. Данные хранятся локально без шифрования. Плагин не передаёт записи помощникам или внешним сервисам.
- Уведомления, их предпросмотр и индикаторы загрузок можно включить отдельно. Для ответа нужны поддержка со стороны приложения и подтверждение функции в SDK. В Serpantinum 2.8.0 SDK не сообщает о поддержке встроенного ответа, поэтому поле скрыто. Загрузки распознаются по временным файлам, это не общий менеджер загрузок. Индикатор использует только метаданные из каталога загрузок XDG (не более 128 временных файлов за опрос); если каталог отключён, он не сканирует домашнюю папку. Завершение распознаётся только при замене временного имени итоговым с сохранением идентичности обычного файла. При недостаточной информации завершение не показывается.
- Для телефона нужен kdeconnect-cli и уже сопряжённое доступное устройство. Выберите телефон, даже если он один, затем файл и «Отправить файл». Перед передачей повторно проверяется доступность выбранного ID; положительный ответ CLI означает передачу KDE Connect, а не подтверждение доставки телефоном.

## Доступ помощника

Нажмите кнопку со щитом над полем ввода. По умолчанию выбран режим «Только чат». Островок запоминает режим отдельно для каждого клиента, в том числе после перезагрузки. У Ollama и старого agentapi этого переключателя нет.

- «Спрашивать» позволяет выбрать права перед отправкой каждой задачи. Разрешение действует на задачу целиком. При отмене текст останется в поле ввода.
- «Авто» разрешает инструменты с ограничениями клиента. Codex получает запись в рабочую папку, agy и Gemini используют свою песочницу, Claude Code и OpenCode получают ограниченный набор файловых инструментов.
- «Полный доступ» в меню щита или конструкторе включается после подтверждения для выбранного клиента и всех его моделей. До отзыва разрешения клиент сможет читать, передавать, изменять и удалять файлы и выполнять команды с правами пользователя. Права администратора не выдаются. Для одной задачи выберите «Спрашивать» и «Разрешить один раз». Чтобы отозвать постоянное разрешение, смените режим конкретного клиента или сбросьте права всех клиентов в конструкторе.

В «Авто» и «Полном доступе» помощник получает только текущий запрос. Результаты работы в `~/Dynamic Island/<клиент>/auto` и `~/Dynamic Island/<клиент>/full` остаются на диске после закрытия чата. Рабочую папку можно сменить для каждого клиента. Укажите существующий каталог, который принадлежит вам, не является символьной ссылкой и закрыт для записи другим пользователям. Полный доступ распространяется и на другие папки.

## Чат и приватность

Для вспомогательных скриптов нужен `python3` в PATH сеанса и разрешение «Запуск команд» (`exec`). Остальные программы в манифесте необязательны. Для ссылок используется `xdg-open`, для поиска папки загрузок — `xdg-user-dir`, для телефона — `kdeconnect-cli` и `busctl`, для ключей API — `secret-tool` и служба Secret Service. Для поиска моделей Cursor подходят `cursor-agent` или `agent` от Cursor. Клиенты устанавливаются отдельно.

Разрешения `media` и `audio` нужны для плеера и звука, `notifications` — для уведомлений, `ipc` — для связи с переводчиком, `network` — для сетевых запросов, состояния Bluetooth-наушников и передачи файлов на телефон. Для мониторинга ИИ и чтения выбранного локального диалога разрешение на сеть и ключ API не нужны.

Чат использует установленные и настроенные пользователем программы Codex (ChatGPT через CLI), Claude Code, OpenCode, Gemini CLI, Aider, Ollama и Antigravity (agy). Поддержка флагов зависит от версии CLI. Вход выполняется отдельно. Для Ollama нужна уже установленная локальная модель. Плагин перечисляет модели через `ollama list`, сверяет локальные метаданные через `/api/show` и отправляет текст только на `/api/generate` по адресу 127.0.0.1:11434. Для автовыбора рассматриваются первые 128 допустимых имён; другую локальную модель можно указать явно. Для обоих запросов нужен сервер с поддержкой явного суффикса источника `:local`; на более старой версии обновите Ollama. Подмена выбранного тега облачным псевдонимом между вызовами не переключает источник. Облачные теги и псевдонимы с remote_host/remote_model пропускаются. Команды pull и run не используются: исчезнувшая модель даст ошибку без загрузки. Ожидается доверенный локальный сервер. Для строгого запрета облака на самом сервере см. [Ollama FAQ](https://docs.ollama.com/faq).

В чате нажмите на название помощника вверху, выберите клиента и нажмите на модель. Выбор сохранится отдельно для каждого клиента. Для возврата к настройкам клиента выберите «Авто». Кнопка с круговой стрелкой обновляет список. Можно выбрать строку стрелками и подтвердить клавишей Enter. Ранее введённая вручную модель остаётся доступной как сохранённая.

Codex использует видимые модели из локального каталога. OpenCode показывает избранные и недавние модели из своего локального списка. Claude Code и Gemini CLI предлагают короткие имена моделей, которые обрабатывает сам клиент. Ollama показывает только установленные модели, подтверждённые на локальном сервере. При пустом списке откройте соответствующий клиент и обновите каталог или используйте «Авто».

Для Antigravity нужен отдельный клиент [agy](https://antigravity.google/cli) в PATH сеанса или ~/.local/bin. Войдите через agy login, если потребуется. Только при открытии или обновлении списка Antigravity и наличии разрешений «Запуск команд» и «Сеть» выполняется agy models. Доступные варианты определяет клиент. Для старого значения Helium используется Gemini Helium (High). Список моделей не отправляет сообщений.

В режиме «Только чат» agy передаёт сообщение и контекст выбранного диалога через stdin в отдельном временном каталоге, в режиме plan с флагом sandbox. Ответ появляется после завершения запроса. Оборванные ответы не попадают в контекст следующей реплики. Для старых установок с agentapi без agy остаётся передача задачи в родное приложение только при наличии окружения Antigravity и явном двойном подтверждении. В этом режиме текст задачи виден в аргументах процесса. Не отправляйте секреты. Остановка запроса островка не отменяет задачу, уже переданную другому приложению.

### Внешние диалоги и приватность

Включите активные задачи, наблюдение за ИИ и индикатор активности. По умолчанию наблюдение выключено. Примерно каждые 2,5 секунды островок проверяет локальные процессы и метаданные сеансов. Для этого он не запускает ИИ-клиенты.

| Клиент | Что проверяет островок |
| --- | --- |
| Codex | Последний незавершённый ход в локальной базе диалогов. |
| Antigravity | Состояние работы агента и удерживаемую блокировку сеанса Linux. Оставшегося от прошлой задачи шага или свежей отметки времени недостаточно. |
| OpenCode | Время начала работы и простоя. Архивные и приостановленные сеансы исключены. |
| Claude Code | Статус работы, идентификатор и время запуска процесса. Для истории нужен однозначно определённый журнал JSONL. |
| Gemini CLI | Только недавнюю активность. Для просмотра нужен совпадающий идентификатор в заголовке JSONL. Одной отметки времени старого файла JSON недостаточно. |
| Другие клиенты и API | Запросы из островка привязаны к локальному чату. Само наличие клиента или сервера не подтверждает внешний диалог. |

**Внешние диалоги доступны только для чтения.** Островок читает и обновляет переписку, пока открыт просмотр выбранной задачи. Он показывает до 60 последних сообщений пользователя и ответов в пределах 64 000 символов. Слишком большие записи и неподдерживаемые форматы могут пропускаться. Если источник недоступен или сеанс нельзя определить однозначно, появится сообщение о недоступной истории.

Внешняя переписка не попадает в историю островка и запросы к модели. В памяти остаются до восьми последних ссылок. Внешние ссылки сбрасываются при скрытии островка, блокировке экрана и остановке мониторинга. При перезагрузке плагина ссылки и временные ветки исчезают. Продолжить диалог здесь можно в совпадающем локальном чате.

Внешняя активность определяется по доступным локальным признакам, включая процессы, отметки времени и состояние сеансов. Недавняя активность не гарантирует, что агент сейчас выполняет задачу. По умолчанию слежение за клиентами ИИ и индикатор громкости отключены. Их можно включить в разделах «ИИ» и «Система». По умолчанию диалоги и черновики островка живут в памяти до выгрузки плагина. Внешние инструменты могут сохранять собственную историю.

## IPC и тесты

```sh
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop toggle
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop chat
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop timer
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop translate
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop settings
serpantinum plugin ipc hamza-abdelmoumene.dynamic-island-drop status
python3 -B -m unittest discover -s tests -v
```

Другие команды IPC — open, close, notes, calendar, phone, playPause, previous и next.

## Testing

Use Qt 6 Quick Test with Qt Quick Controls, Effects, QtTest and Qt.labs.folderlistmodel installed. Set `QMLTESTRUNNER` to your Qt 6 runner if it has a different name. Override `SERPANTINUM_SDK` if the shell sources live elsewhere.

```sh
serpantinum plugin validate .
export QMLTESTRUNNER="${QMLTESTRUNNER:-/usr/lib/qt6/bin/qmltestrunner}"
python3 -B -m unittest discover -s tests
imports="$(mktemp -d)"
ln -s "${SERPANTINUM_SDK:-$HOME/.local/share/serpantinum/current/src/quickshell}" "$imports/qs"
QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software "$QMLTESTRUNNER" -import "$imports" -input tests
```

The local checks use synthetic inputs. Playback on physical displays, client availability and sending a file to a phone depend on the desktop session.

## License

[MIT](LICENSE)
