import QtQuick
import "../"
import "../dashboard"

Rectangle {
    id: desk
    required property int collection
    signal chosen(int index)
    property bool directory: false
    readonly property bool showIndex: directory || width < 376 || height < 415
    readonly property color accent: Colours.tertiary
    color: Colours.surfaceContainerLow
    radius: AppearanceStyle.controlRadius(14)
    clip: true

    Canvas {
        id: grid
        anchors.fill: parent
        property color ink: Qt.alpha(Colours.secondary, 0.1)
        onInkChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.strokeStyle = ink;
            ctx.beginPath();
            for (let x = 0.5; x < width; x += 24) { ctx.moveTo(x, 0); ctx.lineTo(x, height); }
            for (let y = 0.5; y < height; y += 24) { ctx.moveTo(0, y); ctx.lineTo(width, y); }
            ctx.stroke();
        }
    }

    Row {
        id: tabs
        anchors { top: parent.top; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        spacing: 6
        visible: desk.width >= 376 && desk.height >= 415
        Repeater {
            model: ["Desk", "Index"]
            AtlasButton {
                required property int index
                required property string modelData
                text: modelData
                width: 88
                height: 34
                checked: desk.showIndex === (index === 1)
                onClicked: desk.directory = index === 1
            }
        }
    }

    Item {
        id: map
        visible: !desk.showIndex
        anchors.centerIn: parent
        width: Math.min(parent.width, (parent.height - 106) * 530 / 475)
        height: width * 475 / 530
        Image {
            anchors.fill: parent
            source: "../../assets/settings/desk.webp"
            mipmap: true
        }

        // Hot regions in the same 530 × 475 coordinates as the illustration.
        Repeater {
            model: [[0, 182, 150, 153, 65], [1, 177, 98, 173, 44], [2, 205, 360, 225, 62],
                [3, 49, 256, 91, 114], [4, 303, 141, 108, 56], [5, 157, 244, 222, 84]]
            MouseArea {
                required property var modelData
                x: modelData[1] * map.width / 530
                y: modelData[2] * map.height / 475
                width: modelData[3] * map.width / 530
                height: modelData[4] * map.height / 475
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: desk.chosen(modelData[0])
                onContainsMouseChanged: desk.hoverPart = containsMouse ? modelData[0] : -1
            }
        }
        Repeater {
            model: PageRegistry.collections
            AtlasButton {
                id: tag
                required property var modelData
                required property int index
                readonly property bool active: desk.collection === index
                readonly property bool lit: hovered || visualFocus || desk.hoverPart === index
                text: modelData.title
                x: Math.max(5, Math.min(map.width - width - 5, map.width * [0.16,0.74,0.61,0.15,0.86,0.85][index] - width / 2))
                y: map.height * [0.15,0.06,0.94,0.41,0.31,0.65][index] - height / 2
                height: 36
                width: Math.ceil(implicitContentWidth) + 24
                onClicked: desk.chosen(index)
                contentItem: ShellText {
                    text: tag.text
                    font.weight: Font.DemiBold
                    font.pixelSize: map.width > 455 ? 15 : 13
                    color: tag.active ? Colours.onTertiary : Colours.onSurface
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                }
                background: Rectangle {
                    color: tag.active ? desk.accent : Colours.surfaceContainer
                    border.width: tag.lit ? 2 : 1
                    border.color: tag.lit || tag.active ? desk.accent : Colours.outline
                    radius: 7
                }
            }
        }
    }
    property int hoverPart: -1

    ListView {
        visible: desk.showIndex
        anchors { top: parent.top; bottom: legend.top; left: parent.left; right: parent.right; margins: 12; topMargin: tabs.visible ? 60 : 12 }
        model: visible ? PageRegistry.collections : []
        clip: true
        spacing: 5
        currentIndex: desk.collection
        delegate: AtlasButton {
            id: entry
            required property var modelData
            required property int index
            width: ListView.view.width
            height: Math.min(81, Math.max(52, (ListView.view.height - 25) / 6))
            text: modelData.title
            checked: index === desk.collection
            onClicked: desk.chosen(index)
            contentItem: Row {
                spacing: 12
                ShellText {
                    anchors.verticalCenter: parent.verticalCenter
                    symbol: entry.modelData.icon
                    font.pixelSize: 22
                    color: entry.checked ? Colours.primary : Colours.onSurface
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - 70)
                    ShellText { text: entry.text; width: parent.width; elide: Text.ElideRight; color: Colours.onSurface; font.weight: Font.DemiBold }
                    ShellText { text: entry.modelData.hint; width: parent.width; elide: Text.ElideRight; font.pixelSize: 13; color: Colours.onSurfaceVariant }
                }
                ShellText { anchors.verticalCenter: parent.verticalCenter; text: entry.index + 1; color: Colours.onSurfaceVariant }
            }
        }
    }

    ShellText {
        id: legend
        anchors { bottom: parent.bottom; bottomMargin: 14; horizontalCenter: parent.horizontalCenter }
        text: desk.showIndex ? "1 – 6    Choose a section" : "1 – 6    ·    Click a part or label"
        color: Colours.onSurfaceVariant
        font.pixelSize: 13
    }
}
