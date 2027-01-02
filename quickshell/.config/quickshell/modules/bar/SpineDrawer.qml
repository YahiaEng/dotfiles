import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../"
import "spine.js" as Flow

// One layer per active rail. Its footprint never changes during a handoff.
// Only the animated surface accepts input, including while opening.
PanelWindow {
    id: drawer
    required property var rail
    readonly property var host: rail.host
    readonly property bool vertical: rail.vertical
    readonly property bool left: vertical && rail.leftSide
    readonly property bool bottom: host.bottom
    readonly property int gap: rail.spine ? 0 : rail.cove ? 8 : rail.folio ? 5 : 6
    readonly property int rim: rail.spine ? host.frameInset : 10
    readonly property int length: vertical ? screen.height : screen.width
    readonly property int inset: host.dimensions.depth
    readonly property int maxPageWidth: Math.min(410, screen.width - (vertical ? inset : rim) - rim - 8)
    readonly property int maxPageHeight: Math.min(570, screen.height - (vertical ? rim : inset) - rim - 8)
    readonly property bool pinned: PopoutController.pinnedSection !== ""
    readonly property string section: PopoutController.openSection
    readonly property real anchor: rail.hoverCenter + host.alongOrigin
    screen: host.screen
    anchors { top: !drawer.bottom; bottom: drawer.bottom; left: !vertical || drawer.left; right: vertical && !drawer.left }
    margins.top: vertical || bottom ? 0 : inset
    margins.bottom: bottom ? inset : 0
    margins.left: left ? inset : 0
    margins.right: vertical && !left ? inset : 0
    implicitWidth: vertical ? Math.min(screen.width-inset, maxPageWidth+40) : screen.width
    implicitHeight: vertical ? screen.height : Math.min(screen.height-inset, maxPageHeight+40)
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: -1
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-barspine"
    WlrLayershell.keyboardFocus: pinned ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"
    mask: Region { item: viewport }

    property bool ready: false
    property bool closing: false
    property var front: first
    readonly property real pageWidth: Math.min(maxPageWidth, front.item?.preferredWidth ?? 340)
    readonly property real pageHeight: Math.min(maxPageHeight, front.item?.implicitHeight ?? 160)
    readonly property real span: vertical ? pageHeight : pageWidth
    readonly property real reach: vertical ? pageWidth : pageHeight
    readonly property real origin: Flow.origin(anchor,span,length,rim,rail.host.dimensions.radius)
    readonly property var positionAxis: Flow.axis(0)
    readonly property var spanAxis: Flow.axis(0)
    readonly property var depthAxis: Flow.axis(0)
    readonly property var slide: Flow.axis(0)
    property var spring: Flow.spring()
    property real pos: 0
    property real run: 0
    property real extent: 0
    property real progress: 0
    property real fadeTime: 1
    property real blend: 1
    property real shear: 0
    property real scaleX: 1
    property real scaleY: 1
    property bool mounted: false
    property string queued: ""

    function showPage() {
        if (!ready || !section || !rail.supports(section)) return;
        closing = false;
        queued = "";
        if (front.key !== section) {
            if (fadeTime < 1 && !pinned) {
                queued = section;
                return;
            }
            const next = front === first ? second : first;
            next.active = false;
            next.key = section;
            next.active = true;
            front = next;
            fadeTime = mounted && Motion.motionEnabled ? 0 : 1;
            blend = fadeTime;
        }
        Qt.callLater(retarget);
    }
    function retarget() {
        if (!ready || !front.item || length <= 0 || !section) return;
        const snap = !mounted || !Motion.motionEnabled;
        Flow.target(positionAxis,origin,snap);
        Flow.target(spanAxis,span,snap);
        Flow.target(depthAxis,reach,snap);
        Flow.target(slide,closing ? 0 : 1,!Motion.motionEnabled);
        const opening = !mounted;
        mounted = true;
        if (!Motion.motionEnabled) {
            spring = Flow.spring();
            fadeTime = 1;
            tick(0);
        } else if (opening) {
            // Paint the leading edge in the first mapped buffer.
            tick(1/60);
        } else frames.running = true;
    }
    function tick(seconds) {
        const dt = seconds * 500 / Math.max(1,Motion.leafLong2Duration);
        const oldCenter = positionAxis.value + spanAxis.value/2;
        const oldDepth = depthAxis.value * slide.value;
        let running = false;
        for (const axis of [positionAxis,spanAxis,depthAxis,slide])
            if (Flow.advance(axis,dt*2,Flow.spatial)) running = true;
        const center = positionAxis.value + spanAxis.value/2;
        progress = Math.max(0,slide.value);
        const depth = depthAxis.value * progress;
        if (dt>0 && Flow.flex(spring,dt,(center-oldCenter)/dt,0.4*(depth-oldDepth)/dt,!closing)) running = true;
        const [along,normal,cross] = spring.delta;
        run = Math.min(length-2*rim, Math.max(0,spanAxis.value*(1+along)));
        const edge = length-rim-run;
        const near = positionAxis.value-rim, far = length-rim-positionAxis.value-spanAxis.value;
        const adjust = (spanAxis.value-run)*0.5*(Math.max(0,1-far/20)-Math.max(0,1-near/20));
        pos = Math.max(rim, Math.min(edge,center-run/2+adjust));
        extent = Math.min((vertical ? implicitWidth : implicitHeight)-rim, depth*(1+normal*0.6));
        shear = cross*Math.max(0,Math.min(1,(pos-rim)/16,(edge-pos)/16));
        scaleX = 1+(vertical ? normal : along);
        scaleY = 1+(vertical ? along : normal);
        if (fadeTime < 1) fadeTime = Math.min(1,fadeTime+seconds*1000/Math.max(1,Motion.leafShort2Duration));
        blend = Flow.blend(fadeTime);
        if (fadeTime >= 1) {
            (front === first ? second : first).active = false;
            if (queued) Qt.callLater(showPage);
        }
        frames.running = running || fadeTime < 1;
        if (closing && progress <= 0) PopoutController.closeNow();
    }
    FrameAnimation {
        id: frames
        onTriggered: drawer.tick(Math.min(0.1,frameTime))
    }
    onSectionChanged: {
        if (section) {
            showPage();
        } else if (ready) {
            frames.running = false;
            mounted = false;
            closing = false;
            queued = "";
            first.active = second.active = false;
            first.key = second.key = "";
            run = extent = progress = 0;
            fadeTime = blend = 1;
            spring = Flow.spring();
            Flow.target(slide,0,true);
        }
    }
    onLengthChanged: if (ready) Qt.callLater(retarget)
    onOriginChanged: if (ready) Qt.callLater(retarget)
    onSpanChanged: if (mounted) Qt.callLater(retarget)
    onReachChanged: if (mounted) Qt.callLater(retarget)
    Component.onCompleted: {
        ready = true;
        showPage();
    }
    Connections {
        target: Motion
        function onMotionEnabledChanged() { drawer.retarget(); }
    }
    Connections {
        target: PopoutController
        function onDismissAsked() {
            drawer.queued = "";
            drawer.closing = true;
            drawer.retarget();
        }
        function onHoveredSectionChanged() {
            if (drawer.closing && PopoutController.hoveredSection) drawer.showPage();
        }
        function onPinnedSectionChanged() {
            if (drawer.pinned) drawer.showPage();
        }
    }
    HyprlandFocusGrab {
        windows: [drawer]
        active: drawer.pinned
        onCleared: if (drawer.pinned) PopoutController.close()
    }
    Binding { target: PopoutController; property: "openTop"; value: drawer.pos; restoreMode: Binding.RestoreNone }
    Binding { target: PopoutController; property: "openExtent"; value: drawer.run; restoreMode: Binding.RestoreNone }

    Rectangle {
        visible: !drawer.rail.spine
        x: viewport.x; y: viewport.y
        width: viewport.width; height: viewport.height
        radius: Math.min(width/2,height/2,drawer.rail.cove ? 30 : drawer.rail.mosaic ? 20 : drawer.rail.folio ? 5 : 11)
        gradient: GlowGradient { vertical: drawer.vertical }
        border.color: Qt.alpha(drawer.rail.ink,0.24)
        Rectangle {
            visible: drawer.rail.folio && parent.height > 12 && parent.width > 12
            anchors.fill: parent; anchors.margins: 6
            radius: 1; color:"transparent"; border.color: Qt.alpha(drawer.rail.ink,0.32)
        }
        Row {
            visible: drawer.rail.consoleBar && parent.height > 20
            anchors.horizontalCenter: parent.horizontalCenter
            y: 6; spacing: 4
            Repeater {
                model: drawer.rail.consoleBar ? 8 : 0
                Rectangle { width: 14; height: 2; radius: 1; color: Qt.alpha(BarRoles.alternateAccent,0.52) }
            }
        }
    }
    SpineJoin {
        visible: drawer.rail.spine
        railSpan: Math.max(1, drawer.length - 2 * drawer.rim)
        railOffset: drawer.pos - drawer.rim
        x: viewport.x; y: viewport.y
        width: viewport.width; height: viewport.height
        vertical: drawer.vertical
        onLeft: drawer.left
        radius: 28
        joinRadius: 20
        skew: drawer.shear
        startSpace: drawer.pos-drawer.rim
        endSpace: drawer.length-drawer.rim-drawer.pos-drawer.run
        flushStart: startSpace < 0.1
        flushEnd: endSpace < 0.1
    }
    Item {
        id: viewport
        clip: true
        x: !drawer.vertical ? drawer.pos : drawer.left ? drawer.gap : drawer.width-width-drawer.gap
        y: drawer.vertical ? drawer.pos : drawer.bottom ? drawer.height-height-drawer.gap : drawer.gap
        width: drawer.vertical ? drawer.extent : drawer.run
        height: drawer.vertical ? drawer.run : drawer.extent
        focus: true
        Keys.onEscapePressed: PopoutController.close()
        HoverHandler {
            onHoveredChanged: {
                if (hovered) PopoutController.popoutEntered();
                else PopoutController.popoutExited();
            }
        }
        TapHandler {
            gesturePolicy: TapHandler.DragThreshold
            onPressedChanged: if (pressed && !drawer.pinned) PopoutController.pin(drawer.section)
        }
        Page { id: first }
        Page { id: second }
    }
    component Page: Loader {
        id: page
        property string key: ""
        active: false
        enabled: drawer.front === this && !drawer.closing
        width: Math.min(drawer.maxPageWidth,item?.preferredWidth ?? 340)
        height: Math.min(drawer.maxPageHeight,item?.implicitHeight ?? 160)
        readonly property real shift: (drawer.progress-1)*(drawer.depthAxis.value/2+5)
        function centered(space,size) { return drawer.progress<0.999 ? (space-size)/2 : Math.max(-10,(space-size)/2); }
        x: centered(viewport.width,width)+(drawer.vertical ? (drawer.left ? shift : -shift) : 0)
        y: centered(viewport.height,height)+(drawer.vertical ? 0 : drawer.bottom ? -shift : shift)
        opacity: Math.min(1,drawer.progress*1.6)*(drawer.front === this ? drawer.blend : 1-drawer.blend)
        transform: Matrix4x4 {
            readonly property real k: drawer.vertical && !drawer.left ? -drawer.shear : drawer.shear
            matrix: Qt.matrix4x4(drawer.scaleX,k,0,((1-drawer.scaleX)*page.width-k*page.height)/2,
                                 k,drawer.scaleY,0,((1-drawer.scaleY)*page.height-k*page.width)/2,
                                 0,0,1,0, 0,0,0,1)
        }
        sourceComponent: SpinePage { rail: drawer.rail; section: page.key }
    }
}
