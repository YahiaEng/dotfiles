// CommandMode.qml — the `cmd` word route (quick task 260829-2ov): every leaf
// of `MenuTree.qml` flattened into ONE searchable list, so a command can be
// reached by name instead of by remembering which of the 9 verb roots holds
// it.
//
// ── WHY THIS IS NOT A MODE ON MenuMode.qml ────────────────────────────────
// `MenuMode.qml` BROWSES the tree: `LauncherState.navStack` holds the path,
// the search field filters the CURRENT LEVEL only, and `menu` is listed in
// `LauncherState._stickyModes` precisely so a keystroke there cannot re-route
// the surface (typing "c" to reach "Colour picker" must not fall through to
// the router's no-match branch). This file does the opposite on both counts —
// it ignores `navStack` entirely and it is an ordinary word route, so backing
// the query out of "cmd" returns to apps mode like `pkg`/`icon`/`font` do.
// Two different jobs, so two files rather than a second behaviour switch
// inside one.
//
// ── THE FOUR ACTIVATION BRANCHES ARE MenuMode's, IN MenuMode's ORDER ──────
// `workbench` -> `PackagesBackend.openWorkbench`, `appearance` ->
// `AppearanceBackend.openAtelier`, `mode` -> a `LauncherState.mode` handoff
// that does NOT dismiss, `command` -> `Quickshell.execDetached` + dismiss.
// Deliberately a copy of that ordering rather than a refactor of it: the two
// files would have to be changed together anyway, and re-homing MenuMode's
// `activate()` into a shared helper in the same commit that introduces a new
// surface means a regression here could not be told apart from a regression
// there. The "back" row has no analogue in a flat list, so it has no branch.
//
// `Quickshell.execDetached`, never a component-scoped `Process`: this surface
// is destroyed by its LazyLoader the instant the launcher dismisses, which
// would kill a child mid-flight — the exact failure 260822-sht recorded for
// theme switching, emoji typing and clipboard paste.
//
// ── THE WALK IS RECURSIVE THOUGH THE TREE IS NOT (YET) ────────────────────
// Every `children:` in `MenuTree.qml` today sits at one indentation level —
// 9 roots, 35 leaves, no deeper nesting. The walk below recurses anyway, so a
// future sub-submenu is searchable the day it is added rather than silently
// dropping out of this list with nothing going red.
// `../dashboard` is where `Design` lives, and it is NOT reachable through
// `..` — MenuMode.qml gets away without it only because it uses no Design
// token. Omitting it here cost a live `ReferenceError: Design is not
// defined` that EVERY gate passed through: `qml-import-check` and
// `singleton-prop-check` both read the file clean, because the reference
// resolves as a name and only fails at binding-evaluation time, inside a
// LAZILY-loaded component no reload ever touches. The launcher had to be
// opened in this mode to see it.
import QtQuick
import Quickshell
import ".."
import "."
import "../dashboard"
import "../packages"
import "../appearance"
import "../settings"
import "fuzzy.js" as Fuzzy

