import QtQuick
import QtMultimedia

Item {
    id: preview

    property url mediaSource
    property bool playing: true
    readonly property alias position: player.position
    clip: true

    MediaPlayer {
        id: player
        source: preview.mediaSource
        autoPlay: preview.playing
        loops: MediaPlayer.Infinite
        videoOutput: output
        audioOutput: null
    }

    onPlayingChanged: {
        if (playing) player.play();
        else player.pause();
    }

    VideoOutput {
        id: output
        // Centre the decoded frame even when the backend's crop is left-aligned.
        readonly property real aspect: sourceRect.height > 0 ? sourceRect.width / sourceRect.height : 16 / 9
        anchors.centerIn: parent
        width: Math.max(parent.width, parent.height * aspect)
        height: Math.max(parent.height, parent.width / aspect)
        fillMode: VideoOutput.PreserveAspectFit
    }
}
