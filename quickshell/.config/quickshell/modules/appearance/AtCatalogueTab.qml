// modules/appearance/AtCatalogueTab.qml — the Atelier's Catalogue tab
// (quick task 260828-ah9, Task 3, D-04). A two-pane split: a searchable
// list of repo + AUR icon-theme packages above a live, auto-scrolled
// install log. Consumes the standing v5.0 ICON-BROWSE candidate — Task 5
// strikes that row in ROADMAP.md.
//
// PRIVILEGE: NONE HERE. This file only ever reads `AppearanceBackend`'s
// state and calls `installCatalogue()` — every check, the db-lock refusal
// and the terminal handoff live on the backend (see its own header).
import QtQuick
import QtQuick.Controls
import ".."
import "../dashboard"
import "../packages"
import "../"

Item {
    id: root

    property string query: ""

    readonly property var _filtered: {
        const q = root.query.trim().toLowerCase();
        const all = AppearanceBackend.catalogue;
        if (q.length === 0)
            return all;
        const out = [];
        for (let i = 0; i < all.length; ++i) {
            const c = all[i];
            if (c.name.toLowerCase().indexOf(q) >= 0 || c.description.toLowerCase().indexOf(q) >= 0)
                out.push(c);
        }
        return out;
    }

    function _levelColor(level) {
        if (level === "error")
            return Colours.error;
        if (level === "success")
            return Colours.primary;
        if (level === "warn")
            return Colours.tertiary;
        return Colours.onSurfaceVariant;
    }

    // Operator round 4, item 2 — catalogue rows were hover-only (no
    // `onClicked` at all), so nothing could ever be selected. Tracked by
    // `name`, which `_mergeCatalogue()` already dedupes to unique across
    // the whole catalogue. A selection surviving a re-search (the list
    // reference changes but names don't) is intentional — re-selecting
    // after every keystroke would be its own defect.
    property string selectedName: ""

    readonly property var _selectedEntry: {
        if (root.selectedName.length === 0)
            return null;
        var all = AppearanceBackend.catalogue;
        for (var i = 0; i < all.length; ++i)
            if (all[i].name === root.selectedName)
                return all[i];
        return null;
    }

    // Resizable left-pane width (defect 2c), persisted like
    // `packages.sidebarWidth`/`packages.detailWidth`. Wider bounds than
    // the Icons/Fonts rails — this pane holds a search box and full
    // result rows, not just a theme/family name.
    property int leftWidth: Math.max(300, Math.min(900, Prefs.getValue("appearance.catalogueLeftWidth")))

    function setLeftWidth(w) {
        var clamped = Math.max(300, Math.min(900, Math.round(w)));
        if (clamped === root.leftWidth)
            return;
        root.leftWidth = clamped;
        Prefs.setValue("appearance.catalogueLeftWidth", clamped);
    }

    // Fetched on demand (never at startup — the backend's own rule), and
    // reconciled against the last install snapshot every time this pane
    // is shown, so a theme installed last session is already reflected.
    Component.onCompleted: {
        if (!AppearanceBackend.catalogueProbed && !AppearanceBackend.catalogueRunning)
            AppearanceBackend.refreshCatalogue();
        AppearanceBackend.reconcileInstall();
    }

    Row {
        anchors.fill: parent
        spacing: 0

        // ── Left pane: search + results ──────────────────────────────
        // Operator round 3, item 1 — the same `Qt.alpha(Colours.surface,
        // 0.55)` backdrop as the Icons/Fonts rails (`WbSidebar.qml:87`'s
        // own treatment), for the identical reason: this pane sits on
        // the Atelier's `surfaceVariant` body panel, which collides with
        // any container-role fill drawn directly on top of it.
        Item {
            id: leftPane
            width: root.leftWidth
            height: parent.height

            Rectangle {
                anchors.fill: parent
                color: Qt.alpha(Colours.surface, 0.55)
            }

            Column {
            anchors.fill: parent
            spacing: Design.spacingSm

            Rectangle {
                width: parent.width
                height: 40
                radius: 12
                color: Colours.surfaceContainer

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: Design.spacingSm
                    anchors.rightMargin: Design.spacingSm
                    spacing: Design.spacingSm

                    ShellText {
                        anchors.verticalCenter: parent.verticalCenter
                        symbol: "search"
                        font.pixelSize: Design.settingsFontSub
                        color: Colours.primary
                    }

                    AtlasTextInput {
                        id: queryInput
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 32
                        text: root.query
                        onTextChanged: root.query = text
                        font.pixelSize: Design.fontBody
                        color: Colours.onSurface
                        selectionColor: Colours.primary
                        selectedTextColor: Colours.onPrimary
                        clip: true

                        ShellText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: queryInput.text.length === 0
                            text: "Search icon-theme packages…"
                            font.pixelSize: Design.settingsFontSub
                            color: Colours.outline
                        }
                    }
                }
            }

            ListView {
                id: resultsList
                width: parent.width
                height: parent.height - 40 - Design.spacingSm
                clip: true
                model: root._filtered

                ScrollBar.vertical: ScrollBar {
                    policy: ScrollBar.AsNeeded
                    width: 6
                    opacity: hovered || pressed ? 1 : 0.45

                    Behavior on opacity {
                        enabled: Motion.motionEnabled
                        NumberAnimation {
                            duration: Motion.colourDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Motion.colourEasing
                        }
                    }

                    contentItem: Rectangle {
                        radius: width / 2
                        color: Colours.primary
                    }
                    background: Rectangle {
                        radius: width / 2
                        color: Colours.surfaceContainer
                    }
                }

                delegate: Rectangle {
                    id: resultRow
                    required property var modelData

                    // Operator round 4, item 2 — rows were hover-only;
                    // this is the same primaryContainer/hover-tint
                    // treatment the Icons/Fonts rails and the tab strip
                    // already carry (WbSidebar.qml:117's shape), on the
                    // SAME `Qt.alpha(Colours.surface, 0.55)` backdrop
                    // `leftPane` already draws behind this list.
                    readonly property bool selected: resultRow.modelData.name === root.selectedName

                    width: resultsList.width
                    height: 56
                    radius: 10
                    // Operator round 4, item 3 — same split as the Icons/
                    // Fonts rails and the tab strip: SELECTION is an
                    // instant `visible` toggle, HOVER keeps the animated
                    // `Behavior on color`.
                    color: "transparent"

                    Rectangle {
                        id: selectFill
                        anchors.fill: parent
                        radius: parent.radius
                        visible: resultRow.selected
                        color: Colours.primaryContainer
                    }

                    Rectangle {
                        id: hoverFill
                        anchors.fill: parent
                        radius: parent.radius
                        visible: !resultRow.selected
                        color: rowArea.containsMouse ? Qt.alpha(Colours.onSurface, 0.06) : Qt.alpha(Colours.onSurface, 0)

                        Behavior on color {
                            enabled: Motion.motionEnabled
                            ColorAnimation {
                                duration: Motion.colourDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.colourEasing
                            }
                        }
                    }

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.selectedName = resultRow.modelData.name
                    }

                    Row {
                        anchors.fill: parent
                        anchors.margins: Design.spacingSm
                        spacing: Design.spacingSm

                        Column {
                            width: parent.width - installButton.width - Design.spacingSm
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            Row {
                                spacing: Design.spacingXs

                                ShellText {
                                    text: resultRow.modelData.name
                                    font.pixelSize: Design.settingsFontSub
                                    color: resultRow.selected ? Colours.onPrimaryContainer : Colours.onSurface
                                    elide: Text.ElideRight
                                }

                                ShellText {
                                    text: resultRow.modelData.source === "aur" ? "AUR" : resultRow.modelData.repo
                                    font.pixelSize: 11
                                    color: resultRow.modelData.source === "aur" ? Colours.tertiary : Colours.outline
                                }

                                ShellText {
                                    visible: resultRow.modelData.installed
                                    text: "installed"
                                    font.pixelSize: 11
                                    color: Colours.primary
                                }
                            }

                            ShellText {
                                width: parent.width
                                text: resultRow.modelData.description
                                font.pixelSize: Design.fontLabel
                                color: resultRow.selected ? Colours.onPrimaryContainer : Colours.onSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        // Operator round 3, item 1 — `WbButton`, not a
                        // hand-rolled Rectangle. There are many of these
                        // per screen (one per result row), so this is
                        // never the pane's SINGLE main action — "ghost",
                        // not "primary". "Installed" is conveyed the same
                        // way every other WbButton conveys an unavailable
                        // action: `enabled: false`.
                        WbButton {
                            id: installButton
                            anchors.verticalCenter: parent.verticalCenter
                            label: resultRow.modelData.installed ? "Installed" : "Install"
                            tone: "ghost"
                            enabled: !resultRow.modelData.installed
                            onActivated: AppearanceBackend.installCatalogue(resultRow.modelData.name, resultRow.modelData.source)
                        }
                    }
                }
            }

            ShellText {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root._filtered.length === 0
                text: AppearanceBackend.catalogueRunning ? "Searching repos + AUR…" : (AppearanceBackend.catalogueProbed ? "Nothing matches “" + root.query + "”" : "Loading catalogue…")
                font.pixelSize: Design.settingsFontSub
                color: Colours.outline
            }
            }
        }

        AtRailGrip {
            id: grip
            height: parent.height
            startWidth: root.leftWidth
            onDragged: proposedWidth => root.setLeftWidth(proposedWidth)
        }

        // ── Right pane: the live install log ─────────────────────────
        Column {
            id: rightPane
            width: parent.width - leftPane.width - grip.width
            height: parent.height
            spacing: Design.spacingSm

            Item {
                width: parent.width
                height: 24

                ShellText {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Install log"
                    font.pixelSize: Design.settingsFontRow
                    color: Colours.onSurface
                }

                // Operator round 4, item 1 — `WbButton`, not a hand-rolled
                // pill: the last hand-rolled button-like shape this file
                // carried after round 3's sweep. "ghost" tone — a
                // secondary, occasional action next to the log header,
                // never the pane's single main action.
                WbButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "Re-check"
                    tone: "ghost"
                    onActivated: AppearanceBackend.reconcileInstall()
                }
            }

            // Operator round 4, item 2 — a selection that only changed a
            // row's colour was the same defect in a new costume; this
            // card is where selecting a row actually SHOWS something.
            // Exactly the four fields the brief named: name, source
            // (repo/AUR), version (when the parsed header line carried
            // one), installed state.
            Rectangle {
                id: detailCard
                width: parent.width
                height: 64
                radius: 12
                color: Colours.surfaceContainerLow

                ShellText {
                    anchors.centerIn: parent
                    visible: root._selectedEntry === null
                    text: "Select a package to see its details"
                    font.pixelSize: Design.fontLabel
                    color: Colours.outline
                    textFormat: Text.PlainText
                }

                Column {
                    anchors.fill: parent
                    anchors.margins: Design.spacingSm
                    spacing: 2
                    visible: root._selectedEntry !== null

                    Row {
                        spacing: Design.spacingXs

                        ShellText {
                            text: root._selectedEntry ? root._selectedEntry.name : ""
                            font.pixelSize: Design.settingsFontRow
                            font.bold: true
                            color: Colours.onSurface
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                        }

                        ShellText {
                            text: root._selectedEntry ? (root._selectedEntry.source === "aur" ? "AUR" : root._selectedEntry.repo) : ""
                            font.pixelSize: 11
                            color: root._selectedEntry && root._selectedEntry.source === "aur" ? Colours.tertiary : Colours.outline
                            textFormat: Text.PlainText
                        }

                        ShellText {
                            visible: !!root._selectedEntry && root._selectedEntry.version.length > 0
                            text: root._selectedEntry ? root._selectedEntry.version : ""
                            font.pixelSize: Design.fontLabel
                            color: Colours.onSurfaceVariant
                            textFormat: Text.PlainText
                        }
                    }

                    ShellText {
                        text: root._selectedEntry ? (root._selectedEntry.installed ? "Installed" : "Not installed") : ""
                        font.pixelSize: Design.fontLabel
                        color: root._selectedEntry && root._selectedEntry.installed ? Colours.primary : Colours.onSurfaceVariant
                        textFormat: Text.PlainText
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: parent.height - 30 - detailCard.height - Design.spacingSm
                radius: 12
                color: Colours.surfaceContainerLow

                ListView {
                    id: logList
                    anchors.fill: parent
                    anchors.margins: Design.spacingSm
                    clip: true
                    model: AppearanceBackend.installLog
                    // Auto-scrolled to the newest line — a fresh entry
                    // means the log grew, so `count - 1` is always the
                    // one just appended.
                    onCountChanged: logList.positionViewAtEnd()

                    delegate: ShellText {
                        required property var modelData
                        width: logList.width
                        text: modelData.text
                        color: root._levelColor(modelData.level)
                        font.pixelSize: Design.fontLabel
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                    }
                }

                ShellText {
                    anchors.centerIn: parent
                    visible: AppearanceBackend.installLog.length === 0
                    text: "Nothing logged yet — install a theme to see the steps here."
                    color: Colours.outline
                    font.pixelSize: Design.fontLabel
                    wrapMode: Text.WordWrap
                    width: parent.width - Design.spacingXl * 2
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }
    }
}
