// modules/settings/common/SettingsSection.qml — end-4's ContentSection
// shape (RESEARCH.md's "prefer Caelestia's decomposition, borrow end-4's
// one idea"): icon + title header row over a spaced content column, so
// each group page's rows are visually grouped without inventing a second
// frame per section.
import QtQuick
import "../../"
import "../../dashboard"

Column {
    id: root

    readonly property bool settingsSection: true
    property string title: ""
    property string icon: ""
    default property alias content: contentColumn.data

    // FIX (tracer checkpoint fail, garbled visuals): without an explicit
    // width, `root` is a bare Column whose width derives from the MAX of
    // its own children's widths — and `contentColumn` below binds ITS OWN
    // width back to `root.width`. That is a genuine circular binding, not
    // a hypothetical one: measured live (diagnostic Component.onCompleted)
    // at root.width=81px — just enough to fit the "Theme" header row — so
    // every row inside `contentColumn` (SelectRow/NavRow, whose own
    // implicitWidth reads `parent.width`) rendered squeezed into ~81px,
    // overlapping its own label/dropdown internally. `parent` here is
    // whichever Column places this section (PageBase's `bodyColumn`,
    // itself bound to the page's own concrete `bodyFlick.width`) — binding
    // to THAT breaks the cycle with a real, non-self-referential width.
    width: parent ? parent.width : implicitWidth

    spacing: Design.spacingSm

    Item {
        visible: AppearanceStyle.homeComputer && root.title.length > 0
        width: root.width
        height: visible ? 30 : 0
        HomeBevel { anchors.fill: parent; face: Colours.secondaryContainer }
        Row {
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            spacing: 6
            HomeIcon { visible: root.icon.length > 0; glyph: root.icon; width: 20; height: 20 }
            ShellText { text: root.title; fontRole: "heading"; font.pixelSize: 14; font.weight: Design.weightEmphasis; color: Colours.onSurface }
        }
    }

    Row {
        spacing: Design.spacingSm
        visible: !AppearanceStyle.homeComputer && root.title.length > 0

        ShellText {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon.length > 0
            font.pixelSize: Design.iconSizeMd
            symbol: root.icon
            color: Colours.onSurfaceVariant
        }
        ShellText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            fontRole: "heading"
            font.pixelSize: Design.settingsFontRow
            font.weight: Design.weightEmphasis
            color: Colours.onSurfaceVariant
        }
    }

    Column {
        id: contentColumn
        width: root.width
        spacing: AppearanceStyle.desktop === "atlas" ? 4 : 2
    }
}
