import QtQuick
import "../"

Item {
    id: chart
    required property bool playing
    property var player: null
    onPlayerChanged: levels = []
    onPlayingChanged: if (!playing) levels = []
    onVisibleChanged: if (!visible) levels = []
    property var levels: []
    property real envelope: playing && visible ? 1 : 0
    Behavior on envelope {
        NumberAnimation {
            duration: Motion.standardDuration
        }
    }
    Connections {
        target: CavaService
        enabled: chart.visible && chart.playing
        function onBarsChanged() {
            chart.levels = CavaService.bars;
        }
    }
    function bank(start) {
        const a = [];
        for (let i = 0; i < 16; i++)
            a.push(Math.sqrt(Math.max(0, Math.min(1, levels[Math.floor((start + i) * CavaService.barCount / 32)] || 0))));
        return Qt.matrix4x4(...a);
    }
    ShaderEffect {
        anchors.fill: parent
        property matrix4x4 low: chart.bank(0)
        property matrix4x4 high: chart.bank(16)
        opacity: chart.envelope
        property color accent: Colours.primary
        property vector2d extent: Qt.vector2d(width, height)
        property real density: AppLaunch.softwareRendering ? 12 : 32
        fragmentShader: Qt.resolvedUrl("../shaders/spectrum.frag.qsb")
    }
}
