import QtQuick
import Quickshell.Io

Process {
    id: feed

    signal received(var snapshot)
    signal disconnected()
    property int retryDelay: 1000
    running: true

    stdout: SplitParser {
        onRead: line => {
            try {
                feed.received(JSON.parse(line));
                feed.retryDelay = 1000;
            } catch (error) {
                console.warn("Could not read compositor subscription:", error);
            }
        }
    }
    onExited: {
        disconnected();
        retry.interval = retryDelay;
        retryDelay = Math.min(8000, retryDelay * 2);
        retry.restart();
    }

    property Timer retryTimer: Timer {
        id: retry
        interval: 1000
        onTriggered: feed.running = true
    }
}
