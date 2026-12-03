import QtQuick
import Quickshell
import Quickshell.Io
import "../"

Column {
    id: uptime
    property double bootMs: 0
    SystemClock { id: clock; precision: SystemClock.Minutes }
    FileView {
        id: proc
        path: "/proc/uptime"
        onLoaded: {
            const seconds = Number(text().trim().split(/\s+/)[0]);
            if (seconds > 0) uptime.bootMs = Date.now() - seconds * 1000;
        }
    }
    readonly property int minutes: Math.max(0, Math.floor((clock.date.getTime() - bootMs) / 60000))
    ShellText {
        text: !uptime.bootMs ? "—" : (uptime.minutes >= 1440 ? Math.floor(uptime.minutes / 1440) + "d  " : "") + Math.floor(uptime.minutes / 60) % 24 + "h  " + uptime.minutes % 60 + "m"
        color: Colours.primary; font.pixelSize: 26; font.weight: Font.DemiBold
    }
    ShellText { text: uptime.bootMs ? "Booted " + Qt.formatDateTime(new Date(uptime.bootMs), "ddd, d MMM · HH:mm") : "Reading system uptime"; color: Colours.onSurfaceVariant }
}
