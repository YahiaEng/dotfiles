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
        width: Math.min(386, parent.width - 28)
        height: Math.min(parent.height - 16, form.implicitHeight + 48)
        anchors.right: parent.right
        anchors.rightMargin: desktop.width >= 830 ? desktop.width * 0.08 : (desktop.width - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        radius: 22
        color: "#f0202d34"
        border.color: "#52686c"
        Flickable {
            anchors.fill: parent
            anchors.margins: 18
            clip: true
            contentHeight: form.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ColumnLayout {
                id: form
                width: parent.width
                spacing: 9
                Text {
                    text: "Atlas Shell"
                    color: desktop.accent
                    font.pixelSize: 17
                }
                Text {
                    text: "Sign in"
                    color: desktop.ink
                    font.pixelSize: 32
                }
                Label {
                    text: "Account"
                    color: desktop.ink
                }
                ComboBox {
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
                ComboBox {
                    id: sessions
                    model: sessionModel
                    textRole: "name"
                    currentIndex: sessionModel.lastIndex
                    Layout.fillWidth: true
                    Accessible.name: "Desktop session"
                }
                ComboBox {
                    visible: keyboard.layouts.length > 1
                    Layout.fillWidth: true
                    model: keyboard.layouts
                    textRole: "longName"
                    currentIndex: keyboard.currentLayout
                    onActivated: index => keyboard.currentLayout = index
                    Accessible.name: "Keyboard layout"
                }
                Button {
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
