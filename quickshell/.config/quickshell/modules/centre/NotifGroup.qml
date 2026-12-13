import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import Quickshell
import Quickshell.Services.Notifications
import "../"
import "../dashboard"
import "../bar"
import "../notifications"

Item {
    id: groupItem

    property var groupData: ({})
    property bool expanded: false
    property real nowMs: Date.now()

    signal toggleExpandRequested()
    signal clearNotificationRequested(string key)
    signal clearGroupRequested(string appName)

    readonly property string groupAppName: groupItem.groupData.appName || ""
    readonly property var groupItems: groupItem.groupData.items || []
    readonly property int groupCount: groupItem.groupItems.length
    readonly property var _first: groupItem.groupCount > 0 ? groupItem.groupItems[0] : null

    readonly property bool _headerCritical: groupItem.groupItems.some(function (item) {
        return item.urgency === NotificationUrgency.Critical;
    })

    // Qt can return a missing-icon placeholder for unknown theme names.
    function _looksLikeThemeName(name) {
        return name.indexOf("/") === -1 && name.indexOf("://") === -1;
    }
    function resolveAppIconSource(entry) {
        if (!entry)
            return "";
        if (entry.appIcon && entry.appIcon.length > 0 && (!groupItem._looksLikeThemeName(entry.appIcon) || Quickshell.hasThemeIcon(entry.appIcon))) {
            var p = Quickshell.iconPath(entry.appIcon, "");
            if (p.length > 0)
                return p;
        }
        if (entry.desktopEntry && entry.desktopEntry.length > 0) {
            var de = DesktopEntries.byId(entry.desktopEntry);
            if (de && de.icon && (!groupItem._looksLikeThemeName(de.icon) || Quickshell.hasThemeIcon(de.icon))) {
                var p2 = Quickshell.iconPath(de.icon, "");
                if (p2.length > 0)
                    return p2;
            }
        }
        // Round-9 tier (see the `_pictureSrc` note below): a themed icon
        // supplied as `notify-send -i <name>` arrives in `image` as an
        // `image://icon/` provider URI, never in `appIcon`. It is excluded
        // from the picture tier there, so it is picked up HERE — otherwise
        // a sender that supplies only that hint (every theme-engine script
        // in this repo) would resolve no icon at all and fall through to
        // the generic glyph, which is a quieter version of the same bug.
        if (entry.image && entry.image.startsWith("image://icon/") && !pictureSource(entry.image))
            return entry.image;
        return "";
    }

    // Caelestia's own updateTimeStr() bucket shape (RESEARCH.md "Don't
    // Hand-Roll"), reproduced here since this file owns every row's
    // relative label — never a per-row polling element, per the header.
    // Quickshell also represents absolute image-path hints as icon-provider URLs.
    function pictureSource(image) {
        if (!image) return "";
        if (!image.startsWith("image://icon/")) return image;
        const path = image.slice("image://icon/".length);
        if (path.startsWith("file://")) return path;
        return path.startsWith("/") ? "file://" + path.split("/").map(encodeURIComponent).join("/") : "";
    }

    function relativeTimeLabel(ts) {
        var diffMs = Math.max(0, groupItem.nowMs - ts);
        var diffSec = Math.floor(diffMs / 1000);
        if (diffSec < 60)
            return "now";
        var diffMin = Math.floor(diffSec / 60);
        if (diffMin < 60)
            return diffMin + "m";
        var diffHour = Math.floor(diffMin / 60);
        if (diffHour < 24)
            return diffHour + "h";
        var diffDay = Math.floor(diffHour / 24);
        if (diffDay === 1)
            return "yesterday";
        return diffDay + "d";
    }

    property real viewportTop: 0
    property real viewportBottom: 0
    readonly property bool stacked: AppearanceStyle.mac && groupCount > 1 && !expanded
    implicitHeight: headerRow.height + (expanded ? rowsColumn.implicitHeight + 6 : stacked ? 6 : 0)
    height: implicitHeight
    clip: true
    Behavior on height {
        enabled: Motion.motionEnabled
        NumberAnimation {
            duration: Motion.spatialMoveDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Motion.spatialMoveEasing
        }
    }

    Rectangle {
        visible: groupItem.stacked
        anchors { left: headerRow.left; right: headerRow.right; bottom: headerRow.bottom; leftMargin: 8; rightMargin: 8; bottomMargin: -6 }
        height: 24
        radius: 11
        color: Colours.surfaceContainer
        border.color: Colours.outlineVariant
    }
    Rectangle {
        id: headerRow
        width: parent.width
        height: AppearanceStyle.homeComputer ? 60 : 68
        radius: AppearanceStyle.mac ? 15 : AppearanceStyle.controlRadius(10)
        color: AppearanceStyle.pixel ? (groupToggle.hovered || groupItem.expanded
            ? AppearanceStyle.questHeader : AppearanceStyle.questWell)
            : groupToggle.hovered || groupItem.expanded ? BarRoles.capsuleHover
            : AppearanceStyle.mac ? Colours.surfaceContainerHighest
            : AppearanceStyle.windows ? Colours.surface : BarRoles.capsule
        border.width: AppearanceStyle.pixel || AppearanceStyle.windows || AppearanceStyle.mac ? 1 : 0
        border.color: groupItem.expanded ? Colours.primary : Colours.outlineVariant
        HomeBevel {
            anchors.fill: parent
            visible: AppearanceStyle.homeComputer
            face: groupItem.expanded ? Colours.primaryContainer : Colours.surface
            inset: groupItem.expanded
        }
        Basic.AbstractButton {
            id: groupToggle
            anchors.fill: parent
            hoverEnabled: true
            Accessible.name: (groupItem.groupAppName || "Unknown") + ", " + groupItem.groupCount + " notifications"
            Accessible.expanded: groupItem.expanded
            onClicked: groupItem.toggleExpandRequested()
            background: Rectangle {
                radius: headerRow.radius
                color: "transparent"
                border.width: groupToggle.visualFocus ? 2 : 0
                border.color: BarRoles.accent
            }
        }
        RowLayout {
            anchors.fill: parent
            anchors.margins: AppearanceStyle.homeComputer ? 7 : 10
            spacing: 10
            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 28
                Image {
                    id: appIcon
                    visible: !AppearanceStyle.homeComputer
                    anchors.fill: parent
                    source: groupItem.resolveAppIconSource(groupItem._first)
                    sourceSize: Qt.size(40, 40)
                    fillMode: Image.PreserveAspectFit
                }
                HomeIcon {
                    anchors.fill: parent
                    visible: AppearanceStyle.homeComputer
                    glyph: groupItem._headerCritical ? "error" : "notifications"
                }
                ShellText {
                    anchors.centerIn: parent
                    visible: !AppearanceStyle.homeComputer && appIcon.status !== Image.Ready
                    symbol: groupItem._headerCritical ? "error" : "notifications"
                    color: groupItem._headerCritical ? BarRoles.danger : BarRoles.accent
                    font.pixelSize: 23
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    ShellText {
                        Layout.fillWidth: true
                        text: groupItem.groupAppName || "Unknown"
                        textFormat: Text.PlainText
                        heading: true
                        font.pixelSize: 17
                        font.weight: AppearanceStyle.homeComputer ? Font.Normal : Font.DemiBold
                        color: BarRoles.notifSurfaceFg
                        elide: Text.ElideRight
                    }
                    ShellText {
                        text: groupItem._first ? groupItem.relativeTimeLabel(groupItem._first.timestamp) : ""
                        color: BarRoles.capsuleFg
                        fontRole: "readout"
                        font.pixelSize: Design.fontLabel
                    }
                    Rectangle {
                        implicitWidth: Math.max(22, countLabel.implicitWidth + 10)
                        implicitHeight: 21
                        radius: AppearanceStyle.controlRadius(10)
                        color: BarRoles.surfaceColour
                        ShellText {
                            id: countLabel
                            anchors.centerIn: parent
                            text: groupItem.groupCount
                            font.pixelSize: Design.fontLabel
                            color: BarRoles.accent
                        }
                    }
                    ShellText {
                        symbol: groupItem.expanded ? "expand_less" : "expand_more"
                        color: BarRoles.capsuleFg
                        font.pixelSize: 18
                    }
                }
                ShellText {
                    Layout.fillWidth: true
                    text: groupItem._first?.summary || groupItem._first?.body || ""
                    textFormat: Text.PlainText
                    font.pixelSize: 15
                    color: BarRoles.capsuleFg
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }
            }
            Basic.ToolButton {
                id: clearGroup
                implicitWidth: 34
                implicitHeight: 34
                Accessible.name: "Dismiss all notifications from " + (groupItem.groupAppName || "Unknown")
                ThemedToolTip { visible: clearGroup.hovered; text: "Dismiss group" }
                contentItem: Item {
                    HomeIcon { anchors.centerIn: parent; width: 22; height: 22; visible: AppearanceStyle.homeComputer; glyph: "delete_sweep" }
                    ShellText {
                        anchors.fill: parent
                        visible: !AppearanceStyle.homeComputer
                        text: "delete_sweep"
                    font.family: Design.symbolFontFamily
                    font.pixelSize: 21
                    color: clearGroup.hovered ? BarRoles.danger : BarRoles.capsuleFg
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    }
                }
                background: Rectangle {
                    radius: AppearanceStyle.controlRadius(width / 2)
                    HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer; face: parent.color; inset: clearGroup.down }
                    color: clearGroup.hovered || clearGroup.visualFocus ? BarRoles.capsuleHover : BarRoles.surfaceColour
                }
                onClicked: groupItem.clearGroupRequested(groupItem.groupAppName)
            }
        }
    }
    Column {
        id: rowsColumn
        anchors { top: headerRow.bottom; topMargin: 6; left: parent.left; leftMargin: 12; right: parent.right }
        spacing: 6
        visible: groupItem.expanded
        Repeater {
            model: groupItem.expanded ? groupItem.groupItems : []
            Rectangle {
                id: message
                required property var modelData
                width: rowsColumn.width
                height: details.implicitHeight + 22
                radius: AppearanceStyle.mac ? 13 : AppearanceStyle.controlRadius(9)
                color: AppearanceStyle.windows || AppearanceStyle.mac ? Colours.surfaceContainer : BarRoles.notifSurfaceHover
                border.color: BarRoles.capsuleTrack
                readonly property var actions: NotifServer.historyActions(modelData.key)
                readonly property var labeledActions: actions.filter(action => action.identifier === "default" || action.text.trim().length > 0)
                readonly property string picture: groupItem.pictureSource(modelData.image)
                readonly property bool hasPicture: picture !== ""
                readonly property bool capture: hasPicture && /screenshot|screen[ -]?capture|flameshot|spectacle|截屏/i.test(
                    [groupItem.groupAppName, modelData.summary, picture].join(" "))
                readonly property real topInGroup: rowsColumn.y + y
                readonly property bool inView: groupItem.viewportBottom > groupItem.viewportTop
                    && topInGroup + height > groupItem.viewportTop && topInGroup < groupItem.viewportBottom

                HomeBevel { anchors.fill: parent; visible: AppearanceStyle.homeComputer; inset: true; face: Colours.surface }
                ColumnLayout {
                    id: details
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 11 }
                    spacing: 6
                    RowLayout {
                        Layout.fillWidth: true
                        ShellText {
                            Layout.fillWidth: true
                            text: message.modelData.summary
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            font.pixelSize: Design.fontBody
                            font.weight: Font.DemiBold
                            color: message.modelData.urgency === NotificationUrgency.Critical ? BarRoles.danger : BarRoles.notifSurfaceFg
                        }
                        ShellText {
                            text: groupItem.relativeTimeLabel(message.modelData.timestamp)
                            color: BarRoles.capsuleFg
                            font.pixelSize: Design.fontLabel
                        }
                        Basic.ToolButton {
                            id: dismiss
                            implicitWidth: 30
                            implicitHeight: 30
                            Accessible.name: "Dismiss notification"
                            contentItem: ShellText {
                                text: "close"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                font.family: Design.symbolFontFamily; font.pixelSize: 18
                                color: dismiss.hovered ? BarRoles.danger : BarRoles.capsuleFg
                            }
                            background: Rectangle { radius: AppearanceStyle.controlRadius(15); color: dismiss.hovered || dismiss.visualFocus ? BarRoles.capsule : "transparent" }
                            onClicked: groupItem.clearNotificationRequested(message.modelData.key ?? String(message.modelData.id))
                        }
                    }
                    ShellText {
                        Layout.fillWidth: true
                        visible: text.length > 0
                        text: message.modelData.body || ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        font.pixelSize: 15
                        color: BarRoles.capsuleFg
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: message.capture ? Math.min(152, width * 0.48) : 38
                        visible: message.hasPicture && preview.status !== Image.Error
                        Image {
                            id: preview
                            anchors.fill: parent
                            source: message.hasPicture && message.inView ? message.picture : ""
                            sourceSize: message.capture ? Qt.size(560, 300) : Qt.size(76, 76)
                            asynchronous: true
                            cache: false
                            fillMode: Image.PreserveAspectFit
                            horizontalAlignment: Image.AlignLeft
                        }
                    }
                    Flow {
                        Layout.fillWidth: true
                        visible: message.labeledActions.length > 0
                        spacing: 5
                        Repeater {
                            model: message.labeledActions
                            InboxButton {
                                required property var modelData
                                label: modelData.text.trim() || qsTr("Open")
                                onClicked: NotifServer.invokeSessionAction(message.modelData.key, modelData.identifier)
                            }
                        }
                    }
                }
            }
        }
    }
}
