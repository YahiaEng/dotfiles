import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: desktop
    color: "#18242b"
    property date now: new Date()
    property bool busy: false
    property bool failed: false
    readonly property color ink: "#f4f4ef"
    readonly property color accent: config.Accent
    function login() {
        if (busy || !account.editText.trim() || sessions.currentIndex < 0)
            return;
        busy = true;
        failed = false;
        sddm.login(account.editText, password.text, sessions.currentIndex);
    }
    Timer {
        interval: 1000
        repeat: true
        running: true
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
    Image {
        anchors.fill: parent
        source: config.Background
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: "#c3142026"
            }
            GradientStop {
                position: 1
                color: "#40142026"
            }
        }
    }
    Column {
        visible: desktop.width >= 830
        anchors.left: parent.left
        anchors.leftMargin: desktop.width * 0.08
        anchors.verticalCenter: parent.verticalCenter
        Text {
            text: Qt.formatTime(desktop.now, "hh:mm")
            font.pixelSize: Math.max(58, desktop.height / 8)
            color: desktop.ink
        }
        Text {
            text: Qt.formatDate(desktop.now, "dddd, d MMMM")
            font.pixelSize: 22
            color: desktop.ink
        }
    }
    Rectangle {
        width: Math.min(416, parent.width - 28)
        height: Math.min(parent.height - 16, form.implicitHeight + 48)
        anchors.right: parent.right
        anchors.rightMargin: desktop.width >= 830 ? desktop.width * 0.08 : (desktop.width - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        radius: 22
        color: "#e318292f"
        border.color: "#52686c"
        Flickable {
            anchors.fill: parent
            anchors.margins: 23
            clip: true
            contentHeight: form.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: form
                width: parent.width
                spacing: 9
                RowLayout {
                    spacing: 16
                    Image {
                        source: "avatar.png"
                        Layout.preferredWidth: 62
                        Layout.preferredHeight: 62
                        sourceSize: Qt.size(124, 124)
                        fillMode: Image.PreserveAspectFit
                    }
                    Column {
                        spacing: 2
                        Text { text: "Atlas Shell"; color: desktop.accent; font.pixelSize: 15; font.weight: Font.DemiBold }
                        Text { text: "Sign in"; color: desktop.ink; font.pixelSize: 30 }
                    }
                }
                Label {
                    text: "Account"
                    color: desktop.ink
                }
                AtlasChoice {
                    accent: desktop.accent
                    id: account
                    editable: true
                    Layout.fillWidth: true
                    model: userModel
                    textRole: "name"
                    currentIndex: userModel.lastIndex
                    Accessible.name: "Account"
                    Component.onCompleted: editText = userModel.lastUser || currentText
                }
                Label {
                    text: "Password"
                    color: desktop.ink
                }
                TextField {
                    id: password
                    Layout.fillWidth: true
                    implicitHeight: 42
                    color: desktop.ink
                    selectionColor: desktop.accent
                    leftPadding: 12
                    background: Rectangle {
                        radius: 9
                        color: "#263a41"
                        border.color: password.activeFocus ? desktop.accent : "#667b81"
                    }
                    echoMode: TextInput.Password
                    inputMethodHints: Qt.ImhSensitiveData
                    Accessible.name: "Password"
                    onAccepted: desktop.login()
                    Component.onCompleted: forceActiveFocus()
                }
                Label {
                    color: desktop.failed ? "#ffc1bb" : desktop.ink
                    Layout.fillWidth: true
                    Layout.preferredHeight: implicitHeight
                    text: desktop.failed ? "Sign-in failed. Try your password again." : keyboard.capsLock ? "Caps Lock is on" : " "
                    Accessible.role: Accessible.AlertMessage
                }
                Label {
                    text: "Desktop session"
                    color: desktop.ink
                }
                AtlasChoice {
                    accent: desktop.accent
                    id: sessions
                    model: sessionModel
                    textRole: "name"
                    currentIndex: sessionModel.lastIndex
                    Layout.fillWidth: true
                    Accessible.name: "Desktop session"
                }
                AtlasChoice {
                    accent: desktop.accent
                    visible: keyboard.layouts.length > 1
                    Layout.fillWidth: true
                    model: keyboard.layouts
                    textRole: "longName"
                    currentIndex: keyboard.currentLayout
                    onActivated: index => keyboard.currentLayout = index
                    Accessible.name: "Keyboard layout"
                }
                Button {
                    id: submit
                    implicitHeight: 43
                    contentItem: Text {
                        text: submit.text
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: desktop.accent.hslLightness > 0.55 ? "#18242b" : "#ffffff"
                    }
                    background: Rectangle {
                        radius: 9
                        color: submit.down ? Qt.darker(desktop.accent, 1.18) : desktop.accent
                        border.width: submit.visualFocus ? 2 : 0
                        border.color: desktop.ink
                    }
                    text: desktop.busy ? "Signing in…" : "Sign in"
                    Layout.fillWidth: true
                    enabled: !desktop.busy
                    onClicked: desktop.login()
                }
                RowLayout {
                    Button {
                        visible: sddm.canReboot
                        text: "Restart"
                        onClicked: sddm.reboot()
                    }
                    Button {
                        visible: sddm.canPowerOff
                        text: "Shut down"
                        onClicked: sddm.powerOff()
                    }
                }
            }
        }
    }
}
