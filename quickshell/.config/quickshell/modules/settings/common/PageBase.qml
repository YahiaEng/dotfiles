// modules/settings/common/PageBase.qml — the page contract every group page
// implements (RESEARCH.md pattern #5, Caelestia's PageBase). Title band
// plus a flickable body, matching PanelDialog.qml's own header+Flickable
// shape rather than inventing a second frame idiom in this shell.
import QtQuick
import QtQuick.Controls
import Quickshell
import ".."
import "../../"
import "../../dashboard"

Item {
    id: root

    required property string title
    required property SettingsState sState
    default property alias contentChild: bodyColumn.data
    readonly property var sections: bodyColumn.children.filter(item => item.settingsSection && item.visible && item.title.length > 0)

    function jumpToSection(section) {
        const y = section.mapToItem(bodyFlick.contentItem, 0, 0).y;
        bodyFlick.contentY = Math.min(y, Math.max(0, bodyFlick.contentHeight - bodyFlick.height));
    }

    // Sub-page marker (quick task 260825-wj2 Task 1, D-2) — set true only
    // by a page instantiated as `pages[1..N]` inside a StackPage. Shows the
    // back affordance below; the root page (`pages[0]`) never sets this, so
    // its header stays exactly the title-only shape it already had.
    property bool isSubPage: false

    // Exposed so Pages.qml can scroll a keyboard-focused row into view
    // (fourth live-pass follow-on, Rule 2 — discovered while verifying
    // the row-hover fix via grim+PIL: a row past the fold gets its
    // `rowFocused` ring set correctly, but nothing ever moved the
    // Flickable to show it, so the very fix being verified was
    // invisible for any row that didn't already fit on screen).
    property alias flickable: bodyFlick

    // ── Content width cap (quick task 260825-v3u) ────────────────────────
    // Caelestia's `NexusTokens.maxContentWidth`, 800
    // (plugin/src/Caelestia/Config/tokens.hpp:220), which its own PageBase
    // exposes as `cappedWidth` for exactly this reason. Load-bearing now
    // that the window is screen-sized rather than 960 wide: an uncapped
    // `SettingsSection` binds `width: parent.width`, so on this host every
    // toggle row would stretch its label to the far left and its switch to
    // the far right with ~1.5x the old gap of dead space between them —
    // a row you have to track across to read.
    //
    // The cap is on the CONTENT column only, not on the Flickable, so the
    // whole pane still catches wheel and drag rather than only its left
    // 800px. The title stays full-width and left-aligned with the content,
    // matching Caelestia's own header, which uses `Layout.fillWidth: true`
    // beside capped rows.
    readonly property int cappedWidth: Math.max(0, Math.min(800, width - Design.panelPadding * 2))

    // ── CENTRED, not left-aligned (quick task 260825-v3u round 3) ────────
    // Caelestia's own pages do exactly this: `width: root.cappedWidth` with
    // `anchors.horizontalCenter: parent.horizontalCenter`
    // (modules/nexus/pages/PanelsPage.qml). Round 2 left the capped column
    // hard against the left edge, so on a 1792-wide window ALL the slack
    // piled up on one side — measured off a real capture: content ended at
    // x=1144 with 644px of empty background to its right, over a third of
    // the window. The cap itself is not the problem (it is what keeps a
    // row's label near its control); the lopsidedness was.
    //
    // One inset serves BOTH the header and the body so the page title stays
    // aligned with the left edge of the rows beneath it. Centring the title
    // independently would float it away from the content it labels.
    readonly property int contentInset: Math.max(0, Math.round(((width - Design.panelPadding * 2) - cappedWidth) / 2))

    // Row rather than the old bare Column so a sub-page's back affordance
    // sits beside the title without a second anchored block (which would
    // need its own contentInset math to stay aligned with the rows below).
    readonly property var page: PageRegistry.pages[sState.displayedPageIdx]
    // Records frames the actual row in the existing flickable. Keeping the
    // object in place preserves provider bindings, menus and activation.
    readonly property Item track: sState.track
    readonly property real trackHeight: track?.height ?? 0
    readonly property bool fitsTrack: !!track && height >= 240 && trackHeight <= height - 110
    readonly property bool solo: fitsTrack && !sState.fullPage
    readonly property bool album: solo && plainHeader
    readonly property string featureTitle: {
        if (!track || page.slug !== "appearance") return title;
        switch (track.label) {
        case "Desktop theme": return "Themes";
        case "Color palettes": return "Colors";
        case "Interface font": return "Typography";
        case "Settings layout": return "Browse Settings";
        case "Kando theme": return "Pie menu";
        case "Window material": return "Window finish";
        default: return title;
        }
    }
    readonly property real trackY: {
        let node = track;
        let offset = 0;
        while (node && node !== bodyColumn) {
            offset += node.y;
            node = node.parent;
        }
        return node ? offset : 0;
    }
    readonly property bool pageMenu: !isSubPage && sState.headerPages.length > 1
    readonly property bool centered: plainHeader && !root.isSubPage && Prefs.getValue("settings.layout") === "orrery"
    readonly property bool plainHeader: AppearanceStyle.desktop === "atlas"
    readonly property bool showWallpaper: AppearanceStyle.windows && wallpaper.status === Image.Ready

    Rectangle {
        id: banner
        anchors { top: parent.top; left: parent.left; right: parent.right }
        height: root.plainHeader ? 46 : AppearanceStyle.paper ? 77 : AppearanceStyle.homeComputer ? 70 : AppearanceStyle.pixel ? 63 : 76
        color: AppearanceStyle.paper || root.plainHeader ? "transparent" : Colours.surfaceContainerHigh
        clip: true
        PaperFrame {
            anchors.fill: parent
            visible: AppearanceStyle.paper
            folded: true
            foldSize: 20
            face: Colours.surfaceVariant
        }
        HomeBevel {
            anchors.fill: parent
            anchors.margins: 4
            visible: AppearanceStyle.homeComputer
            face: Colours.secondaryContainer
            inset: true
        }
        Image {
            anchors.fill: parent
            id: wallpaper
            visible: root.showWallpaper
            source: AppearanceStyle.windows ? "file://" + Quickshell.env("HOME") + "/.local/state/theme/current.jpg" : ""
            asynchronous: true; fillMode: Image.PreserveAspectCrop; sourceSize.width: 1080
        }
        Rectangle {
            anchors.fill: parent
            visible: root.showWallpaper
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha(Colours.wallpaperScrim, 229 / 255) }
                GradientStop { position: 0.68; color: Qt.alpha(Colours.wallpaperScrim, 189 / 255) }
                GradientStop { position: 1; color: Qt.alpha(Colours.wallpaperScrim, 37 / 255) }
            }
        }
        ShellText {
            x: Design.panelPadding + root.contentInset + (AppearanceStyle.homeComputer ? 44 : 0)
            visible: !root.plainHeader && (!AppearanceStyle.homeComputer || !root.isSubPage)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: AppearanceStyle.paper ? 55 : AppearanceStyle.homeComputer ? 44 : 50
            text: PageRegistry.categoryLabels[PageRegistry.groupFor(root.sState.currentPageIdx)] || ""
            fontRole: "heading"
            font.pixelSize: 12; font.weight: Font.DemiBold
            color: root.showWallpaper ? "#f1ebec" : Colours.onSurfaceVariant
        }
    }
    Row {
        id: headerColumn
        anchors.bottom: banner.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: root.plainHeader ? 4 : 12
        // Leave the top corners inside the engraved ring, including the Sections button.
        width: root.sState.dialDiameter ? Math.min(root.cappedWidth, Math.floor(root.sState.dialDiameter * 0.52)) : root.cappedWidth
        spacing: Design.spacingMd

        // Back affordance (D-2) — shown only when this instance is a
        // sub-page (StackPage's `pages[1..N]`). `Loader` + `active`, the
        // same lazy-visibility idiom the vendored reference uses, so a
        // root page (`isSubPage: false`, the overwhelming majority) pays
        // nothing for a button it never shows.
        Loader {
            id: backLoader
            anchors.verticalCenter: parent.verticalCenter
            active: root.isSubPage
            visible: active
            sourceComponent: AtlasButton {
                id: backButton
                implicitWidth: Design.settingsIconSize + Design.spacingSm * 2
                implicitHeight: implicitWidth
                Accessible.name: "Back"
                onClicked: root.sState.closeSubPage()
                Keys.onReturnPressed: click()
                background: Rectangle {
                    radius: height / 2
                    color: root.showWallpaper ? "#80181920" : Colours.surfaceContainerHigh
                    border.width: backButton.hovered || backButton.visualFocus ? 2 : 0
                    border.color: root.showWallpaper ? "white" : Colours.primary
                }
                contentItem: ShellText {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: Design.settingsIconSize
                    symbol: "arrow_back"
                    color: root.showWallpaper ? "white" : Colours.onSurface
                }
            }
        }

        HomeIcon {
            id: pageIcon
            visible: AppearanceStyle.homeComputer && !root.isSubPage
            glyph: root.page?.icon || "settings"
            width: 34
            height: width
        }
        ShellText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, headerColumn.width - (backLoader.active ? backLoader.width + headerColumn.spacing : 0)
                - (pageIcon.visible ? pageIcon.width + headerColumn.spacing : 0)
                - (viewButton.visible ? viewButton.width + headerColumn.spacing : 0)
                - (sectionButton.visible ? sectionButton.width + headerColumn.spacing : 0))
            elide: root.pageMenu ? Text.ElideMiddle : Text.ElideRight
            text: (root.album ? root.featureTitle : root.title) + (root.pageMenu ? "  ▾" : "")
            horizontalAlignment: root.centered ? Text.AlignHCenter : Text.AlignLeft
            id: pageTitle
            readonly property int balance: sectionButton.width + headerColumn.spacing
            TextMetrics {
                id: naturalTitle
                font: pageTitle.font
                text: pageTitle.text
            }
            leftPadding: root.centered && sectionButton.visible
                && (root.sState.dialDiameter ? naturalTitle.advanceWidth + balance <= width : root.width >= 440)
                ? balance : 0
            AtlasButton {
                id: titleButton
                visible: root.pageMenu
                anchors.fill: parent
                Accessible.name: root.title + ", choose page"
                background: Rectangle {
                    radius: AppearanceStyle.controlRadius(6)
                    color: titleButton.hovered ? Qt.alpha(Colours.primary, 0.08) : "transparent"
                    border.color: titleButton.visualFocus ? SettingsInk.accent : "transparent"
                }
                onClicked: pagesMenu.open()
                SettingsPicker {
                    id: pagesMenu
                    width: Math.min(274, root.cappedWidth)
                    x: root.centered ? (titleButton.width - width) / 2 : 0
                    choices: root.sState.headerPages.map(idx => ({ value: idx, display: PageRegistry.pages[idx].label }))
                    current: root.sState.displayedPageIdx
                    onChosen: value => root.sState.selectSearchResult({ destination: true, pageIdx: value })
                }
            }
            fontRole: "heading"
            font.pixelSize: root.album ? 28 : root.plainHeader ? (root.width < 400 ? 18 : root.centered ? 26 : 23) : AppearanceStyle.paper ? 37 : AppearanceStyle.homeComputer ? 25 : 28
            font.weight: Design.weightEmphasis
            color: root.showWallpaper ? "#ffffff" : Colours.onSurface
        }
        AtlasButton {
            id: viewButton
            visible: root.fitsTrack
            anchors.verticalCenter: parent.verticalCenter
            text: root.solo ? "Full page" : "Single setting"
            onClicked: root.sState.fullPage = !root.sState.fullPage
        }
        AtlasButton {
            id: sectionButton
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.solo && root.sections.length >= 2 && bodyFlick.contentHeight > bodyFlick.height
            text: root.width >= 480 && !root.centered ? "Sections" : ""
            Accessible.name: "Jump to section"
            implicitWidth: Math.max(36, implicitContentWidth + leftPadding + rightPadding)
            implicitHeight: Math.max(32, implicitContentHeight + topPadding + bottomPadding)
            contentItem: Item {
                implicitWidth: sectionLabel.implicitWidth
                implicitHeight: sectionLabel.implicitHeight

                Row {
                    id: sectionLabel
                    anchors.centerIn: parent
                    spacing: 5
                    ShellText {
                        anchors.verticalCenter: parent.verticalCenter
                        symbol: "toc"
                        font.pixelSize: 18
                        color: Colours.onSurface
                    }
                    ShellText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: sectionButton.text.length > 0
                        text: sectionButton.text
                        color: Colours.onSurface
                    }
                }
            }
            onClicked: sectionMenu.open()
            Keys.onReturnPressed: click()

            AtlasMenu {
                id: sectionMenu
                margins: Design.spacingXs
                width: Math.min(252, root.width - 2 * Design.spacingXs)
                x: sectionButton.width - width
                y: sectionButton.height + Design.spacingXs

                background: Rectangle {
                    radius: AppearanceStyle.controlRadius(10)
                    color: Colours.surfaceVariant
                    border.width: 1
                    border.color: Colours.outline
                }

                Repeater {
                    model: root.sections
                    MenuItem {
                        id: entry
                        required property var modelData
                        text: modelData.title
                        implicitHeight: 34
                        onTriggered: root.jumpToSection(modelData)
                        contentItem: ShellText {
                            text: entry.text
                            color: Colours.onSurface
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }
                        background: Rectangle {
                            color: entry.highlighted ? Colours.secondaryContainer : "transparent"
                        }
                    }
                }
            }
        }
    }

    // Sibling of bodyFlick, never a child of it — a Flickable's default
    // property appends Item children to its scrolled contentItem, so a bar
    // declared inside would scroll out of the viewport it reports on.
    ThemedScrollBar {
        flickable: bodyFlick
        visible: !root.solo && scrollable
    }

    Loader {
        id: illustration
        active: root.solo && root.height - banner.height - root.trackHeight >= 130
        anchors { top: banner.bottom; horizontalCenter: parent.horizontalCenter }
        width: root.cappedWidth
        height: active ? Math.min(146, root.height - banner.height - root.trackHeight - 64) : 0
        sourceComponent: TrackArtwork {
            slug: root.page.slug
            label: root.track?.label ?? ""
            value: root.track?.currentDisplay ?? ""
        }
    }

    // Restore the previous full-page position when the isolated row is released.
    property real savedScroll: 0
    onSoloChanged: {
        if (solo) savedScroll = bodyFlick.contentY;
        else bodyFlick.contentY = savedScroll;
    }

    Binding {
        target: bodyFlick
        property: "contentY"
        when: root.solo
        value: root.trackY
    }

    ShellText {
        visible: root.solo && height + 12 <= root.height - y
        anchors { top: bodyFlick.bottom; topMargin: 12; horizontalCenter: parent.horizontalCenter }
        width: root.cappedWidth - 24
        text: root.track?.helpText || ({
            "Desktop theme": "Choose the look of your desktop and apps. Super+T opens Themes and Colors.",
            "Settings layout": "Switch between record sleeves, the illustrated desk and the orbital dial.",
            "Interface font": "The desktop theme supplies the typeface used for menus and labels.",
            "Icon theme": "Choose the icons used for applications, folders and files."
        })[root.track?.label] || ""
        color: Colours.onSurfaceVariant
        wrapMode: Text.WordWrap
        font.pixelSize: 14
        maximumLineCount: 3
        elide: Text.ElideRight
    }

    WheelHandler {
        enabled: !root.solo
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = event.angleDelta.y;
            const maxY = Math.max(0, bodyFlick.contentHeight - bodyFlick.height);
            bodyFlick.contentY = Math.max(0, Math.min(maxY, bodyFlick.contentY - delta));
        }
    }

    Flickable {
        id: bodyFlick
        interactive: !root.solo
        anchors.top: illustration.bottom
        anchors.topMargin: root.plainHeader ? Design.spacingSm : Design.spacingLg
        anchors.left: parent.left
        anchors.right: parent.right
        height: root.solo ? root.trackHeight : Math.max(0, root.height - y - Design.panelPadding)
        anchors.margins: Design.panelPadding
        clip: true
        contentHeight: bodyColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        // Default Flickable wheel handling moves in coarse content-relative
        // jumps; an explicit pixel step plus an animated contentY turns each
        // notch into a fixed glide. This is the "clunky" the operator named.
        flickDeceleration: 4000
        maximumFlickVelocity: 3500

        Behavior on contentY {
            enabled: !root.solo && Motion.motionEnabled && !bodyFlick.dragging && !bodyFlick.flicking
            NumberAnimation {
                duration: Motion.standardDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.standardEasing
            }
        }

        Column {
            id: bodyColumn
            // `Math.max(0, ...)` rather than the bare cap: `root.width` is 0
            // for the frame between incubation and anchoring (Pages.qml
            // incubates each page and assigns `anchors.fill` afterwards), and
            // a negative width is a QML warning plus a zero-size layout that
            // some children latch onto.
            x: root.contentInset
            width: Math.max(0, Math.min(root.cappedWidth, bodyFlick.width))
            spacing: Design.spacingLg
        }
    }

    // Let a partially visible row recede into the page instead of cutting
    // through its text. Keep the scrollbar and every resting row clear.
    Rectangle {
        anchors { left: bodyFlick.left; right: bodyFlick.right; bottom: bodyFlick.bottom; rightMargin: 6 }
        height: bodyFlick ? Math.min(28, Math.max(0, bodyFlick.contentHeight - bodyFlick.contentY - bodyFlick.height)) : 0
        visible: root.plainHeader && !root.solo && height > 0
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Colours.surface, 0) }
            GradientStop { position: 1; color: Colours.surface }
        }
    }
}
