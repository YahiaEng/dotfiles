import QtQuick
import QtQuick.Controls.Basic as Basic
import ".."
import "../dashboard"

Rectangle {
    id: search
    required property var picker
    property int hue: -1
    readonly property string collection: categories.currentValue || ""
    readonly property var matches: visible ? picker.results(field.text, collection, hue) : []
    onMatchesChanged: list.currentIndex = matches.length ? 0 : -1
    onHueChanged: if (hue >= 0) picker.loadHues()

    function open(text) {
        field.text = text ?? picker.query;
        hue = picker.hue;
        categories.currentIndex = Math.max(0, categories.indexOfValue(picker.themeFilter));
        field.forceActiveFocus();
        if (!text) field.selectAll();
    }
    function choose(entry) {
        if (matches.length) picker.acceptSearch(entry || matches[0], entry ? "" : field.text, collection, hue);
    }

    width: Math.min(540, picker.width - 24)
    height: body.implicitHeight + 28
    radius: 14
    color: Colours.surfaceContainer
    border.color: Qt.alpha(Colours.onSurface, .15)
    palette: AtlasPalette {}
    MouseArea { anchors.fill: parent }
    Column {
        id: body
        width: parent.width - 28
        anchors.centerIn: parent
        spacing: 9
        Row {
            spacing: 8
            Basic.TextField {
                id: field
                width: body.width - close.width - 8
                height: close.height
                leftPadding: 12
                font.pixelSize: 16
                color: Colours.onSurface
                placeholderTextColor: Qt.alpha(color, .7)
                background: Rectangle { radius: 6; color: Colours.surfaceContainerHighest }
                placeholderText: "Find wallpapers or collections…"
                Keys.onEscapePressed: search.picker.closeSearch()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onUpPressed: list.decrementCurrentIndex()
                onAccepted: search.choose(search.matches[list.currentIndex])
            }
            PressButton { id: close; compact: true; symbol: "close"; text: "Close"; onClicked: search.picker.closeSearch() }
        }
        Row {
            spacing: 8
            Basic.ComboBox {
                id: categories
                width: body.width - reset.width - 8
                height: reset.height
                palette: AtlasPalette {}
                background: Rectangle { radius: 6; color: Colours.surfaceContainerHigh }
                contentItem: Text {
                    leftPadding: 8
                    rightPadding: 24
                    text: categories.displayText
                    color: Colours.onSurface
                    font.pixelSize: 15
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                model: search.picker.themeOptions
                textRole: "name"
                valueRole: "value"
                focusPolicy: Qt.NoFocus
                onActivated: field.forceActiveFocus()
            }
            PressButton {
                id: reset
                compact: true
                text: "Reset"
                onClicked: {
                    field.clear();
                    categories.currentIndex = 0;
                    search.hue = -1;
                    field.forceActiveFocus();
                }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 7
            Repeater {
                model: Colours.filmHues
                Rectangle {
                    required property int index
                    required property string modelData
                    width: Math.min(37, (body.width - 49) / 8)
                    height: width
                    radius: width / 2
                    color: modelData
                    border.width: search.hue === index || hover.hovered ? 2 : 0
                    border.color: Colours.onSurface
                    Accessible.role: Accessible.Button
                    Accessible.name: search.picker.hueNames[index]
                    Text { anchors.centerIn: parent; text: search.hue === parent.index ? "✓" : ""; color: Colours.shadeBlack }
                    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                    ThemedToolTip { visible: hover.hovered; text: parent.Accessible.name }
                    TapHandler { onTapped: search.hue = search.hue === index ? -1 : index }
                }
            }
        }
        ListView {
            id: list
            width: parent.width
            height: Math.max(50, Math.min(312, search.picker.height - 265))
            model: search.matches
            clip: true
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationWraps: true
            Text {
                anchors.centerIn: parent
                visible: !list.count && !search.picker.scanning
                text: "No matches"
                color: Colours.onSurface
            }
            delegate: Rectangle {
                required property int index
                required property string modelData
                width: list.width
                height: 52
                radius: 7
                color: ListView.isCurrentItem ? Colours.primaryContainer : area.containsMouse ? Colours.surfaceContainerHighest : "transparent"
                WallpaperTile { x: 7; y: 6; width: 68; height: 40; picker: search.picker; entry: parent.modelData }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 88
                    width: parent.width - 98
                    text: search.picker.title(parent.modelData) + " · " + search.picker.collection(parent.modelData)
                    elide: Text.ElideRight
                    font.family: "Inter"
                    font.pixelSize: 15
                    color: parent.ListView.isCurrentItem ? Colours.onPrimaryContainer : Colours.onSurface
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: search.choose(parent.modelData)
                }
            }
        }
        Item {
            width: parent.width
            height: done.height
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: search.picker.scanning && search.hue >= 0 ? "Reading colors…" : search.matches.length + " of " + search.picker.library.length
                color: Colours.onSurface
            }
            PressButton {
                id: done
                anchors.right: parent.right
                compact: true
                prominent: true
                text: "Show results"
                enabled: search.matches.length > 0
                onClicked: search.choose("")
            }
        }
    }
}
