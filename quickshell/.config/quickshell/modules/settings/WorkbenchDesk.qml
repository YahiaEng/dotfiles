import QtQuick
import QtQuick.Effects
import "../"
import "../dashboard"

Rectangle {
    id: desk
    required property int collection
    signal chosen(int index)
    property bool directory: false
    readonly property bool showIndex: directory || width < 270 || height < 350
    readonly property color accent: SettingsInk.desk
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
        visible: desk.width >= 270 && desk.height >= 350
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
            layer.enabled: true
            layer.smooth: true
            layer.mipmap: true
            layer.textureSize: Qt.size(1060, 950)
            layer.effect: MultiEffect { colorization: 0.25; colorizationColor: Colours.secondary }
        }

        // Follow the perspective of the 530 × 475 drawing, front to back.
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            readonly property var regions: [
                [4, [[302,142],[406,116],[406,162],[342,179],[325,201],[325,185],[302,191]]],
                [1, [[180,124],[352,80],[352,101],[180,145]]],
                [0, [[180,145],[352,101],[352,194],[180,237]]],
                [3, [[35,230],[105,211],[143,225],[143,371],[71,389],[35,378]]],
                [2, [[149,411],[374,358],[444,380],[444,396],[223,449],[149,426]]],
                [5, [[143,280],[380,222],[394,231],[394,321],[155,380],[143,375]]]
            ]
            function partAt(px, py) {
                const x = px * 530 / width, y = py * 475 / height;
                for (const [index, polygon] of regions) {
                    let inside = false;
                    for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
                        const [a,b] = polygon[i], [c,d] = polygon[j];
                        if ((b > y) !== (d > y) && x < (c - a) * (y - b) / (d - b) + a)
                            inside = !inside;
                    }
                    if (inside) return index;
                }
                return -1;
            }
            cursorShape: desk.hoverPart < 0 ? Qt.ArrowCursor : Qt.PointingHandCursor
            onPositionChanged: mouse => desk.hoverPart = partAt(mouse.x, mouse.y)
            onExited: desk.hoverPart = -1
            onClicked: mouse => {
                const part = partAt(mouse.x, mouse.y);
                if (part >= 0) desk.chosen(part);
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
                text: (index + 1) + "  " + (map.width < 470 ? PageRegistry.shortNames[index] : modelData.title)
                Accessible.name: modelData.title
                x: Math.max(5, Math.min(map.width - width - 5, map.width * [0.16,0.74,0.61,0.15,0.86,0.85][index] - width / 2))
                y: map.height * [0.15,0.06,0.94,0.41,0.31,0.65][index] - height / 2
                height: map.width < 400 ? 27 : 34
                width: Math.ceil(implicitContentWidth) + 16
                onClicked: desk.chosen(index)
                contentItem: ShellText {
                    text: tag.text
                    font.weight: Font.DemiBold
                    font.pixelSize: map.width >= 470 ? 14 : 13
                    color: tag.active ? Colours.surface : Colours.onSurface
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
        text: desk.showIndex ? "1 – 6    Choose a section" : "Click a part or press its number"
        color: Colours.onSurfaceVariant
        font.pixelSize: 13
    }
}
