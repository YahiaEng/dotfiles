// MenuMode.qml — the menu drill-in rows view (quick task 260822-sht, Task
// 3). Reads `MenuTree.qml`'s 9-root data model; `LauncherState.navStack`
// (Task 1, declared empty, this task's own seam) holds the path from root
// to the currently-displayed submenu.
//
// D-2's three adopted Omarchy affordances, and nothing else (this task's
// own plan text — "do not adopt the bash architecture"):
//   - per-menu placeholder text — TODO wiring point, left for a future
//     task since no menu in this tree currently needs one beyond the
//     shared "Search…" default (none of D-2's roots carry Omarchy's own
//     `-p` per-submenu placeholders).
//   - Nerd Font glyphs already baked into MenuTree.qml's own `text`
//     strings (`Fuzzy` needs no icon-aware special-casing — it scores the
//     whole string, glyph included, which is harmless since the glyph is
//     the same one private-use codepoint on every row and contributes an
//     identical, negligible score delta).
//   - preselect-the-current-value — the STRUCTURAL seam only: a leaf may
//     declare `preselect: function` returning the row index to highlight
//     on open. No leaf in THIS task's tree uses it yet (Style's Theme/Bar
//     orientation leaves are superseded by Task 5's `PickerMode.qml`
//     before preselect would ever apply to them here) — declared now so
//     a future leaf can opt in without a MenuMode.qml change.
//
// Typed-input preservation across levels is a structural side effect of
// this being a real QML tree walked in place, not Omarchy's own
// per-level dmenu-picker respawn pattern — nothing here has to
// reimplement it.
//
// `dismissCallback` is a plain function-valued property injected by
// Launcher.qml's own `menuComponent` (`MenuMode { dismissCallback:
// launcherWindow._beginDismiss }`) — evaluated in Launcher.qml's OWN
// lexical scope where `launcherWindow` is visible, then handed down as a
// property value, since MenuMode.qml lives in a separate file and cannot
// reference `launcherWindow`'s id directly. Executing a leaf command is
// the one action in this file that closes the whole launcher (mirrors
// `launchCurrent()`'s own app-launch-then-dismiss shape); drilling in,
// going back, and routing to a `mode` all keep the surface open.
import QtQuick
import Quickshell
import ".."
import "."
import "../packages"
import "../appearance"
import "fuzzy.js" as Fuzzy
import "../dashboard"

