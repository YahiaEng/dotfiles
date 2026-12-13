import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "dashboard"

PanelWindow {
    id: editor
    required property int workspace
    required property int noteIndex
    property Item paperButton: null
    property bool fromMargin: false
    signal dismissRequested()
    property bool loaded: false
    property bool pinned: false
    readonly property string workspaceKey: PaperNotes.key(screen, workspace)
    readonly property bool existing: noteIndex < PaperNotes.forWorkspace(workspaceKey).length
    color: "transparent"
    anchors { left: true; right: true; bottom: true; top: true }
    exclusiveZone: 0
    exclusionMode: paperButton ? ExclusionMode.Normal : ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "atlas-paper-note"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function save() {
        if (loaded) PaperNotes.save(workspaceKey, noteIndex, titleField.text, body.text, pinned);
    }
    function close() {
        if (sheet.closing) return;
        save();
        InterfaceSounds.play("dismiss");
        sheet.dismiss();
    }
    Component.onCompleted: {
        const note = PaperNotes.forWorkspace(workspaceKey)[noteIndex];
        titleField.text = note?.title || "";
        body.text = note?.text || "";
        pinned = note?.pinned || false;
        loaded = true;
        if (note) body.forceActiveFocus();
        else titleField.forceActiveFocus();
        InterfaceSounds.play("launch");
    }

    MouseArea { anchors.fill: parent; onClicked: editor.close() }
    PaperScroll {
        id: sheet
        x: editor.paperButton ? AppearanceStyle.paperPanelLeft(editor.paperButton, width, parent.width)
            : (parent.width - width) / 2
        y: editor.paperButton ? 0 : (parent.height - height) / 2
        width: Math.min(680, Math.max(1, editor.width - 32))
        height: Math.min(440, Math.max(1, editor.height - 32))
        managed: true
        edge: editor.fromMargin ? Qt.RightEdge : Qt.TopEdge
        onDismissed: editor.dismissRequested()
        PaperFrame { anchors.fill: parent }
        MouseArea { anchors.fill: parent }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            Keys.onEscapePressed: editor.close()
            PaperTitle {
                Layout.fillWidth: true
                title: "Workspace note"
                onCloseRequested: editor.close()
            }
            ShellText { text: "Title"; color: Colours.onSurfaceVariant }
            AtlasTextField {
                id: titleField
                Layout.fillWidth: true
                maximumLength: 64
                placeholderText: "Untitled note"
                Accessible.name: "Note title"
                palette: AtlasPalette {}
                background: PaperFrame { face: Colours.background; edge: titleField.activeFocus ? Colours.primary : Colours.outline }
                onTextEdited: editor.save()
            }
            ShellText { text: "Note"; color: Colours.onSurfaceVariant }
            ScrollView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                TextArea {
                    id: body
                    Accessible.name: "Note"
                    font.family: AppearanceStyle.headingFamily
                    font.pixelSize: 25
                    leftPadding: 31
                    rightPadding: 14
                    wrapMode: TextEdit.Wrap
                    palette: AtlasPalette {}
                    background: PaperFrame {
                        id: writingPaper
                        face: Colours.background
                        edge: body.activeFocus ? Colours.primary : Colours.outline
                        FontMetrics { id: ruling; font: body.font }
                        Repeater {
                            model: Math.max(0, Math.floor((writingPaper.height - body.topPadding) / ruling.lineSpacing))
                            Rectangle {
                                required property int index
                                x: 1
                                y: Math.round(body.topPadding + (index + 1) * ruling.lineSpacing)
                                width: writingPaper.width - 2
                                height: 1
                                color: Qt.alpha(Colours.outline, 0.34)
                            }
                        }
                        Rectangle {
                            x: 19
                            y: 1
                            height: parent.height - 2
                            width: 1
                            color: Qt.alpha(Colours.primary, 0.57)
                        }
                        Repeater {
                            model: Math.floor(writingPaper.height / 58)
                            Rectangle {
                                required property int index
                                x: 6
                                y: 22 + index * 58
                                width: 6
                                height: width
                                radius: width / 2
                                border.width: 1
                                border.color: Qt.alpha(Colours.outline, 0.54)
                                color: Qt.darker(writingPaper.face, AppearanceStyle.ink ? 1.30 : 1.15)
                            }
                        }
                    }
                    onTextChanged: {
                        if (length > 660) remove(660, length);
                        else editor.save();
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                AtlasButton {
                    text: editor.pinned ? "Pinned to workspace" : "Pin to workspace"
                    checkable: true
                    checked: editor.pinned
                    activationSound: editor.pinned ? "off" : "place"
                    onClicked: {
                        editor.pinned = checked;
                        editor.save();
                    }
                }
                Item { Layout.fillWidth: true }
                AtlasButton {
                    visible: editor.existing
                    text: "Delete note"
                    activationSound: "dismiss"
                    onClicked: {
                        PaperNotes.remove(editor.workspaceKey, editor.noteIndex);
                            editor.loaded = false;
                            sheet.dismiss();
                    }
                }
                AtlasButton { text: "Done"; activationSound: ""; onClicked: editor.close() }
            }
        }
    }
}
