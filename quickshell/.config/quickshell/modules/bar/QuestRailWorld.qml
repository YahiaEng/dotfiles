import QtQuick
import "questTerrain.js" as Terrain
import "questCreatures.js" as Sprites

Item {
    id: world

    required property real shoulderLeft
    required property real shoulderRight
    required property string railDesign
    required property rect controls
    required property bool animate
    required property bool running

    property var targets: []
    readonly property bool hasActiveCreatures: targets.some(target => target?.needsTick)
    readonly property bool reacting: targets.some(target => target?.fastMotion)

    function hitTarget(index) {
        const target = targets[index];
        return world.running && target?.enabled ? target : null;
    }

    Repeater {
        model: world.animate ? Sprites.mobs : []
        delegate: QuestRailCreature {
            required property int index
            required property var modelData
            species: modelData
            kind: index
            pathWidth: world.width
            railDesign: world.railDesign
            eastBank: world.shoulderRight
            home: Terrain.patrolHome(index, world.shoulderLeft, world.shoulderRight, world.width)
            shelter: world.controls
            running: world.running
        }
        onItemAdded: (index, item) => {
            const targets = world.targets.slice();
            targets[index] = item;
            world.targets = targets;
        }
        onItemRemoved: (index, item) => {
            const targets = world.targets.slice();
            targets[index] = null;
            world.targets = targets;
        }
    }

    Timer {
        id: clock
        // The layered window submits a new buffer when any sprite moves.
        // Keep ambient patrols on a coarser clock and combat responsive.
        interval: world.reacting ? Sprites.poseFrameMs : Sprites.roamingTickMs
        repeat: true
        running: world.running && world.hasActiveCreatures
        onTriggered: {
            const elapsed = clock.interval;
            for (const creature of world.targets) creature?.advance(elapsed);
        }
    }
}
