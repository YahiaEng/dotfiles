import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: desktop
    color: "#141a1d"
    property date now: new Date()
    property bool busy: false
    property bool failed: false
    readonly property color ink: "#f1f2ed"
    readonly property color muted: "#bac4c1"
    readonly property color accent: config.Accent
    readonly property bool wide: width >= 840
    function login() {
        const session = available.choices[sessions.currentIndex];
        if (busy || !account.editText.trim() || !session) return;
        busy = true;
        failed = false;
        sddm.login(account.editText, password.text, session.sessionIndex);
    }
    Timer {
        interval: 1000; running: desktop.wide; repeat: true
        onTriggered: desktop.now = new Date()
    }
    Connections {
        target: sddm
        function onLoginFailed() {
            desktop.busy = false;
            desktop.failed = true;
            password.clear();
            password.forceActiveFocus();
        }
    }
    AtlasSessions { id: available }
    Image {
        id: landscape
        anchors { left: panel.right; right: parent.right; top: parent.top; bottom: parent.bottom }
        visible: desktop.wide
        source: config.Background
        fillMode: Image.PreserveAspectCrop
        clip: true
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.55; color: "transparent" }
                GradientStop { position: 1; color: "#bc10181c" }
            }
        }
        Column {
            anchors { right: parent.right; bottom: parent.bottom; margins: Math.min(64, desktop.height * 0.055) }
            Text {
                anchors.right: parent.right
                text: Qt.formatTime(desktop.now, "hh:mm")
                color: desktop.ink; font.family: "Noto Sans"; font.weight: Font.Light
                font.pixelSize: Math.min(104, desktop.height * 0.13)
            }
            Text {
                anchors.right: parent.right
                text: Qt.formatDate(desktop.now, "dddd, d MMMM")
                color: desktop.ink; font.pixelSize: 20
            }
        }
    }
    Rectangle {
        id: panel
        width: desktop.wide ? Math.max(360, Math.min(540, desktop.width * 0.35)) : desktop.width
        height: desktop.height
        color: "#151c1f"
        Flickable {
            anchors.fill: parent
            clip: true
            contentHeight: Math.max(height, body.implicitHeight + 54)
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: body
                width: Math.min(360, panel.width - 56)
                x: (panel.width - width) / 2
                y: Math.max(24, (parent.height - implicitHeight) / 2)
                spacing: 0
                RowLayout {
                    spacing: 10
                    Image { source: "avatar.png"; Layout.preferredWidth: 38; Layout.preferredHeight: 38; fillMode: Image.PreserveAspectFit }
                    Text { text: "Atlas Shell"; font.family: "Noto Sans"; font.pixelSize: 17; font.weight: Font.Medium; color: desktop.ink }
                }
                Text {
                    text: "Sign in"; color: desktop.ink
                    font.family: "Noto Serif"; font.pixelSize: 48
                    Layout.topMargin: 24; Layout.bottomMargin: 20
                }
                Label { font.family: "Noto Sans"; text: "Account"; color: desktop.muted; Layout.bottomMargin: 6 }
                AtlasChoice {
                    id: account
                    Layout.fillWidth: true; editable: true; accent: desktop.accent
                    model: userModel; textRole: "name"; currentIndex: userModel.lastIndex
                    Accessible.name: "Account"
                    Component.onCompleted: editText = userModel.lastUser || currentText
                }
                Label { font.family: "Noto Sans"; text: "Password"; color: desktop.muted; Layout.topMargin: 14; Layout.bottomMargin: 6 }
                TextField {
                    id: password
                    Layout.fillWidth: true; implicitHeight: 44
                    leftPadding: 14; font.family: "Noto Sans"; font.pixelSize: 16
                    color: desktop.ink; selectionColor: desktop.accent
                    background: Rectangle {
                        radius: 7; color: "#20282b"
                        border.color: password.activeFocus ? desktop.accent : "#475358"
                    }
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData
                    Accessible.name: "Password"
                    onAccepted: desktop.login()
                    Component.onCompleted: forceActiveFocus()
                }
                Label {
                    visible: desktop.failed || keyboard.capsLock
                    Layout.fillWidth: true; Layout.topMargin: 5
                    wrapMode: Text.Wrap
                    text: desktop.failed ? "Sign-in failed. Try your password again." : "Caps Lock is on"
                    color: desktop.failed ? "#ffbbb4" : desktop.muted
                    Accessible.role: Accessible.AlertMessage
                }
                Label { font.family: "Noto Sans"; text: "Desktop session"; color: desktop.muted; Layout.topMargin: 14; Layout.bottomMargin: 6 }
                AtlasChoice {
                    id: sessions
                    accent: desktop.accent; Layout.fillWidth: true
                    model: available.choices; textRole: "label"
                    currentIndex: available.preferredIndex
                    onActivated: index => available.selectedFile = available.choices[index].file
                    Accessible.name: "Desktop session"
                }
                AtlasChoice {
                    visible: keyboard.layouts.length > 1
                    accent: desktop.accent; Layout.fillWidth: true; Layout.topMargin: 10
                    model: keyboard.layouts; textRole: "longName"; currentIndex: keyboard.currentLayout
                    onActivated: index => keyboard.currentLayout = index
                    Accessible.name: "Keyboard layout"
                }
                AtlasButton {
                    Layout.fillWidth: true; Layout.topMargin: 20
                    accent: desktop.accent; primary: true
                    text: desktop.busy ? "Signing in…" : "Sign in"
                    enabled: !desktop.busy && sessions.currentIndex >= 0
                    onClicked: desktop.login()
                }
                RowLayout {
                    Layout.topMargin: 26; spacing: 8
                    AtlasButton { accent: desktop.accent; visible: sddm.canReboot; text: "Restart"; onClicked: sddm.reboot() }
                    AtlasButton { accent: desktop.accent; visible: sddm.canPowerOff; text: "Shut down"; onClicked: sddm.powerOff() }
                }
            }
        }
    }
}