Item {
    id: root

    width: parent ? parent.width : 0
    readonly property int rowHeight: AppearanceStyle.pixel && _atRoot ? 51 : 40
    implicitHeight: Math.min(370, Math.max(root.count, 1) * rowHeight)

    property var dismissCallback: null

    readonly property bool _atRoot: LauncherState.navStack.length === 0
    readonly property var roots: AppearanceStyle.homeComputer
        ? [{text: "Program cabinet", icon: "folder", command: "qs ipc call cabinet toggle"}].concat(MenuTree.roots)
        : AppearanceStyle.paper
            ? [MenuTree.roots[0], {text:"Workspace notes", icon:"edit", command:"qs ipc call paperNotes open"}].concat(MenuTree.roots.slice(1))
            : MenuTree.roots
    readonly property var _currentChildren: root._atRoot ? root.roots : (LauncherState.navStack[LauncherState.navStack.length - 1].children || [])

    // Rows = an optional pinned "‹ Back" row (any depth below root) plus
    // the current level's nodes, fuzzy-filtered by the shared search field
    // against each node's own `text` — same `Fuzzy.score()` apps mode
    // uses, so typing inside a submenu narrows it exactly like typing in
    // apps mode narrows the app list.
    readonly property var _rows: {
        const q = LauncherState.query.trim();
        let nodes = root._currentChildren;
        if (q.length > 0) {
            const scored = [];
            for (let i = 0; i < nodes.length; i++) {
                const s = Fuzzy.score(q, nodes[i].text || "");
                if (s >= 0)
                    scored.push({
                        node: nodes[i],
                        _score: s
                    });
            }
            scored.sort(function (a, b) {
                return b._score - a._score;
            });
            nodes = scored.map(function (s) {
                return s.node;
            });
        }
        const rows = [];
        if (!root._atRoot)
            rows.push({
                _kind: "back",
                icon: "arrow_back"
            });
        for (let i = 0; i < nodes.length; i++)
            rows.push(nodes[i]);
        return rows;
    }

    property int currentIndex: 0
    readonly property int count: root._rows.length
    on_RowsChanged: root.currentIndex = 0

    function _goBack() {
        const stack = LauncherState.navStack.slice();
        stack.pop();
        LauncherState.navStack = stack;
        LauncherState.query = "";
    }

    function activate() {
        const row = root._rows[root.currentIndex];
        if (!row)
            return;
        InterfaceSounds.play(row._kind === "back" ? "dismiss" : "click");

        if (row._kind === "back") {
            root._goBack();
            return;
        }

        if (row.children !== undefined) {
            LauncherState.navStack = LauncherState.navStack.concat([row]);
            LauncherState.query = "";
            return;
        }

        // Mode handoff (Tools ▸ Clipboard, and future Apps/Emoji/Keybinds
        // leaves once Task 4/7/9 flip their nodes from `placeholder` to a
        // real `mode` target) — switches the results Loader without
        // closing the launcher, exactly like typing a route prefix does.
        // A leaf that opens the package workbench (quick task 260828-75k,
        // operator round 2). A direct call rather than a `command`
        // shelling out to `qs ipc call packages-window open`: the launcher
        // already resolves PackagesBackend, so spawning a process for the
        // shell to talk to itself would be pure cost — and `command` goes
        // through `sh -c`, which this leaf has no need of.
        if (row.workbench) {
            PackagesBackend.openWorkbench("", row.workbench);
            if (typeof root.dismissCallback === "function")
                root.dismissCallback();
            return;
        }

        // Style ▸ Icon theme / Style ▸ Font (quick task 260828-ah9, D-01)
        // — same direct-call shape `row.workbench` already established
        // above: the launcher already resolves AppearanceBackend, so
        // asking the shell to talk to itself over `qs ipc call` would be
        // pure cost.
        if (row.appearance) {
            AppearanceBackend.openAtelier(row.appearance);
            if (typeof root.dismissCallback === "function")
                root.dismissCallback();
            return;
        }

        if (row.mode) {
            LauncherState.query = "";
            LauncherState.mode = row.mode;
            return;
        }

        if (row.argv || row.command) {
            AppLaunch.execDetached(row.argv || ["sh", "-c", row.command]);
            if (typeof root.dismissCallback === "function")
                root.dismissCallback();
        }
    }

    SelectionListView {
        id: menuListView
        anchors.fill: parent
        clip: true
        interactive: (AppearanceStyle.pixel || AppearanceStyle.homeComputer || AppearanceStyle.paper) && contentHeight > height
        model: root._rows
        currentIndex: root.currentIndex

        delegate: Rectangle {
            id: menuDelegate
            required property var modelData
            required property int index

            width: menuListView.width
            height: root.rowHeight
            readonly property bool selected: root.currentIndex === index
            readonly property bool sparkle: modelData.icon === Compositor.aiWorkspaceGlyph
            readonly property string label: modelData._kind === "back" ? "Back" : (modelData.text || "").replace(/^[\uE000-\uF8FF]\s*/, "")
            readonly property string detail: ({
                Apps: "Open installed and web apps", Capture: "Take a screenshot or record",
                Tools: "Clipboard, color picker and utilities", Style: "Adjust the theme and type",
                Setup: "Network and system settings", Play: "Games and launchers",
                AI: "Open AI tools", Learn: "Find keyboard shortcuts",
                System: "Power, updates and system information"
            })[label] || ""
            radius: AppearanceStyle.controlRadius(8)
            color: AppearanceStyle.pixel ? (selected
                ? AppearanceStyle.questFace(AppearanceStyle.questWell, Colours.primary, 0.22) : AppearanceStyle.questHeader)
                : AppearanceStyle.paper ? (selected ? Colours.primaryContainer : Colours.surface) : selected ? Colours.surfaceVariant : "transparent"
            border.width: AppearanceStyle.pixel ? 1 : 0
            border.color: selected ? Colours.primary : AppearanceStyle.questSeam

            Rectangle {
                anchors { top: parent.top; bottom: parent.bottom; left: parent.left }
                visible: AppearanceStyle.paper
                width: 2
                color: menuDelegate.selected ? Colours.primary : Colours.outline
            }
            HomeBevel {
                anchors.fill: parent
                anchors.margins: 1
                visible: AppearanceStyle.homeComputer
                face: menuDelegate.selected ? Colours.primaryContainer : Colours.surface
                inset: menuDelegate.selected
                focused: menuDelegate.selected
            }
            ShellText {
                visible: !brandMark.ready && !AppearanceStyle.pixel && (!AppearanceStyle.homeComputer || menuDelegate.sparkle)
                anchors { left: parent.left; leftMargin: 13; verticalCenter: parent.verticalCenter }
                symbol: menuDelegate.modelData.icon ?? "arrow_back"
                font.pixelSize: 18
                color: menuDelegate.selected ? Colours.onPrimaryContainer : Colours.onSurface
            }
            HomeIcon {
                visible: !brandMark.ready && AppearanceStyle.homeComputer && !menuDelegate.sparkle
                anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                width: 21
                height: 21
                glyph: menuDelegate.modelData.icon ?? "arrow_back"
            }

            ShellTile {
                visible: AppearanceStyle.pixel
                anchors.left: parent.left
                anchors.leftMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                color: AppearanceStyle.questWell
                accent: menuDelegate.selected ? AppearanceStyle.questBronze : AppearanceStyle.questSeam
                ShellText {
                    id: menuGlyph
                    visible: !brandMark.ready
                    readonly property rect ink: glyphMetrics.tightBoundingRect
                    // Center the outline and compensate for the rasterized baseline.
                    x: Math.round((parent.width - ink.width) / 2 - ink.x)
                    y: Math.round((parent.height - ink.height) / 2 - ink.y - baselineOffset) + 1
                    symbol: menuDelegate.modelData.icon
                    font.pixelSize: 19
                    color: menuDelegate.selected ? Colours.primary : Colours.secondary

                    TextMetrics {
                        id: glyphMetrics
                        text: menuGlyph.text
                        font: menuGlyph.font
                    }
                }
            }

            MenuMark {
                id: brandMark
                anchors { left: parent.left; leftMargin: AppearanceStyle.pixel ? 11 : 12; verticalCenter: parent.verticalCenter }
                node: menuDelegate.modelData
                ink: AppearanceStyle.pixel ? (menuDelegate.selected ? Colours.primary : Colours.secondary)
                    : menuDelegate.selected ? Colours.onPrimaryContainer : Colours.onSurface
            }

            ShellText {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 12
                anchors.leftMargin: 42
                anchors.rightMargin: AppearanceStyle.pixel ? 32 : 12
                anchors.verticalCenterOffset: AppearanceStyle.pixel && root._atRoot ? -9 : 0
                textFormat: Text.PlainText
                text: menuDelegate.label
                color: AppearanceStyle.paper && menuDelegate.selected ? Colours.onPrimaryContainer : menuDelegate.modelData._kind === "back" ? Colours.onSurfaceVariant : Colours.onSurface
                fontRole: AppearanceStyle.homeComputer ? "heading" : "body"
                font.pixelSize: AppearanceStyle.pixel ? Design.fontBody : AppearanceStyle.homeComputer ? 17 : 15
                font.bold: AppearanceStyle.pixel && root._atRoot
                elide: Text.ElideRight
            }

            ShellText {
                visible: AppearanceStyle.pixel && root._atRoot && text.length > 0
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                anchors.leftMargin: 42
                anchors.rightMargin: 32
                anchors.verticalCenterOffset: 10
                text: menuDelegate.detail
                font.pixelSize: Design.fontLabel
                color: Colours.onSurfaceVariant
                elide: Text.ElideRight
            }

            ShellText {
                visible: AppearanceStyle.pixel && !!menuDelegate.modelData.children
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                anchors.rightMargin: 8
                symbol: "chevron_right"
                font.pixelSize: 18
                color: menuDelegate.selected ? Colours.primary : Colours.outline
            }

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    root.currentIndex = menuDelegate.index;
                    root.activate();
                }
            }
        }
    }
    // Scroll indicator (quick task 260828-pol). Sibling of the view,
    // never a child: a Flickable/ListView appends Item children to its
    // scrolled contentItem, so a bar declared inside scrolls away.
    ThemedScrollBar {
        flickable: menuListView
    }
}
