import QtQuick

Gradient {
    property bool vertical: false
    // A flat end color lets the short sides of Spine meet both long runs.
    property int endpoint: -1
    property real strength: 1
    function stop(index) {
        const color = BarRoles.wash[endpoint < 0 ? index : endpoint];
        return Qt.alpha(color, strength);
    }
    orientation: vertical ? Gradient.Vertical : Gradient.Horizontal
    GradientStop { position: 0; color: stop(0) }
    GradientStop { position: 0.25; color: stop(1) }
    GradientStop { position: 0.5; color: stop(2) }
    GradientStop { position: 0.75; color: stop(3) }
    GradientStop { position: 1; color: stop(4) }
}
