import QtQuick
import "../"

Item {
    id: cover
    required property url source
    property size decodeSize: Qt.size(width, height)
    property bool firstOnTop: true
    property bool initialized: false
    readonly property int status: source.toString() === "" ? Image.Null : firstOnTop ? first.status : second.status
    layer.enabled: true

    function loadArtwork() {
        if (!initialized)
            return;
        if (!source.toString()) {
            first.source = "";
            second.source = "";
            return;
        }
        const next = firstOnTop ? second : first;
        next.source = source;
        if (next.status === Image.Ready)
            firstOnTop = next === first;
    }
    onSourceChanged: loadArtwork()
    Component.onCompleted: {
        initialized = true;
        loadArtwork();
    }

    component CoverLayer: Image {
        anchors.fill: parent
        asynchronous: true
        cache: false
        fillMode: Image.PreserveAspectCrop
        sourceSize: cover.decodeSize
        Behavior on opacity {
            NumberAnimation {
                duration: Motion.standardDuration
            }
        }
    }
    CoverLayer {
        id: first
        opacity: cover.firstOnTop ? 1 : 0
        onStatusChanged: if (status === Image.Ready && source === cover.source)
            cover.firstOnTop = true
    }
    CoverLayer {
        id: second
        opacity: cover.firstOnTop ? 0 : 1
        onStatusChanged: if (status === Image.Ready && source === cover.source)
            cover.firstOnTop = false
    }
}
