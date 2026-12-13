import QtQuick
import Quickshell
import Quickshell.Io
import ".."
import "../dashboard"
import "../settings/common"
import "fuzzy.js" as Fuzzy

Item {
    id: root

    width: parent ? parent.width : 0
    implicitHeight: Math.min(490, Math.max(1, count) * 44 + 36)

    property var dismissCallback: null
    property var shortcuts: []
    property bool loaded: false
    property bool loadFailed: false
    property int currentIndex: 0
    readonly property string query: LauncherState.query.trim()
    readonly property int count: rows.length
    readonly property var rows: {
        if (!query) return shortcuts;
        const exact = shortcuts.filter(row => row.chord.toLowerCase() === query.toLowerCase());
        if (exact.length) return exact;
        return shortcuts.map(row => ({ row, score: Fuzzy.score(query, row.chord + " " + row.description + " " + row.group) }))
            .filter(match => match.score >= 0).sort((a, b) => b.score - a.score).map(match => match.row);
    }

    onRowsChanged: {
        currentIndex = 0;
        shortcutList.positionViewAtBeginning();
    }
    onCurrentIndexChanged: shortcutList.positionViewAtIndex(currentIndex, ListView.Contain)

    function activate() {
        const row = rows[currentIndex];
        if (!row) return;
        Quickshell.execDetached(["wl-copy", "--", row.chord]);
        if (dismissCallback) dismissCallback();
    }

    Process {
        running: true
        command: [Quickshell.env("HOME") + "/.config/hypr/scripts/cheat-sheet-parser.sh", "--dump"]
        stdout: StdioCollector { id: bindings }
        onExited: code => {
            root.loadFailed = code !== 0;
            if (!root.loadFailed) {
                const groups = new Map();
                for (const line of bindings.text.split("\n")) {
                    const fields = line.split("\t");
                    if (fields.length !== 3) continue;
                    if (!groups.has(fields[0])) groups.set(fields[0], []);
                    groups.get(fields[0]).push({ group: fields[0], chord: fields[1], description: fields[2] });
                }
                const rows = [];
                for (const group of groups.values()) rows.push(...group);
                root.shortcuts = rows;
            }
            root.loaded = true;
        }
    }

    FontMetrics {
        id: keyMetrics
        font.family: AppearanceStyle.bodyFamily
        font.pixelSize: Design.fontLabel
        font.weight: Design.weightEmphasis
    }

    ListView {
        id: shortcutList
        anchors.fill: parent
        clip: true
        spacing: 4
        boundsBehavior: Flickable.StopAtBounds
        model: root.rows
        currentIndex: root.currentIndex

        delegate: Column {
            id: entry
            required property int index
            required property var modelData
            readonly property bool groupStart: !root.query && (index === 0 || root.rows[index - 1]?.group !== modelData.group)
            width: shortcutList.width - Design.spacingSm

            ShellText {
                visible: entry.groupStart && text.length > 0
                width: parent.width
                text: entry.modelData.group
                fontRole: "heading"
                font.pixelSize: Design.fontLabel
                font.weight: Design.weightEmphasis
                color: Colours.onSurfaceVariant
                leftPadding: Design.spacingMd
                topPadding: 5
                bottomPadding: 6
                elide: Text.ElideRight
            }

            Item {
                id: row
                width: parent.width
                readonly property var tokens: entry.modelData.chord.split("+")
                readonly property real chordWidth: tokens.reduce((total, token) => total + Math.ceil(keyMetrics.advanceWidth(token.trim())) + 16, -4)
                readonly property bool stacked: width - chordWidth < 210
                height: Math.max(40, row.stacked ? description.implicitHeight + keys.implicitHeight + 15 : Math.max(description.implicitHeight, keys.implicitHeight) + 12)
                Accessible.role: Accessible.Button
                Accessible.name: entry.modelData.description + ", " + entry.modelData.chord
                Accessible.description: "Copy shortcut"
                Accessible.onPressAction: {
                    root.currentIndex = entry.index;
                    root.activate();
                }

                RowSurface {
                    anchors.fill: parent
                    focused: root.currentIndex === entry.index
                    hovered: hit.containsMouse
                    pressed: hit.pressed
                }

                ShellText {
                    id: description
                    x: 10
                    y: row.stacked ? 6 : (row.height - height) / 2
                    width: Math.max(1, row.width - 20 - (row.stacked ? 0 : keys.width + 8))
                    text: entry.modelData.description
                    color: Colours.onSurface
                    wrapMode: Text.Wrap
                    font.pixelSize: 13
                }

                Flow {
                    id: keys
                    width: row.stacked ? Math.max(1, row.width - 20) : row.chordWidth
                    x: row.stacked ? 10 : row.width - width - 10
                    y: row.stacked ? description.y + description.height + 4 : (row.height - height) / 2
                    spacing: 4

                    Repeater {
                        model: row.tokens

                        Rectangle {
                            required property string modelData
                            width: Math.ceil(keyMetrics.advanceWidth(modelData.trim())) + 12
                            height: 23
                            radius: AppearanceStyle.controlRadius(5)
                            color: AppearanceStyle.pixel ? AppearanceStyle.questWell : Colours.surfaceContainerHighest
                            border.width: 1
                            border.color: AppearanceStyle.pixel ? AppearanceStyle.questSeam : Colours.outline

                            HomeBevel {
                                anchors.fill: parent
                                visible: AppearanceStyle.homeComputer
                                face: Colours.surfaceContainerHigh
                            }
                            ShellText {
                                id: keyText
                                anchors.centerIn: parent
                                text: modelData.trim()
                                color: Colours.onSurface
                                font.pixelSize: Design.fontLabel
                                font.weight: Design.weightEmphasis
                            }
                        }
                    }
                }

                MouseArea {
                    id: hit
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.currentIndex = entry.index;
                        root.activate();
                    }
                }
            }
        }
    }

    ShellText {
        anchors.centerIn: parent
        width: Math.max(1, parent.width - 24)
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        visible: root.count === 0
        text: !root.loaded ? "Loading shortcuts…" : root.loadFailed ? "Could not load shortcuts" : "No matching shortcuts"
        color: Colours.onSurfaceVariant
    }

    ThemedScrollBar { flickable: shortcutList }
}
