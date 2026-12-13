import QtQuick
import Quickshell
import "dashboard"

Item {
    id: root

    property string text: ""
    property int delay: Design.tooltipDelayMs
    property TooltipFrame tooltip: null

    width: 0
    height: 0
    visible: false

    onVisibleChanged: {
        if (visible) {
            dwell.restart();
        } else {
            dwell.stop();
            tooltip?.destroy();
            tooltip = null;
        }
    }
    Component.onCompleted: if (visible) dwell.restart()

    Timer {
        id: dwell
        interval: root.delay
        onTriggered: {
            const content = root.QsWindow.window?.contentItem;
            const trigger = root.parent;
            if (!trigger || !content) return;
            root.tooltip = tooltipComponent.createObject(root, {
                parent: content,
                triggerBounds: trigger.mapToItem(content, Qt.rect(0, 0, trigger.width, trigger.height)),
            });
        }
    }

    // Attach the frame after hover settles. Moving existing items in
    // response to a window change can interrupt Qt as it attaches the scene.
    Component {
        id: tooltipComponent

        TooltipFrame {
            id: bubble
            required property rect triggerBounds
            readonly property real gap: Design.spacingXs
            readonly property real below: triggerBounds.y + triggerBounds.height + gap
            readonly property real above: triggerBounds.y - height - gap

            visible: root.visible && !!root.text
            z: 1000
            width: Math.min(label.implicitWidth + Design.spacingSm * 2, 440,
                Math.max(1, (parent?.width ?? 0) - gap * 2))
            height: label.contentHeight + gap * 2
            x: Math.max(gap, Math.min(triggerBounds.x + (triggerBounds.width - width) / 2,
                (parent?.width ?? 0) - width - gap))
            y: Math.max(gap, below + height + gap <= (parent?.height ?? 0) ? below : above)

            ShellText {
                id: label
                anchors.centerIn: parent
                width: Math.max(1, parent.width - Design.spacingSm * 2)
                text: root.text
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: bubble.foreground
            }
        }
    }
}