Item {
    id: root

    width: parent ? parent.width : 0
    implicitHeight: Math.min(360, Math.max(root.count, 1) * 40)

    property var dismissCallback: null
    property bool unified: false
    property var apps: []
    signal appRequested(var entry)
    signal settingsRequested(var row)

    // Flat leaf list, built once off the singleton's own data. A node is a
    // SUBMENU when it has `children` and a LEAF otherwise — MenuTree.qml's
    // own schema, not a second definition of one.
    readonly property var _leaves: {
        const out = [];
        function walk(nodes, trail) {
            for (let i = 0; i < nodes.length; i++) {
                const n = nodes[i];
                if (n.children !== undefined) {
                    walk(n.children, trail.length > 0 ? trail + " ▸ " + n.text : n.text);
                    continue;
                }
                out.push({
                    node: n,
                    trail: trail,
                    // Scored as one string so both halves are searchable:
                    // "region" finds Capture ▸ Region and so does "capture".
                    haystack: trail + " " + (n.text || "")
                });
            }
        }
        walk(MenuTree.roots, "");
        return out;
    }

    // Empty query keeps the tree's own declaration order, which is the
    // useful default — it is the same order the Super-tap menu presents.
    readonly property var _rows: {
        const q = (unified ? LauncherState.query : LauncherState.queryArg).trim().toLowerCase();
        if (q.length === 0)
            return root._leaves;
        const scored = [];
        for (let i = 0; i < root._leaves.length; i++) {
            const s = Fuzzy.score(q, root._leaves[i].haystack);
            if (s >= 0)
                scored.push({
                    row: root._leaves[i],
                    _score: s
                });
        }
        if (unified) {
            const focus = /^focus\s+(\d+)\s*([smh])$/.exec(q);
            if (focus && !FocusSession.active) {
                const ms = Number(focus[1]) * ({s: 1000, m: 60000, h: 3600000}[focus[2]]);
                if (ms > 0 && ms <= 86400000)
                    scored.push({row: {node: {text: "Start focus · " + focus[1] + focus[2], duration: ms}, trail: "Focus session"}, _score: 2000});
            }
            for (const entry of apps) {
                let score = Fuzzy.score(q, entry.name || "");
                if (score < 0 && q.length >= 2) {
                    const terms = [entry.genericName || "", ...(entry.keywords || [])];
                    if (terms.some(term => term.toLowerCase().includes(q))) score = 0;
                }
                if (score >= 0)
                    scored.push({row: {node: {text: entry.name, app: entry}, trail: "Application"}, _score: score});
            }
            for (const setting of RowIndex.search(q)) {
                const direct = Fuzzy.score(q, setting.label);
                scored.push({row: {node: {text: setting.label, setting}, trail: "Settings · " + PageRegistry.pages[setting.pageIdx].label},
                    _score: Math.max(q.length + 2, direct)});
            }
            for (const hit of scored) {
                const name = hit.row.node.text.toLowerCase().replace(/^[^a-z0-9]+/, "");
                if (name === q) hit._score += 1000;
                else if (name.startsWith(q)) hit._score += 100;
                if (hit.row.node.mode === q) hit._score += 1000;
            }
        }
        scored.sort(function (a, b) {
            return b._score - a._score;
        });
        const results = scored.map(hit => hit.row);
        if (unified)
            results.push({ node: {text: "Search Google for “" + LauncherState.query.trim() + "”", web: true}, trail: "Web · Ctrl+Enter" });
        return results;
    }

    property int currentIndex: 0
    readonly property int count: root._rows.length
    on_RowsChanged: root.currentIndex = 0

    function searchWeb() {
        AppLaunch.searchGoogle(LauncherState.query);
        if (typeof dismissCallback === "function") dismissCallback();
    }

    function activate() {
        const row = root._rows[root.currentIndex];
        if (!row)
            return;
        const node = row.node;
        if (node.duration) {
            FocusSession.start(node.duration);
            if (typeof dismissCallback === "function") dismissCallback();
            return;
        }
        if (node.web) { searchWeb(); return; }
        if (node.app) { appRequested(node.app); return; }
        if (node.setting) { settingsRequested(node.setting); return; }

        if (node.workbench) {
            PackagesBackend.openWorkbench("", node.workbench);
            if (typeof root.dismissCallback === "function")
                root.dismissCallback();
            return;
        }

        if (node.appearance) {
            AppearanceBackend.openAtelier(node.appearance);
            if (typeof root.dismissCallback === "function")
                root.dismissCallback();
            return;
        }

        // A mode handoff swaps the results Loader and leaves the surface up,
        // exactly as it does from the menu — but the query has to be cleared
        // first. It still reads "cmd theme" at this instant, and the mode it
        // hands off to (a PickerMode, the emoji grid, the clipboard list)
        // filters ITSELF on that text; leaving it in place would open the
        // picker pre-filtered to a string the user typed to FIND the picker.
        // MenuMode does not need this because a menu row is picked with an
        // empty level filter far more often than not.
        if (node.mode) {
            LauncherState.query = "";
            LauncherState.mode = node.mode;
            return;
        }

        if (node.argv || node.command) {
            AppLaunch.execDetached(node.argv || ["sh", "-c", node.command]);
            if (typeof root.dismissCallback === "function")
                root.dismissCallback();
        }
    }

    SelectionListView {
        id: commandListView
        anchors.fill: parent
        clip: true
        interactive: contentHeight > height
        model: root._rows
        currentIndex: root.currentIndex

        delegate: Rectangle {
            id: commandDelegate
            required property var modelData
            required property int index

            width: commandListView.width
            height: 40
            readonly property bool selected: root.currentIndex === index
            radius: AppearanceStyle.controlRadius(8)
            color: selected ? (AppearanceStyle.pixel ? Colours.primaryContainer : Colours.surfaceVariant) : "transparent"
            border.width: selected && AppearanceStyle.pixel ? 1 : 0
            border.color: Colours.primary

            function displayLabel(label: string): string {
                return label.replace(/^[\uE000-\uF8FF]\s*/u, "");
            }

            Item {
                id: leafIcon
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                width: 24
                height: 24
                MenuMark {
                    id: leafMark
                    anchors.centerIn: parent
                    ink: Colours.onSurfaceVariant
                    node: commandDelegate.modelData.node
                }
                ShellText {
                    anchors.centerIn: parent
                    visible: !leafMark.ready
                    symbol: commandDelegate.modelData.node.icon ?? ""
                    font.pixelSize: 19
                    color: Colours.onSurfaceVariant
                }
            }

            ShellText {
                id: leafLabel
                anchors.left: leafIcon.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 8
                anchors.right: trailLabel.left
                anchors.rightMargin: Design.spacingSm
                textFormat: Text.PlainText
                text: commandDelegate.displayLabel(commandDelegate.modelData.node.text || "")
                color: Colours.onSurface
                fontRole: "body"
                font.pixelSize: AppearanceStyle.pixel ? Design.fontBody : 15
                elide: Text.ElideRight
            }

            ShellText {
                id: trailLabel
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: 12
                // Never wider than half the row: a long breadcrumb must not
                // squeeze the name it is qualifying down to an ellipsis.
                width: Math.min(implicitWidth, commandDelegate.width / 2)
                horizontalAlignment: Text.AlignRight
                text: commandDelegate.displayLabel(commandDelegate.modelData.trail || "")
                color: Colours.onSurfaceVariant
                fontRole: "body"
                font.pixelSize: AppearanceStyle.pixel ? Design.fontLabel : 13
                elide: Text.ElideLeft
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.currentIndex = commandDelegate.index;
                    root.activate();
                }
            }
        }
    }
    // Scroll indicator (quick task 260828-pol). Sibling of the view, never a
    // child: a Flickable/ListView appends Item children to its scrolled
    // contentItem, so a bar declared inside scrolls away.
    ThemedScrollBar {
        flickable: commandListView
    }
}
