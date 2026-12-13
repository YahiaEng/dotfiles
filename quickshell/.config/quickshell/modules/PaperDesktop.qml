import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "dashboard"

PanelWindow {
    id: desk
    signal noteRequested(int index)
    readonly property int workspace: HomeComputer.active(screen)
    readonly property var notes: PaperNotes.forWorkspace(PaperNotes.key(screen, workspace))
    readonly property var pinned: notes.map((note, index) => ({note, index})).filter(item => item.note.pinned)
    readonly property var running: HomeComputer.windowsFor(workspace, screen)
    readonly property var tools: HomeComputer.pins(workspace)
    readonly property bool narrow: width < 770
    readonly property int inset: Math.round(Math.max(15, Math.min(82, width * 0.052)))
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "atlas-paper-desktop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    mask: Region {
        Region { item: noteMargin }
        Region { item: shortcutBand }
    }

    SystemClock { id: calendar; precision: SystemClock.Minutes }

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Colours.background, AppearanceStyle.ink ? 0.24 : 0.07)
    }

    PaperFrame {
        id: titleCard
        anchors { left: parent.left; leftMargin: desk.inset; verticalCenter: parent.verticalCenter }
        width: Math.min(590, desk.width - 2 * desk.inset,
            Math.max(245, desk.width * (desk.narrow ? 0.64 : 0.46)))
        height: titleText.implicitHeight + 2 * titleText.x
        folded: true
        paperclip: true

        Rectangle {
            x: desk.narrow ? 11 : 15
            y: 1
            height: parent.height - 2
            width: 1
            color: Qt.alpha(Colours.primary, 0.48)
        }
        Column {
            id: titleText
            x: desk.narrow ? 23 : 30
            y: x
            width: parent.width - 2 * x
            spacing: 6
            ShellText {
                width: parent.width
                text: Qt.formatDate(calendar.date, "dddd, d MMMM")
                fontRole: "readout"
                font.pixelSize: 14
                elide: Text.ElideRight
                color: Colours.primary
            }
            ShellText {
                width: parent.width
                text: HomeComputer.label(desk.workspace)
                fontRole: "heading"
                font.pixelSize: Math.round(Math.min(100, titleCard.width * 0.24, desk.height * 0.19))
                minimumPixelSize: 24
                fontSizeMode: Text.HorizontalFit
                elide: Text.ElideRight
                color: Colours.onSurface
            }
            Rectangle { width: parent.width; height: 1; color: Qt.alpha(Colours.outline, 0.68) }
        }
    }

    PaperFrame {
        x: noteMargin.x - 9
        y: noteMargin.y - 8
        width: noteMargin.width + 18
        height: noteMargin.height + 16
    }
    ColumnLayout {
        id: noteMargin
        anchors { right: parent.right; rightMargin: desk.inset; top: parent.top; topMargin: Math.round(Math.max(18, desk.height * .061)) }
        width: Math.round(Math.min(282, Math.max(desk.narrow ? 135 : 185, desk.width * .16)))
        spacing: 6
        Rectangle { Layout.fillWidth: true; height: 2; color: Colours.primary }
        RowLayout {
            Layout.fillWidth: true
            ShellText {
                Layout.fillWidth: true
                text: "Notes"
                color: Colours.onSurfaceVariant
                fontRole: "readout"
                font.pixelSize: 14
            }
            AtlasButton {
                text: "+"
                enabled: desk.workspace > 0 && desk.notes.length < 12
                Accessible.name: "New workspace note"
                onClicked: desk.noteRequested(desk.notes.length)
            }
        }
        ListView {
            id: noteIndex
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, Math.max(88, Math.round(desk.height * .27)))
            clip: true
            model: desk.notes
            boundsBehavior: Flickable.StopAtBounds
            delegate: AtlasButton {
                required property var modelData
                required property int index
                width: noteIndex.width
                height: 35
                text: (modelData.title.trim() || "Untitled note") + (modelData.pinned ? "  ·" : "")
                onClicked: desk.noteRequested(index)
            }
        }
        Flickable {
            id: pins
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(pinnedNotes.implicitHeight, desk.height * (desk.narrow ? .30 : .38))
            visible: desk.pinned.length > 0 && desk.height >= 370
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            contentHeight: pinnedNotes.implicitHeight
            Column {
                id: pinnedNotes
                width: pins.width
                spacing: 8
                Repeater {
                    model: desk.pinned
                    delegate: AtlasButton {
                        id: pinned
                        required property var modelData
                        width: pinnedNotes.width
                        height: implicitHeight
                        topPadding: 24
                        bottomPadding: 12
                        Accessible.name: "Open pinned note " + (modelData.note.title.trim() || "Untitled note")
                        onClicked: desk.noteRequested(modelData.index)
                        background: PaperFrame {
                            face: Colours.tertiaryContainer
                            folded: true
                            paperclip: true
                        }
                        contentItem: Column {
                            spacing: 4
                            ShellText {
                                width: parent.width
                                text: pinned.modelData.note.title.trim() || "Untitled note"
                                elide: Text.ElideRight
                                font.weight: Font.DemiBold
                                color: Colours.onSurface
                            }
                            ShellText {
                                width: parent.width
                                text: pinned.modelData.note.text
                                wrapMode: Text.Wrap
                                maximumLineCount: 4
                                elide: Text.ElideRight
                                fontRole: "heading"
                                font.pixelSize: 21
                                color: Colours.onSurface
                            }
                        }
                    }
                }
            }
        }
    }

    PaperFrame {
        x: shortcutBand.x - 9
        y: shortcutBand.y - 8
        width: shortcutBand.width + 18
        height: shortcutBand.height + 16
    }
    Column {
        id: shortcutBand
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: desk.inset; bottomMargin: Math.min(27, desk.inset) }
        spacing: 6
        Rectangle { width: parent.width; height: 2; color: Colours.primary }
        RowLayout {
            width: parent.width
            spacing: desk.narrow ? 12 : 34
            ColumnLayout {
                visible: desk.tools.length > 0
                Layout.preferredWidth: Math.min(370, shortcutBand.width * .46)
                ShellText { text: "Pinned tools"; fontRole: "readout"; color: Colours.onSurfaceVariant }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: desk.tools
                        delegate: AtlasButton {
                            required property var modelData
                            text: modelData.name
                            width: Math.min(implicitWidth, Math.min(144, parent.width))
                            onClicked: AppLaunch.launchDesktop(modelData.id + ".desktop")
                        }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                ShellText {
                    text: desk.running.length ? "Open windows" : "No open windows"
                    fontRole: "readout"
                    color: Colours.onSurfaceVariant
                }
                Flow {
                    Layout.fillWidth: true
                    spacing: 4
                    Repeater {
                        model: desk.running.slice(0, desk.narrow ? 3 : 6)
                        delegate: AtlasButton {
                            required property var modelData
                            text: modelData.entry?.name || modelData.appId || "Window"
                            width: Math.min(implicitWidth, Math.min(150, parent.width))
                            Accessible.name: modelData.title
                            onClicked: modelData.focus()
                        }
                    }
                }
            }
        }
    }
}
