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
    readonly property bool tight: width < 760 || height < 495
    readonly property bool radial: dial && width >= 880 && height >= 630
    readonly property int collection: PageRegistry.collectionFor(sState.currentPageIdx)
    readonly property var group: PageRegistry.collections[collection]
    readonly property var destinations: group.pages.map(slug => PageRegistry.indexOfSlug(slug))
    readonly property bool showShelf: records && height >= 470
    readonly property bool split: !tight && !dial
    readonly property bool simpleNav: dial ? !radial : desk ? !split : !showShelf
    property int draggedWidth: 0
    property bool indexOpen: false

    Binding {
        target: root.sState
        property: "track"
        value: root.records && root.split && pages.height >= 284 && !root.sState.subPageIdxStack.length
            && ["appearance", "bar", "audio", "display", "input", "window-manager", "notifications", "apps", "session"].includes(PageRegistry.pages[root.sState.currentPageIdx].slug)
            ? pages.selectedTrack : null
    }

    function sideWidth(proposed) {
        const minimum = desk ? Math.min(380, stage.width - 450) : 192;
        return Math.max(minimum, Math.min(proposed, stage.width - 450, desk ? 600 : 460));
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
        color: Qt.alpha(Colours.surface, AppearanceStyle.mac ? 1 : 0.88)
        visible: AppearanceStyle.desktop === "atlas" || AppearanceStyle.mac
    }
    Rectangle {
        visible: root.records
        width: parent.width
        height: top.height + shelf.height
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Colours.primary, 0.13) }
            GradientStop { position: 1; color: Qt.alpha(Colours.primary, 0.04) }
        }
    }

    Item {
        id: top
        width: parent.width
        height: root.width < 540 ? 48 : 65

        ShellText {
            anchors { left: parent.left; leftMargin: 22; verticalCenter: parent.verticalCenter }
            visible: root.width >= 780 && AppearanceStyle.desktop === "atlas"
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
                text: root.width < 540 ? "search" : "Search    Ctrl+F"
                font.family: root.width < 540 ? Design.symbolFontFamily : AppearanceStyle.bodyFamily
                Accessible.name: "Search settings"
                onClicked: root.openIndex(true)
            }
            AtlasButton {
                id: switcher
                height: 35
                width: Math.min(171, root.width - 153)
                text: (PageRegistry.layouts.find(item => item.value === root.layout)?.display || "B-Side") + "   ▾"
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
        height: active ? Math.min(252, root.height * 0.32, width * 0.2 + 32) : 0
        sourceComponent: RecordShelf {
            collection: root.collection
            onChosen: index => root.openGroup(index)
        }
    }

    Item {
        id: stage
        anchors { top: shelf.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
        readonly property int side: root.split ? root.sideWidth(root.draggedWidth || Prefs.getValue("settings.sidebarWidth")
            || Math.round(width * (root.desk ? 0.46 : 0.34))) : 0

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
                    collection: root.collection
                    onChosen: row => {
                        root.sState.fullPage = false;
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
            width: root.radial ? Math.floor((orbit.item?.diameter ?? 0) * 0.655) : stage.width - stage.side - grip.width
            height: root.radial ? Math.floor((orbit.item?.elevation ?? 0) * 0.665) : stage.height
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
                            width: root.dial && quick.width < 660 ? 38 : parent.width
                            height: parent.height
                            radius: root.dial ? 19 : 6
                            color: compactButton.checked ? Colours.primaryContainer : Colours.surfaceContainer
                            border.width: compactButton.hovered || compactButton.visualFocus || root.dial ? 1 : 0
                            border.color: root.dial ? Colours.brassGold : Colours.primary
                        }
                        text: quick.width < 660 ? modelData.icon : ["Looks", "Bars", "Display", "Sound", "Alerts", "System"][index]
                        font.family: quick.width < 660 ? Design.symbolFontFamily : AppearanceStyle.bodyFamily
                        Accessible.name: modelData.title
                        checked: index === root.collection
                        onClicked: root.openGroup(index)
                    }
                }
            }
            Row {
                id: tabs
                anchors { top: quick.bottom; horizontalCenter: parent.horizontalCenter }
                readonly property bool overflow: root.destinations.length > 3 || panel.width < 440
                visible: root.destinations.length > 1
                height: visible ? 41 : 0
                spacing: 6
                Repeater {
                    model: !tabs.overflow ? root.destinations : []
                    AtlasButton {
                        required property int modelData
                        text: PageRegistry.pages[modelData].label
                        checked: root.sState.currentPageIdx === modelData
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
                    text: root.group.title + "   ▾"
                    Accessible.name: "Choose a page in " + root.group.title
                    onClicked: more.open()
                    SettingsPicker {
                        id: more
                        width: browse.width
                        choices: root.destinations.map(idx => ({value: idx, display: PageRegistry.pages[idx].label}))
                        current: root.sState.currentPageIdx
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
        anchors { top: top.bottom; bottom: parent.bottom; left: parent.left; right: parent.right }
        visible: root.indexOpen
        Rectangle {
            anchors.fill: parent
            color: Qt.alpha(Colours.surface, 0.8)
            MouseArea { anchors.fill: parent; onClicked: root.closeIndex(); onWheel: event => event.accepted = true }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            height: parent.height
            width: Math.min(540, parent.width)
            color: Colours.surface
            NavRail {
                id: navRail
                anchors.fill: parent
                sState: root.sState
                onDestinationChosen: root.closeIndex()
                onDismissed: root.closeIndex()
            }
        }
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
