import QtQuick
import "../"
import "../dashboard"
import "../appearance" as AtelierComponents

Item {
    id: root
    required property SettingsState sState
    signal closeRequested()

    readonly property string layout: Prefs.getValue("settings.layout")
    readonly property bool desk: layout === "workbench"
    readonly property bool dial: layout === "orrery"
    readonly property bool records: !desk && !dial
    readonly property bool radial: dial && width >= 700 && height >= 540
    readonly property bool trackPage: ["appearance", "bar", "audio", "display", "input", "window-manager",
        "notifications", "apps", "session"].includes(PageRegistry.pages[sState.displayedPageIdx].slug)
    readonly property int collection: PageRegistry.collectionFor(sState.displayedPageIdx)
    readonly property var group: PageRegistry.collections[collection]
    readonly property var destinations: group.pages.map(slug => PageRegistry.indexOfSlug(slug))
    readonly property bool showShelf: records && height >= 350
    readonly property bool split: width >= 648 && height >= 445 &&
        (desk || (records && trackPage && !sState.subPageIdxStack.length && pages.tracks.length > 0))
    readonly property bool simpleNav: dial ? !radial : desk ? !split : !showShelf
    readonly property bool legend: records && height >= 580 && width >= 630
    property int draggedWidth: 0
    property bool indexOpen: false

    Binding {
        target: root.sState
        property: "track"
        value: root.records && root.split && pages.height >= 240 ? pages.selectedTrack : null
    }

    Binding {
        target: root.sState
        property: "dialDiameter"
        value: root.radial ? (orbit.item?.diameter ?? 0) : 0
    }

    Binding {
        target: root.sState
        property: "headerPages"
        value: AppearanceStyle.desktop === "atlas" && (!root.records || !root.split)
            && !root.sState.subPageIdxStack.length ? root.destinations : []
    }

    function sideWidth(proposed) {
        const minimum = desk ? Math.min(380, Math.max(225, stage.width - 425)) : 192;
        const reserve = Math.min(450, Math.max(365, stage.width * 0.55));
        return Math.round(Math.max(minimum, Math.min(proposed, stage.width - reserve, desk ? 600 : 460)));
    }
    function selectPage(pageIdx) {
        sState.selectSearchResult({destination: true, pageIdx});
        closeIndex();
    }
    function openGroup(index) {
        selectPage(PageRegistry.indexOfSlug(PageRegistry.collections[index].pages[0]));
    }
    function openIndex(search) {
        indexOpen = true;
        if (search) Qt.callLater(navRail.focusSearch);
        else {
            keys.forceActiveFocus();
            Qt.callLater(navRail.revealCurrentPage);
        }
    }
    function closeIndex() {
        indexOpen = false;
        navRail.clearSearch();
        keys.forceActiveFocus();
    }
    function moveGroup(delta) {
        if (indexOpen) {
            navRail.movePage(delta);
            return;
        }
        const order = dial ? [0, 3, 4, 5, 2, 1] : [0, 1, 2, 3, 4, 5];
        openGroup(order[(order.indexOf(collection) + delta + order.length) % order.length]);
    }
    function moveVertical(delta) {
        if (indexOpen) navRail.movePage(delta);
        else if (pages.contentFocused) pages.moveContentRow(delta);
        else if (records && pages.tracks.length) {
            pages.enterContent();
            if (sState.track && delta > 0) pages.moveContentRow(delta);
        }
        else if (dial) moveGroup(delta);
        else navRail.movePage(delta);
    }
    function activateSelection() {
        if (indexOpen) closeIndex();
        else if (pages.contentFocused) pages.activateContentRow();
        else if (sState.track) {
            pages.focusTrack(sState.track);
            pages.activateContentRow();
        } else pages.enterContent();
    }

    function focusKeys() { keys.forceActiveFocus(); }

    Rectangle {
        anchors.fill: parent
        color: Colours.surface
        visible: AppearanceStyle.desktop === "atlas" || AppearanceStyle.mac
    }
    Rectangle {
        visible: root.records && AppearanceStyle.desktop === "atlas"
        width: parent.width
        height: top.height + shelf.height
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Colours.primary, 0.14) }
            GradientStop { position: 1; color: Qt.alpha(Colours.primary, 0.025) }
        }
    }

    Item {
        id: top
        width: parent.width
        height: root.width < 540 || root.height < 540 ? 48 : 64

        ShellText {
            anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
            visible: root.width >= 640 && AppearanceStyle.desktop === "atlas"
            text: root.records ? "◉   Settings" : root.dial ? "✧   Settings" : "Settings"
            fontRole: "heading"
            font.pixelSize: 27
            font.weight: Font.DemiBold
            color: Colours.onSurface
        }
        Row {
            anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: root.width < 540 ? 8 : 18 }
            spacing: root.width < 540 ? 5 : 9
            AtlasButton {
                height: 35
                text: root.width < 540 ? "menu_book" : "All pages"
                font.family: root.width < 540 ? Design.symbolFontFamily : AppearanceStyle.bodyFamily
                Accessible.name: "All settings pages"
                checked: root.indexOpen
                onClicked: root.indexOpen ? root.closeIndex() : root.openIndex(false)
            }
            AtlasButton {
                height: 35
                id: search
                width: root.width < 540 ? 34 : root.width < 800 ? 134 : Math.min(290, root.width * 0.23)
                text: "Search settings"
                contentItem: Row {
                    spacing: 7
                    ShellText {
                        anchors.verticalCenter: parent.verticalCenter
                        symbol: "search"
                        font.pixelSize: 17
                        color: Colours.onSurface
                    }
                    ShellText {
                        visible: root.width >= 540
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.width < 800 ? "Search" : "Find a setting"
                        width: search.availableWidth - 24 - shortcut.width - 7
                        font.pixelSize: 13
                        color: Colours.onSurface
                    }
                    ShellText {
                        id: shortcut
                        visible: root.width >= 540
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Ctrl+F"
                        color: Colours.onSurfaceVariant
                        font.pixelSize: 12
                    }
                }
                background: Rectangle {
                    radius: AppearanceStyle.controlRadius(17)
                    color: search.hovered ? Colours.surfaceContainerHigh : Colours.surfaceContainerLow
                    border.width: 1
                    border.color: search.visualFocus ? Colours.primary : Colours.outline
                }
                Accessible.name: "Search settings"
                onClicked: root.openIndex(true)
            }
            AtlasButton {
                id: switcher
                height: 35
                width: Math.min(155, root.width - 160)
                text: (PageRegistry.layouts.find(item => item.value === root.layout)?.display || "Records") + "   ▾"
                Accessible.name: "Settings layout, " + text
                onClicked: layouts.open()
                SettingsPicker {
                    id: layouts
                    width: Math.max(160, switcher.width)
                    x: switcher.width - width
                    choices: PageRegistry.layouts
                    current: root.layout
                    onChosen: value => {
                        Prefs.setValue("settings.layout", value);
                        root.closeIndex();
                    }
                }
            }
            AtlasButton {
                visible: AppearanceStyle.desktop === "atlas"
                width: 34
                height: 35
                text: "close"
                font.family: Design.symbolFontFamily
                Accessible.name: "Close Settings"
                onClicked: root.closeRequested()
            }
        }
    }

    Loader {
        id: shelf
        anchors { top: top.bottom; horizontalCenter: parent.horizontalCenter }
        active: root.showShelf
        width: root.width - 32
        height: active ? Math.floor(Math.min(212, root.height * (root.height < 440 ? 0.20 : 0.27), width * 0.19 + 32)) : 0
        sourceComponent: RecordShelf {
            collection: root.collection
            onChosen: index => root.openGroup(index)
        }
    }

    Item {
        id: stage
        anchors { top: shelf.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8; bottomMargin: root.legend ? 36 : 8 }
        readonly property int side: root.split ? root.sideWidth(root.draggedWidth || Prefs.getValue("settings.sidebarWidth")
            || Math.round(width * (root.desk ? 0.46 : 0.36))) : 0

        Loader {
            id: sidebar
            active: root.split
            width: stage.side
            height: parent.height
            sourceComponent: root.desk ? diagram : tracks
            Component {
                id: diagram
                WorkbenchDesk {
                    collection: root.collection
                    onChosen: index => root.openGroup(index)
                }
            }
            Component {
                id: tracks
                SettingsTracks {
                    host: pages
                    playing: !root.indexOpen && root.Window.active
                    collection: root.collection
                    onChosen: row => {
                        pages.focusTrack(row);
                        keys.forceActiveFocus();
                    }
                }
            }
        }
        AtelierComponents.AtRailGrip {
            id: grip
            x: stage.side
            width: root.split ? 12 : 0
            height: parent.height
            visible: root.split
            startWidth: stage.side
            activeFocusOnTab: visible
            Accessible.role: Accessible.Splitter
            Accessible.name: "Resize settings sidebar"
            onDragged: proposed => root.draggedWidth = root.sideWidth(proposed)
            onDragFinished: {
                if (root.draggedWidth) Prefs.setValue("settings.sidebarWidth", root.draggedWidth);
                root.draggedWidth = 0;
            }
            Keys.onLeftPressed: Prefs.setValue("settings.sidebarWidth", root.sideWidth(startWidth - 16))
            Keys.onRightPressed: Prefs.setValue("settings.sidebarWidth", root.sideWidth(startWidth + 16))
            Keys.onEscapePressed: keys.forceActiveFocus()
        }
        Loader {
            id: orbit
            active: root.radial
            anchors.fill: parent
            sourceComponent: SettingsDial {
                collection: root.collection
                onChosen: index => root.openGroup(index)
            }
        }
        Item {
            id: panel
            width: root.radial ? Math.floor((orbit.item?.diameter ?? 0) * 0.66) : stage.width - stage.side - grip.width
            height: root.radial ? Math.floor((orbit.item?.diameter ?? 0) * 0.61) : stage.height
            x: root.radial ? Math.round((stage.width - width) / 2) : stage.side + grip.width
            y: Math.round((stage.height - height) / 2)

            Row {
                id: quick
                width: parent.width
                height: root.simpleNav ? 47 : 0
                visible: root.simpleNav
                spacing: 3
                Repeater {
                    model: root.simpleNav ? PageRegistry.collections : []
                    AtlasButton {
                        required property int index
                        required property var modelData
                        id: compactButton
                        width: (quick.width - 15) / 6
                        height: 38
                        background: Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: root.dial ? 38 : parent.width
                            height: parent.height
                            radius: root.dial ? 19 : 6
                            color: compactButton.checked ? Colours.primaryContainer : Colours.surfaceContainer
                            border.width: compactButton.hovered || compactButton.visualFocus || root.dial ? 1 : 0
                            border.color: root.dial ? SettingsInk.metal : Colours.primary
                        }
                        text: quick.width < 590 || root.dial ? modelData.icon : PageRegistry.shortNames[index]
                        font.family: quick.width < 590 || root.dial ? Design.symbolFontFamily : AppearanceStyle.bodyFamily
                        Accessible.name: modelData.title
                        font.pixelSize: quick.width < 590 || root.dial ? 18 : 13
                        checked: index === root.collection
                        ThemedToolTip {
                            visible: compactButton.hovered || compactButton.visualFocus
                            text: compactButton.modelData.title
                        }
                        onClicked: root.openGroup(index)
                    }
                }
            }
            Row {
                id: tabs
                anchors { top: quick.bottom; horizontalCenter: parent.horizontalCenter }
                readonly property bool overflow: root.destinations.length > 3 || panel.width < 440
                visible: root.destinations.length > 1 && !root.sState.headerPages.length && !root.sState.subPageIdxStack.length
                height: visible ? 40 : 0
                spacing: 6
                Repeater {
                    model: !tabs.overflow ? root.destinations : []
                    AtlasButton {
                        required property int modelData
                        text: PageRegistry.pages[modelData].label
                        checked: root.sState.displayedPageIdx === modelData
                        width: Math.min(174, (panel.width - 16) / root.destinations.length)
                        height: 34
                        onClicked: root.selectPage(modelData)
                    }
                }
                AtlasButton {
                    id: browse
                    visible: tabs.overflow
                    width: Math.min(280, panel.width - 10)
                    height: 34
                    text: PageRegistry.pages[root.sState.displayedPageIdx].label + "   ▾"
                    Accessible.name: "Choose a page in " + root.group.title
                    onClicked: more.open()
                    SettingsPicker {
                        id: more
                        width: browse.width
                        choices: root.destinations.map(idx => ({value: idx, display: PageRegistry.pages[idx].label}))
                        current: root.sState.displayedPageIdx
                        onChosen: value => root.selectPage(value)
                    }
                }
            }
            Pages {
                id: pages
                anchors { top: tabs.bottom; left: parent.left; right: parent.right; bottom: parent.bottom }
                sState: root.sState
            }
        }
    }
    Item {
        anchors.fill: parent
        visible: root.indexOpen
        z: 5
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Colours.surface, 0.86)
            MouseArea { anchors.fill: parent; onClicked: root.closeIndex(); onWheel: event => event.accepted = true }
        }
        NavRail {
            id: navRail
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(Math.min(100, parent.height * (parent.height < 500 ? 0.05 : 0.12)))
            width: Math.min(580, parent.width - (parent.width < 540 ? 16 : 48))
            availableHeight: parent.height - 2 * y
            sState: root.sState
            onDestinationChosen: root.closeIndex()
            onDismissed: root.closeIndex()
        }
    }
    ShellText {
        visible: root.legend && !root.indexOpen
        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 11 }
        text: root.split ? "←  →    Browse sleeves            ↑  ↓    Choose a setting            Enter    Open"
                         : "←  →    Browse sleeves            Ctrl+F    Find a setting"
        font.pixelSize: 13
        color: Colours.onSurfaceVariant
    }
    Shortcut {
        sequence: "Alt+Left"
        enabled: navRail.searchOrigin !== null
        onActivated: { root.indexOpen = true; navRail.returnToResults(); }
    }
    Shortcut {
        sequence: "Ctrl+F"
        onActivated: root.openIndex(true)
    }
    Item {
        id: keys
        focus: true
        Keys.onEscapePressed: {
            if (root.indexOpen) root.closeIndex();
            else if (root.sState.subPageIdxStack.length) root.sState.closeSubPage();
            else root.closeRequested();
        }
        Keys.onUpPressed: root.moveVertical(-1)
        Keys.onDownPressed: root.moveVertical(1)
        Keys.onLeftPressed: root.records || root.dial ? root.moveGroup(-1) : pages.exitContent()
        Keys.onRightPressed: root.records || root.dial ? root.moveGroup(1) : pages.enterContent()
        Keys.onReturnPressed: root.activateSelection()
        Keys.onEnterPressed: root.activateSelection()
        Keys.onSpacePressed: root.activateSelection()
        Keys.onPressed: event => {
            if (event.modifiers !== Qt.NoModifier) return;
            if (event.key === Qt.Key_Slash) {
                root.openIndex(true);
                event.accepted = true;
            } else if (root.desk && event.key >= Qt.Key_1 && event.key <= Qt.Key_6) {
                root.openGroup(event.key - Qt.Key_1);
                event.accepted = true;
            }
        }
    }
    Component.onCompleted: focusKeys()
}
