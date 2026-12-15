pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property string terminalLauncher: Quickshell.env("HOME") + "/.config/hypr/scripts/atlas-terminal"

    readonly property bool softwareRendering: Quickshell.env("QUICKSHELL_SOFTWARE_RENDERING") === "1"

    readonly property bool managedAllocator: Quickshell.env("QUICKSHELL_MANAGED_ALLOCATOR") === "1"

    // Restore the original graphics and multimedia environment, including unset values.
    readonly property var environment: {
        const result = managedAllocator ? { MALLOC_CONF: null, QUICKSHELL_MANAGED_ALLOCATOR: null } : {};
        if (!softwareRendering)
            return result;

        result.QUICKSHELL_SOFTWARE_RENDERING = null;
        for (const name of [
            "GALLIUM_DRIVER", "LIBGL_ALWAYS_SOFTWARE", "QSG_RHI_BACKEND", "LP_NUM_THREADS",
            "QT_FFMPEG_DECODING_HW_DEVICE_TYPES", "QT_FFMPEG_ENCODING_HW_DEVICE_TYPES"
        ]) {
            const original = "QUICKSHELL_APP_" + name;
            result[name] = Quickshell.env(original);
            result[original] = null;
        }
        return result;
    }

    function execDetached(command: list<string>): void {
        Quickshell.execDetached({ command: command, environment: environment });
    }

    function launchDesktop(desktopId: string): void {
        execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/app-launch", desktopId]);
    }

    function searchGoogle(query: string): void {
        if (query.trim()) openUrl("https://www.google.com/search?q=" + encodeURIComponent(query.trim()));
    }

    function openUrl(url: url): void {
        if (softwareRendering || managedAllocator)
            execDetached(["xdg-open", url.toString()]);
        else
            Qt.openUrlExternally(url);
    }
}
