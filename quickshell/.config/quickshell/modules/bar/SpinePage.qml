import QtQuick
import QtQuick.Controls
import Quickshell
import "../"
import "../dashboard"
import "../notifications"
import "../packages"

// Only the current page and the outgoing page exist during a transition.
Flickable {
    id: view
    readonly property color mutedInk: rail.folio ? Qt.alpha(rail.ink, 0.78) : BarRoles.capsuleFg
    readonly property color onAccent: rail.folio ? rail.paper : rail.consoleBar ? BarRoles.onAlternateAccent : BarRoles.onAccent
    readonly property color accent: rail.selectionInk
    required property var rail
    required property string section
    readonly property var host: rail.host
    readonly property var audio: host.audioBackend
    readonly property var media: host.mediaBackend
    readonly property var stats: host.systemResources
    readonly property var wifi: host.wifiBackend
    readonly property var bt: host.bluetoothBackend
    readonly property bool windowsWifi: WindowsConnectivity.enabled && !wifi?.wifiDevice
    readonly property bool windowsBt: WindowsConnectivity.enabled && !bt?.adapterPresent
    readonly property var network: windowsWifi ? WindowsConnectivity.wifi : wifi?.currentNetwork
    readonly property string networkLabel: network?.name || (windowsWifi
        ? (network?.state === "off" ? "Off in Windows" : "Managed by Windows")
        : wifi?.wifiEnabled ? "Not connected" : "Off")
    readonly property var devices: windowsBt ? WindowsConnectivity.bluetooth?.devices ?? []
        : (bt?.connectedDevices ?? []).concat(bt?.pairedDevices ?? [])
    readonly property int preferredWidth: ({
        workspaces:rail.spine ? 402 : rail.cove ? 303 : 340, launcher:345, battery:292, audio:376, media:356, tray:296,
        bluetooth:348, notifications:370, wifi:346, clock:328, ethernet:326
    })[section] ?? 362
    readonly property int padding: width < 310 ? 12 : 21
    implicitHeight: body.height + 38
    contentHeight: implicitHeight
    contentWidth: width
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

    function more(name) {
        if ((name === "wifi" && windowsWifi) || (name === "bluetooth" && windowsBt)) {
            PopoutController.close();
            WindowsConnectivity.openSettings(name);
        } else PopoutController.requestPanel(name);
    }
    function clockText(sec) {
        return Math.floor(sec/60) + ":" + String(sec%60).padStart(2,"0");
    }
    Component.onCompleted: {
        if (["controls","wifi","bluetooth"].includes(section) && (windowsWifi || windowsBt))
            WindowsConnectivity.refresh();
    }
    Column {
        id: body
        width: view.width-2*view.padding
        x: view.padding; y: 18
        spacing: 12
        Item {
            visible: !["launcher","clock","media"].includes(view.section)
            width: parent.width; height: 32
            LabelText {
                width: parent.width - topAction.width - 6
                anchors.verticalCenter: parent.verticalCenter
                text: view.rail.titles[view.section] ?? ""
                font { pixelSize: view.rail.folio ? 24 : 20; weight: Font.DemiBold; capitalization: view.rail.consoleBar ? Font.AllUppercase : Font.MixedCase }
            }
            Row {
                id: topAction
                anchors.right: parent.right
                Tool {
                    visible: view.section === "notifications" && NotifServer.history.length
                    glyph: "clear_all"; label: "Clear all notifications"
                    onClicked: NotifServer.clearAll()
                }
                Tool {
                    visible: view.section === "controls" && view.rail.supports("updates")
                    glyph: "system_update_alt"; label: "Updates"
                    onClicked: view.rail.action("updates")
                }
                Tool {
                    visible: view.section === "controls" && view.rail.supports("settings")
                    glyph: "settings"; label: "Settings"
                    onClicked: view.rail.action("settings")
                }
                Tool {
                    visible: view.section === "controls" && view.rail.supports("power")
                    glyph: "power_settings_new"; label: "Power"
                    onClicked: view.rail.action("power")
                }
                Caption {
                    visible: view.section === "workspaces" ? view.rail.spine || Quickshell.screens.length > 1 : ["battery","resources"].includes(view.section)
                    width: visible ? Math.min(115,implicitWidth) : 0
                    height: 32
                    text: view.section === "battery" ? (BarBattery.plugged ? "AC power" : "Unplugged")
                        : view.section === "workspaces" ? view.host.screen.name : "Live"
                }
            }
        }
        Loader {
            width: parent.width
            sourceComponent: ({
                battery: batteryPage, workspaces: view.rail.spine ? spacesPage : directoryPage, launcher: appsPage,
                controls: systemPage, notifications: inboxPage, clock: calendarPage,
                audio: audioPage, media: mediaPage, bluetooth: bluetoothPage, wifi: wifiPage,
                resources: resourcesPage, updates: updatesPage, ethernet: ethernetPage, tray: trayPage
            })[view.section] ?? null
        }
    }

    component LabelText: ShellText {
        font.family: view.rail.folio ? "IBM Plex Serif" : view.rail.consoleBar
            ? "JetBrainsMono Nerd Font Mono" : AppearanceStyle.familyFor(fontRole)
        width: parent.width
        textFormat: Text.PlainText
        color: view.rail.ink
        font.pixelSize: 15
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    component Caption: LabelText {
        color: view.mutedInk
        font.pixelSize: 13
    }
    component Tool: AbstractButton {
        id: tool
        property string glyph
        property string label
        property bool picked: false
        width: 34; height: 34
        Accessible.name: label
        hoverEnabled: true
        opacity: enabled ? 1 : 0.45
        background: Rectangle {
            radius: height/2
            color: tool.picked ? view.accent : Qt.alpha(view.rail.ink,tool.hovered ? 0.12 : 0)
        }
        contentItem: ShellText {
            symbol: tool.glyph
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: tool.picked ? view.onAccent : view.rail.ink
            font.pixelSize: 20
        }
        ThemedToolTip { visible: tool.hovered; text: tool.label }
    }
    component Entry: AbstractButton {
        id: entry
        property string glyph: ""
        property string detail: ""
        property string trailing: ""
        property bool selected: false
        property bool filled: false
        property url artwork
        width: parent.width; height: detail ? 56 : 42
        hoverEnabled: true
        Accessible.name: text + (detail ? ", " + detail : "") + " " + trailing
        background: Rectangle {
            radius: view.rail.folio ? 0 : view.rail.consoleBar ? 4 : view.rail.cove ? 22 : 11
            Rectangle {
                visible: view.rail.folio
                width: parent.width; height: 1; y: parent.height - 1
                color: Qt.alpha(view.rail.ink,0.22)
            }
            color: entry.selected ? Qt.alpha(view.accent,0.14)
                : Qt.alpha(view.rail.ink,entry.hovered ? 0.12 : entry.filled && !view.rail.folio ? 0.065 : 0)
        }
        contentItem: Item {
            Rectangle {
                id: logo
                anchors.left: parent.left; anchors.leftMargin: 7
                anchors.verticalCenter: parent.verticalCenter
                visible: !!entry.glyph
                width: 32; height: 32; radius: view.rail.spine ? 10 : view.rail.folio || view.rail.consoleBar ? 3 : 16
                color: Qt.alpha(view.rail.ink,0.07)
                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: 22; height: 22
                    sourceSize: Qt.size(32,32)
                    source: entry.artwork
                    asynchronous: true
                }
                ShellText {
                    visible: icon.status !== Image.Ready
                    anchors.centerIn: parent
                    symbol: entry.glyph; font.pixelSize: 19; color: view.accent
                }
            }
            Column {
                anchors.left: parent.left; anchors.leftMargin: logo.visible ? 49 : 8
                anchors.right: end.left; anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                LabelText { text: entry.text; font.weight: Font.Medium }
                Caption { visible: !!entry.detail; text: entry.detail }
            }
            Caption {
                id: end
                anchors.right: parent.right; anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth,parent.width*0.36)
                text: entry.trailing; color: view.accent
            }
        }
    }
    component Link: Entry {
        filled: true
        trailing: "→"
    }
    component Meter: Rectangle {
        id: meter
        property real value: 0
        property color tint: view.accent
        radius: 4; width: parent.width; height: 6
        color: Qt.alpha(view.rail.ink,0.15)
        Rectangle {
            width: parent.width * Math.min(1,Math.max(0,meter.value))
            height: parent.height; radius: 4; color: meter.tint
        }
    }
    component Level: Item {
        id: level
        property bool input: false
        readonly property bool muted: input ? !!view.audio?.inputMuted : !!view.audio?.masterMuted
        width: parent.width; height: 38
        enabled: input ? !!view.audio?.inputsPresent : !!view.audio?.outputsPresent
        Tool {
            anchors.verticalCenter: parent.verticalCenter
            label: (level.muted ? "Unmute " : "Mute ") + (level.input ? "microphone" : "output")
            glyph: level.input ? (level.muted ? "mic_off" : "mic") : level.muted ? "volume_off" : "volume_up"
            onClicked: level.input ? view.audio.setInputMuted(!level.muted) : view.audio.setMasterMuted(!level.muted)
        }
        Slider {
            id: slider
            anchors.verticalCenter: parent.verticalCenter
            x: 41; width: parent.width - 94
            Accessible.name: level.input ? "Microphone volume" : "Output volume"
            value: (level.input ? view.audio?.inputVolume : view.audio?.masterVolume) ?? 0
            onMoved: level.input ? view.audio.setInputVolume(value) : view.audio.setMasterVolume(value)
            background: Meter {
                width: slider.availableWidth; x: slider.leftPadding; y: (slider.height-height)/2
                value: slider.position; tint: level.muted ? BarRoles.outlineColour : view.accent
            }
            handle: Rectangle {
                x: slider.leftPadding+slider.visualPosition*(slider.availableWidth-width)
                y: (slider.height-height)/2
                width: 9; height: 20; radius: 5; color: view.rail.ink
                border.width: 2; border.color: view.rail.paper
            }
        }
        LabelText {
            width: 48; height: parent.height; anchors.right: parent.right
            text: Math.round(slider.value*100) + "%"; horizontalAlignment: Text.AlignRight
        }
    }
    Component {
        id: batteryPage
        BatteryDetails { ink: view.rail.ink; caption: view.mutedInk; paper: view.rail.paper }
    }
    Component {
        id: appsPage
        Column {
            spacing: 5
            readonly property var matches: DesktopEntries.applications.values.filter(a=>!a.noDisplay
                && a.name.toLowerCase().includes(search.text.trim().toLowerCase())).sort((a,b)=>a.name.localeCompare(b.name))
            TextField {
                id: search
                width: parent.width; height: 42; leftPadding: 13
                placeholderText: "Find an application"
                placeholderTextColor: view.mutedInk
                color: view.rail.ink
                selectionColor: view.accent
                selectedTextColor: view.onAccent
                font.pixelSize: 15
                background: Rectangle { radius: 12; color: view.rail.folio ? Qt.alpha(view.rail.ink, 0.10) : BarRoles.raised }
                onAccepted: if (apps.count) apps.itemAt(0).click()
            }
            Caption { visible: !apps.count; text: "No matching applications"; height: 46 }
            Repeater {
                id: apps
                model: parent.matches.slice(0,8)
                delegate: Entry {
                    required property var modelData
                    glyph: "apps"
                    artwork: modelData.icon && (modelData.icon.includes("/") || Quickshell.hasThemeIcon(modelData.icon))
                        ? Quickshell.iconPath(modelData.icon,"") : ""
                    text: modelData.name
                    onClicked: {
                        AppLaunch.launchDesktop(modelData.id + ".desktop");
                        PopoutController.closeNow();
                    }
                }
            }
            Link { text: "All applications"; onClicked: view.rail.action("launcher") }
        }
    }
    Component {
        id: directoryPage
        Column {
            spacing: 3
            Repeater {
                model: view.rail.numbers.concat([Compositor.aiWorkspaceNumber])
                delegate: Entry {
                    required property int modelData
                    readonly property var ws: view.rail.space(modelData)
                    readonly property int count: view.rail.windows(ws).length
                    readonly property bool ai: modelData === Compositor.aiWorkspaceNumber
                    selected: modelData === view.rail.active
                    glyph: ai ? Compositor.aiWorkspaceGlyph : view.rail.app(ws).icon
                    text: ai ? "AI" : modelData + "    " + view.rail.app(ws).name
                    trailing: view.rail.remote(ws) || (selected ? "Here" : count ? count + (count===1 ? " window" : " windows") : "")
                    opacity: ai || selected || count || trailing ? 1 : 0.62
                    onClicked: view.rail.activate(modelData)
                }
            }
            Link { text: "Open overview"; onClicked: view.rail.action("overview") }
        }
    }
    Component {
        id: spacesPage
        Column {
            spacing: 12
            Repeater {
                model: [view.host.screen.name].concat(Quickshell.screens.map(s=>s.name).filter(n=>n!==view.host.screen.name))
                delegate: Column {
                    id: group
                    required property string modelData
                    readonly property var numbers: view.rail.numbers.concat([Compositor.aiWorkspaceNumber])
                        .filter(n=>(view.rail.remote(view.rail.space(n)) || view.host.screen.name) === modelData)
                    visible: numbers.length > 0
                    width: parent.width; spacing: 6
                    Caption { text: group.modelData; visible: Quickshell.screens.length > 1 }
                    Grid {
                        id: map
                        width: parent.width
                        spacing: 6; columns: Math.max(2,Math.min(4,Math.floor(width/78)))
                        Repeater {
                            model: group.numbers
                            delegate: AbstractButton {
                                id: tile
                                required property int modelData
                                readonly property var ws: view.rail.space(modelData)
                                readonly property bool ai: modelData === Compositor.aiWorkspaceNumber
                                readonly property bool current: view.rail.active === modelData
                                width: Math.floor((map.width+6)/map.columns)-6; height: 73
                                hoverEnabled: true
                                Accessible.name: title.text
                                onClicked: view.rail.activate(modelData)
                                background: Rectangle {
                                    radius: 10; height: 47
                                    border.width: tile.current ? 2 : 1
                                    border.color: tile.current ? BarRoles.accent : Qt.alpha(BarRoles.ink,0.13)
                                    color: Qt.alpha(BarRoles.ink,tile.hovered ? 0.15 : 0.06)
                                    Row {
                                        anchors.fill: parent; anchors.margins: 5; spacing: 3
                                        Repeater {
                                            model: Math.min(3,view.rail.windows(tile.ws).length)
                                            Rectangle {
                                                width: (parent.width-3*(parent.children.length-2))/(parent.children.length-1)
                                                height: parent.height; radius: 4
                                                color: Qt.alpha(BarRoles.ink,0.11)
                                            }
                                        }
                                    }
                                    ShellText {
                                        anchors.centerIn: parent
                                        symbol: tile.ai ? Compositor.aiWorkspaceGlyph : view.rail.app(tile.ws).icon
                                        color: tile.current ? BarRoles.accent : BarRoles.ink
                                        font.pixelSize: 19
                                    }
                                }
                                contentItem: LabelText {
                                    id: title
                                    verticalAlignment: Text.AlignBottom; horizontalAlignment: Text.AlignHCenter
                                    text: tile.ai ? "AI" : tile.modelData+" · "+view.rail.app(tile.ws).name
                                    font.pixelSize: 13
                                }
                            }
                        }
                    }
                }
            }
            Link { text: "Open overview"; onClicked: view.rail.action("overview") }
        }
    }
    Component {
        id: inboxPage
        Column {
            spacing: 6
            Caption { visible: !NotifServer.history.length; text: "All caught up"; height: 44 }
            Repeater {
                model: NotifServer.history.slice(0,5)
                delegate: Item {
                    required property var modelData
                    width: parent.width; height: 58
                    Entry {
                        width: parent.width-34; glyph: "notifications"
                        text: parent.modelData.appName; detail: parent.modelData.summary
                        onClicked: view.rail.action("notifications")
                    }
                    Tool {
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        glyph: "close"; label: "Dismiss notification"
                        onClicked: NotifServer.clearOne(parent.modelData.key)
                    }
                }
            }
            Entry {
                text: "Do not disturb"; glyph: "do_not_disturb_on"; selected: NotifServer.dnd
                trailing: selected ? "On" : "Off"
                onClicked: NotifServer.toggleDnd()
            }
            Link { text: "Open inbox"; onClicked: view.rail.action("notifications") }
        }
    }
    Component {
        id: audioPage
        Column {
            spacing: 5
            LabelText {
                font.pixelSize: 35
                text: view.audio?.masterMuted ? "Muted" : Math.round((view.audio?.masterVolume ?? 0)*100) + "%"
            }
            Caption { text: view.audio?.defaultSink ? view.audio.deviceLabel(view.audio.defaultSink) : "No audio output" }
            Level {}
            Caption { text: "Output"; height: 27 }
            Repeater {
                model: view.audio?.sinks ?? []
                delegate: Entry {
                    required property var modelData
                    text: view.audio.deviceLabel(modelData)
                    glyph: "speaker"; selected: modelData === view.audio.defaultSink
                    trailing: selected ? "✓" : ""
                    onClicked: view.audio.setDefaultSink(modelData)
                }
            }
            Caption { text: "Microphone"; visible: !!view.audio?.inputsPresent; height: 27 }
            Level { input: true; visible: !!view.audio?.inputsPresent }
            Link { text: "Audio settings"; onClicked: view.more("audio") }
        }
    }
    Component {
        id: mediaPage
        Column {
            spacing: 10
            Item {
                width: parent.width; height: 82
                Rectangle {
                    id: cover
                    width: Math.min(82,parent.width/3); height: width; radius: 13
                    color: BarRoles.accentContainer
                    anchors.verticalCenter: parent.verticalCenter
                    ShellText {
                        anchors.centerIn: parent
                        symbol: "music_note"; color: BarRoles.onAccentContainer; font.pixelSize: 32
                    }
                    Image {
                        anchors.fill: parent; fillMode: Image.PreserveAspectCrop
                        asynchronous: true; sourceSize: Qt.size(128,128)
                        source: view.media?.artPath ? "file://"+view.media.artPath : ""
                    }
                }
                Column {
                    x: cover.width+13; width: parent.width-x
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Caption { text: view.media?.playing ? "Now playing" : "Media" }
                    LabelText {
                        font.pixelSize: 19; font.weight: Font.DemiBold
                        text: view.media?.displayTitle || "Nothing playing"
                    }
                    Caption { text: view.media?.displayArtist || "" }
                }
            }
            Row {
                width: parent.width; height: 36; spacing: 3
                Loader {
                    active: !!view.media?.playing && view.visible
                    sourceComponent: QtObject {
                        Component.onCompleted: CavaService.claim()
                        Component.onDestruction: CavaService.release()
                    }
                }
                Repeater {
                    model: 42
                    Rectangle {
                        required property int index
                        anchors.verticalCenter: parent.verticalCenter
                        width: (parent.width-41*3)/42; radius: 2
                        height: 4 + (view.media?.playing && CavaService.streaming
                            ? Math.min(32,32*(CavaService.bars[Math.floor(index*CavaService.barCount/42)] ?? 0)) : 0)
                        color: view.accent
                        opacity: index/42 <= (view.media?.positionSeconds ?? 0)/Math.max(1,view.media?.lengthSeconds ?? 0) ? 1 : 0.32
                    }
                }
            }
            Item {
                width: parent.width; height: 19; visible: !!view.media?.hasPlayer
                Caption { text: view.clockText(view.media?.positionSeconds ?? 0) }
                Caption { text: view.clockText(view.media?.lengthSeconds ?? 0); horizontalAlignment: Text.AlignRight }
            }
            Item {
                width: parent.width; height: 46
                Row {
                    anchors.centerIn: parent; spacing: 8
                    Tool {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: "skip_previous"; label: "Previous"; enabled: !!view.media?.canGoPrevious
                        onClicked: view.media.previousTrack()
                    }
                    Tool {
                        width: 46; height: 46; picked: true
                        glyph: view.media?.playing ? "pause" : "play_arrow"
                        label: view.media?.playing ? "Pause" : "Play"; enabled: !!view.media?.canTogglePlaying
                        onClicked: view.media.playPause()
                    }
                    Tool {
                        anchors.verticalCenter: parent.verticalCenter
                        glyph: "skip_next"; label: "Next"; enabled: !!view.media?.canGoNext
                        onClicked: view.media.nextTrack()
                    }
                }
                Tool {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: view.rail.supports("audio")
                    glyph: "volume_up"; label: "Audio"; onClicked: view.rail.action("audio")
                }
                Tool {
                    anchors.verticalCenter: parent.verticalCenter; anchors.right: parent.right
                    glyph: "queue_music"; label: "Media dashboard"; onClicked: PopoutController.requestDashboard(1)
                }
            }
        }
    }
    Component {
        id: wifiPage
        Column {
            spacing: 8
            Entry {
                text: view.networkLabel; filled: true; glyph: "wifi"
                detail: view.windowsWifi ? "Windows Wi-Fi" : view.wifi?.currentNetwork ? "Connected" : "Wi-Fi"
                trailing: view.network?.signalStrength >= 0 ? Math.round(view.network.signalStrength*100)+"%" : ""
                onClicked: view.more("wifi")
            }
            Entry {
                visible: !view.windowsWifi && !!view.wifi?.wifiHardwareEnabled
                text: "Wi-Fi"; trailing: view.wifi?.wifiEnabled ? "On" : "Off"
                onClicked: view.wifi.setWifiEnabled(!view.wifi.wifiEnabled)
            }
            Repeater {
                model: !view.windowsWifi && view.wifi?.wifiEnabled ? view.wifi.savedNetworks.slice(0,6) : []
                delegate: Entry {
                    required property var modelData
                    text: modelData.name; glyph: "wifi"
                    trailing: "Connect"; onClicked: view.wifi.connect(modelData,"")
                }
            }
            Entry {
                visible: view.rail.supports("ethernet")
                text: "Ethernet"; trailing: view.rail.wired?.name || "Disconnected"; glyph: "lan"
                onClicked: view.rail.action("ethernet")
            }
            Link { text: view.windowsWifi ? "Windows Wi-Fi settings" : "Wi-Fi settings"; onClicked: view.more("wifi") }
        }
    }
    Component {
        id: bluetoothPage
        Column {
            spacing: 6
            Entry {
                visible: !view.windowsBt && !!view.bt?.adapterPresent
                enabled: !view.bt?.adapterBlocked
                text: "Bluetooth"; glyph: "bluetooth"
                trailing: view.bt?.adapterEnabled ? "On" : "Off"
                onClicked: view.bt.setAdapterEnabled(!view.bt.adapterEnabled)
            }
            Caption {
                visible: view.windowsBt || !view.devices.length
                text: view.windowsBt ? (WindowsConnectivity.bluetooth?.state === "off" ? "Off in Windows" : "Managed by Windows")
                    : "No paired devices"
            }
            Repeater {
                model: view.devices
                delegate: Column {
                    id: device
                    required property var modelData
                    readonly property bool connected: !!modelData.connected
                    readonly property bool hasLevel: !view.windowsBt && modelData.batteryAvailable === true
                    width: parent.width
                    Entry {
                        text: device.modelData.deviceName || device.modelData.name || "Device"
                        glyph: device.connected ? "bluetooth_connected" : "bluetooth"
                        filled: device.connected
                        detail: device.connected ? "Connected" : "Paired"
                        trailing: device.hasLevel ? Math.round(device.modelData.battery)+"%"
                            : view.windowsBt ? "" : view.bt.contextualVerb(device.modelData)
                        onClicked: view.windowsBt ? view.more("bluetooth") : view.bt.pressDevice(device.modelData)
                    }
                    Meter { visible: device.hasLevel; value: device.hasLevel ? device.modelData.battery/100 : 0 }
                }
            }
            Entry {
                visible: view.rail.supports("audio"); glyph: "volume_up"; text: "Audio output"
                onClicked: view.rail.action("audio")
            }
            Link {
                text: view.windowsBt ? "Windows Bluetooth settings" : "Bluetooth settings"
                onClicked: view.more("bluetooth")
            }
        }
    }
    Component {
        id: ethernetPage
        Column {
            spacing: 8
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Repeater {
                    model: ["computer","east","router","east","public"]
                    ShellText {
                        required property string modelData
                        symbol: modelData; font.pixelSize: 26
                        color: view.rail.wired ? view.accent : BarRoles.outlineColour
                    }
                }
            }
            Entry { text: "Interface"; trailing: view.rail.wired?.name || "No link"; enabled: false }
            Entry {
                visible: view.rail.wired?.linkSpeed > 0
                text: "Link speed"; trailing: (view.rail.wired?.linkSpeed ?? 0)+" Mb/s"; enabled: false
            }
            Caption { visible: !!view.rail.wired; text: view.rail.wired?.address ?? "" }
            Link { text: "Wi-Fi"; visible: view.rail.supports("wifi"); onClicked: view.rail.action("wifi") }
        }
    }
    Component {
        id: trayPage
        Column {
            spacing: 4
            Caption { visible: view.rail.trayItems.length === 0; text: "No tray applications"; height: 36 }
            Repeater {
                model: view.rail.trayItems
                delegate: Entry {
                    id: trayRow
                    required property var modelData
                    text: modelData.title || modelData.tooltipTitle || modelData.id
                    glyph: "apps"; artwork: modelData.icon || ""
                    trailing: modelData.hasMenu ? "›" : ""
                    onClicked: modelData.onlyMenu ? view.rail.trayMenu(modelData) : modelData.activate()
                    TapHandler {
                        acceptedButtons: Qt.RightButton | Qt.MiddleButton
                        onTapped: (event,button) => {
                            if (button === Qt.MiddleButton) trayRow.modelData.secondaryActivate();
                            else view.rail.trayMenu(trayRow.modelData);
                        }
                    }
                }
            }
            Link { text: "System controls"; onClicked: view.rail.action("controls") }
        }
    }
    Component {
        id: updatesPage
        Column {
            spacing: 5
            Entry {
                glyph: "deployed_code_update"; filled: true
                text: !PackagesBackend.updatesProbed ? "Check for updates" : PackagesBackend.allUpdates.length
                    ? PackagesBackend.allUpdates.length+" updates available" : "Up to date"
                trailing: "Refresh"
                onClicked: PackagesBackend.refreshUpdates()
            }
            Repeater {
                model: PackagesBackend.allUpdates.slice(0,6)
                delegate: Entry {
                    required property var modelData
                    text: modelData.name; trailing: modelData.to; enabled: false
                }
            }
            Link { text: "Review updates"; onClicked: PackagesBackend.openWorkbench("","updates") }
        }
    }
    component Graph: Item {
        id: graph
        required property string metric
        required property string title
        property color tint: view.accent
        readonly property real fraction: view.stats?.[metric+"Fraction"] ?? 0
        readonly property var history: view.stats?.[metric+"History"] ?? []
        width: parent.width; height: 66
        Column {
            width: Math.min(85,parent.width/3); spacing: 3
            Caption { text: graph.title }
            LabelText { text: Math.round(graph.fraction*100)+"%"; font.pixelSize: 20 }
        }
        Canvas {
            id: plot
            x: Math.min(90,parent.width/3); width: parent.width-x; height: 50
            Connections { target: graph; function onHistoryChanged() { plot.requestPaint(); }
                function onTintChanged() { plot.requestPaint(); } }
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0,0,width,height);
                const points = graph.history;
                if (!points.length) return;
                ctx.strokeStyle = graph.tint;
                ctx.lineWidth = 2;
                ctx.beginPath();
                for (let i=0;i<points.length;i++) {
                    const x = width*i/Math.max(1,points.length-1);
                    const y = height-3-Math.min(1,Math.max(0,points[i]))*(height-6);
                    if (i) ctx.lineTo(x,y);
                    else ctx.moveTo(x,y);
                }
                ctx.stroke();
                ctx.lineTo(width,height);
                ctx.lineTo(0,height);
                ctx.fillStyle = Qt.alpha(graph.tint,0.12);
                ctx.fill();
            }
        }
    }
    Component {
        id: resourcesPage
        Column {
            spacing: 9
            Graph { metric: "cpu"; title: "CPU" }
            Graph { metric: "memory"; title: "Memory"; tint: BarRoles.alternateAccent }
            Graph { visible: !!view.stats?.gpuAvailable; metric: "gpu"; title: "GPU"; tint: BarRoles.secondaryAccent }
            Caption { text: "Storage   "+ Math.round((view.stats?.storageFraction ?? 0)*100)+"%" }
            Meter { value: view.stats?.storageFraction ?? 0 }
            Link { text: "Performance dashboard"; onClicked: PopoutController.requestDashboard(2) }
        }
    }
    Component {
        id: systemPage
        Column {
            spacing: view.rail.spine ? 6 : 7
            Loader {
                width: parent.width; active: view.rail.consoleBar && view.rail.supports("resources")
                sourceComponent: Column {
                    spacing: 4
                    Repeater {
                        model: ["cpu","memory"]
                        delegate: Item {
                            id: metric
                            required property string modelData
                            readonly property real fraction: view.stats?.[modelData+"Fraction"] ?? 0
                            width: parent.width; height: 27
                            Caption { height: parent.height; text: metric.modelData === "cpu" ? "CPU" : "RAM" }
                            Row {
                                x: 42; y: 6; spacing: 3
                                Repeater {
                                    model: 26
                                    Rectangle {
                                        required property int index
                                        width: Math.max(1,(metric.width-96)/26-3); height: 15; radius: 1
                                        color: index < Math.ceil(26*metric.fraction) ? (metric.modelData==="cpu" ? BarRoles.alternateAccent : BarRoles.secondaryAccent) : Qt.alpha(view.rail.ink,0.15)
                                    }
                                }
                            }
                            LabelText { height: parent.height; text: Math.round(metric.fraction*100)+"%"; horizontalAlignment: Text.AlignRight }
                            TapHandler { onTapped: view.rail.action("resources") }
                        }
                    }
                }
            }
            Grid {
                width: parent.width
                columns: view.rail.mosaic && width > 267 && view.rail.supports("wifi") && view.rail.supports("bluetooth") ? 2 : 1
                spacing: view.rail.spine ? 6 : 7
                Entry {
                    width: (parent.width - (parent.columns-1)*parent.spacing)/parent.columns
                    visible: view.rail.supports("wifi")
                    text: "Wi-Fi"; glyph: "wifi"; detail: view.networkLabel; filled: true
                    onClicked: view.rail.action("wifi")
                }
                Entry {
                    width: (parent.width - (parent.columns-1)*parent.spacing)/parent.columns
                    visible: view.rail.supports("bluetooth")
                    text: "Bluetooth"; glyph: "bluetooth"; filled: true
                    detail: view.devices.find(d=>d.connected)?.deviceName || view.devices.find(d=>d.connected)?.name ||
                        (view.windowsBt ? "Managed by Windows" : view.bt?.adapterEnabled ? "On" : "Off")
                    onClicked: view.rail.action("bluetooth")
                }
            }
            Row {
                width: parent.width; spacing: 6
                Entry {
                    width: (parent.width-6)/2; glyph: "notifications_off"; text: "Quiet"
                    selected: NotifServer.dnd; onClicked: NotifServer.toggleDnd()
                }
                Entry {
                    width: (parent.width-6)/2; glyph: "coffee"; text: "Awake"
                    selected: view.rail.keepAwake; onClicked: view.rail.keepAwake = !view.rail.keepAwake
                }
            }
            Level { visible: view.rail.supports("audio") }
            Entry {
                visible: !view.rail.consoleBar && view.rail.supports("resources")
                glyph: "memory"; text: "CPU   "+Math.round((view.stats?.cpuFraction ?? 0)*100)+"%"
                trailing: "RAM   "+Math.round((view.stats?.memoryFraction ?? 0)*100)+"%"
                onClicked: view.rail.action("resources")
            }
            Flow {
                width: parent.width; spacing: 4
                visible: shortcuts.count > 0
                Caption { visible: !view.rail.spine; width: implicitWidth+8; height: 34; text: "More" }
                Repeater {
                    id: shortcuts
                    model: ["launcher","workspaces","media","tray","notifications","clock","ethernet","battery","audio"]
                        .filter(k => view.rail.supports(k) && !(k === "audio" && view.rail.spine)
                            && !view.rail.cell(k === "workspaces" ? view.rail.workspaceKey : k))
                    delegate: Tool {
                        required property string modelData
                        label: view.rail.titles[modelData]; glyph: view.rail.symbols[modelData]
                        onClicked: view.rail.action(modelData)
                    }
                }
            }
            Link { text: "Open dashboard"; onClicked: view.rail.action("dashboard") }
        }
    }
    Component {
        id: calendarPage
        Column {
            id: calendar
            readonly property bool showDate: view.rail.mosaic || view.rail.folio
            spacing: 10
            Row {
                visible: calendar.showDate
                spacing: 12
                LabelText {
                    width: implicitWidth
                    text: Qt.formatDate(calendar.selected,"dd"); font.pixelSize: 48
                    color: view.accent
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: calendar.width-93
                    LabelText { text: Qt.formatDate(calendar.selected,"dddd"); font.pixelSize: 21 }
                    Caption { text: Qt.formatDate(calendar.selected,"yyyy") + "   /   " + Qt.formatDate(calendar.selected,"MMM") }
                }
            }
            Rectangle {
                visible: calendar.showDate
                width: parent.width; height: 1
                color: Qt.alpha(view.rail.ink, 0.25)
            }
            property date today: new Date()
            property date selected: today
            readonly property date first: new Date(selected.getFullYear(),selected.getMonth(),1)
            readonly property int offset: (first.getDay()+7-Qt.locale().firstDayOfWeek)%7
            function move(n) { selected = new Date(first.getFullYear(),first.getMonth()+n,1); }
            Item {
                width: parent.width; height: 36
                LabelText {
                    width: parent.width-70; height: parent.height
                    text: calendar.showDate ? "Calendar" : Qt.formatDate(calendar.first,"MMMM yyyy")
                    font.pixelSize: 18; font.weight: Font.DemiBold
                }
                Row {
                    anchors.right: parent.right
                    Tool { glyph: "chevron_left"; label: "Previous month"; onClicked: calendar.move(-1) }
                    Tool { glyph: "chevron_right"; label: "Next month"; onClicked: calendar.move(1) }
                }
            }
            Grid {
                id: days
                width: parent.width; columns: 7; rowSpacing: 4
                Repeater {
                    model: 7
                    Caption {
                        required property int index
                        width: days.width/7; height: 25; horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().dayName((index+Qt.locale().firstDayOfWeek)%7,Locale.ShortFormat).slice(0,2)
                    }
                }
                Repeater {
                    model: calendar.offset + new Date(calendar.first.getFullYear(),calendar.first.getMonth()+1,0).getDate()
                    delegate: AbstractButton {
                        id: day
                        required property int index
                        readonly property int number: index-calendar.offset+1
                        readonly property bool chosen: number===calendar.selected.getDate()
                        width: days.width/7; height: 35; hoverEnabled: true
                        opacity: number>0 ? 1 : 0; enabled: number>0
                        background: Item {
                            Rectangle {
                                anchors.centerIn: parent; height: 34; width: height; radius: 17
                                color: day.chosen ? view.accent : Qt.alpha(view.rail.ink,day.hovered ? 0.12 : 0)
                            }
                        }
                        contentItem: LabelText {
                            text: day.number; horizontalAlignment: Text.AlignHCenter
                            color: day.chosen ? view.onAccent : view.rail.ink
                        }
                        onClicked: calendar.selected = new Date(calendar.first.getFullYear(),calendar.first.getMonth(),number)
                    }
                }
            }
            Entry {
                text: "Today"; glyph: "today"; trailing: Qt.formatDate(calendar.selected,"ddd, d MMM")
                onClicked: calendar.selected = calendar.today
            }
            Link { text: "Open dashboard"; onClicked: PopoutController.requestDashboard(0) }
        }
    }
}
