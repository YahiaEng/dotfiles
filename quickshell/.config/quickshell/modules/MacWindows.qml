pragma Singleton

import Quickshell

// Some compositors ignore xdg_toplevel.set_minimized. Keep the live Atlas
// window and its page state until it is restored from the Dock or closed.
Singleton {
    property var bars: []
    readonly property var minimized: bars.filter(bar => bar?.minimized)

    function restore(window) {
        const bar = minimized.find(item => item.targetWindow === window);
        if (!bar) return false;
        bar.minimized = false;
        return true;
    }
}
