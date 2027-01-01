import QtQuick
import QtQuick.Controls
import ".."
import "questTerrain.js" as Terrain
import "questCreatures.js" as Sprites

AbstractButton {
    id: creature

    required property var species
    required property int kind
    required property real pathWidth
    required property string railDesign
    required property real eastBank
    required property real home
    required property rect shelter
    required property bool running

    property int health: species.health
    property real position: homePosition
    property int direction: kind < 2 ? 1 : -1
    property real timeMs: 0
    property int remaining: 0
    property string combatState: "patrol"
    property bool passedLandmark: true

    // Keep the moving hit target under a pointer that has already pressed it.
    readonly property bool needsTick: running && visible && !pressed
    readonly property bool fastMotion: combatState === "lunge" || combatState === "hurt"
        || (combatState === "defeated" && remaining > Sprites.respawnMs - Sprites.stunMs)
    readonly property real travel: Math.max(1, pathWidth - width)
    readonly property real homePosition: Math.max(0, Math.min(1, (home - width / 2) / travel))
    readonly property bool sheltered: x < shelter.x + shelter.width && x + width > shelter.x
    readonly property int floor: Terrain.floorAt(railDesign, Math.round((x + width / 2) / Terrain.tile),
        Math.ceil(pathWidth / Terrain.tile), Math.ceil(eastBank / Terrain.tile)) * Terrain.tile
    readonly property int phase: Math.floor(timeMs / Sprites.poseFrameMs)
    readonly property int stride: phase % 6
    readonly property bool flying: species.gait === "fly"
    readonly property int lift: flying ? (combatState === "lunge" ? 4 : 6 + 2 * (phase % 2))
        : combatState === "windup" ? -1 : combatState === "hurt" ? 2
        : species.gait === "scuttle" ? 0 : species.gait === "stomp" ? stride % 2
        : Math.min(stride, 5 - stride)

    width: 44
    height: 44
    x: Math.min(travel, Math.round(travel * position / Terrain.tile) * Terrain.tile)
    y: Math.max(0, floor - height + 5)
    visible: pathWidth > shelter.width + 2 * width
    enabled: running && visible && health > 0 && !sheltered
    hoverEnabled: running
    focusPolicy: Qt.NoFocus
    background: null
    text: "Strike " + species.name
    Accessible.name: text

    contentItem: Item {
        id: art
        visible: !creature.sheltered
        readonly property int foot: Math.min(height - 5, creature.floor - creature.y)
        readonly property int spriteSize: 42

        Rectangle {
            visible: creature.health > 0
            x: (art.width - width) / 2
            y: art.foot - 1
            width: creature.flying ? 14 : 24
            height: 2
            color: BarRoles.creatureShadow
        }

        Repeater {
            model: creature.species.frames
            Canvas {
                required property int index
                required property var modelData
                width: art.spriteSize
                height: art.spriteSize
                x: Math.floor((art.width - width) / 2)
                y: art.foot - height - creature.lift
                visible: creature.health > 0 && (!creature.flying || index === creature.phase % 2)
                opacity: creature.combatState === "hurt" && creature.remaining > Sprites.stunMs / 2 ? 0.58 : 1
                transform: Scale { origin.x: art.spriteSize / 2; xScale: creature.direction }
                onPaint: Sprites.drawSprite(getContext("2d"), width, creature.species, modelData)
                onAvailableChanged: if (available) requestPaint()
            }
        }

        Rectangle {
            visible: creature.combatState === "windup"
            x: creature.direction > 0 ? art.width - 5 : 3
            y: 2
            width: 2
            height: 7
            color: creature.species.colours.e
            Rectangle { y: 9; width: 2; height: 2; color: parent.color }
        }

        Canvas {
            visible: creature.combatState === "lunge" || (creature.fastMotion && creature.health === 0)
            width: 16
            height: 16
            x: creature.health === 0 ? (art.width - width) / 2 : creature.direction > 0 ? art.width - width : 0
            y: Math.max(1, art.foot - 26)
            transform: Scale { origin.x: 8; xScale: creature.direction }
            onPaint: Sprites.drawSwipe(getContext("2d"))
            onAvailableChanged: if (available) requestPaint()
        }

        Row {
            visible: creature.health > 0 && (creature.hovered || creature.combatState === "hurt" || creature.combatState === "windup")
            anchors.horizontalCenter: parent.horizontalCenter
            y: art.foot + 2
            spacing: 2
            Repeater {
                model: creature.species.health
                Rectangle {
                    required property int index
                    width: 5
                    height: 2
                    color: index < creature.health ? "#e98160" : "#50323a"
                }
            }
        }
    }

    // A glimpse through the gallery below the controls marks a creature
    // passing through the hill. Its hit target returns at the far entrance.
    Item {
        visible: creature.sheltered && creature.health > 0
        x: (creature.width - width) / 2
        y: Math.ceil((creature.shelter.y + creature.shelter.height + 2) / Terrain.tile)
            * Terrain.tile - creature.y
        width: 12
        height: 8
        transform: Scale { origin.x: 6; xScale: creature.direction }
        Rectangle { x: 2; y: 4; width: 10; height: 4; color: creature.species.colours.o }
        Rectangle {
            x: 6
            y: creature.phase % 2 === 0 ? 0 : 2
            width: 6
            height: 6
            color: creature.species.colours.m
            Rectangle { x: 4; y: 2; width: 2; height: 2; color: creature.species.colours.e }
        }
        Rectangle { x: 1; y: 4; width: 4; height: 2; color: creature.species.colours.h }
    }

    HoverHandler {
        id: aim
        enabled: creature.enabled
        cursorShape: Qt.CrossCursor
    }

    onClicked: {
        health--;
        if (health === 0) {
            setCombat("defeated", Sprites.respawnMs);
        } else {
            move(-5);
            setCombat("hurt", Sprites.stunMs);
        }
    }

    function setCombat(next, ms) {
        combatState = next;
        remaining = ms;
    }

    function move(distance) {
        const next = position + direction * distance / travel;
        position = Math.max(0, Math.min(1, next));
        return next <= 0 || next >= 1;
    }

    function windUp() {
        if (aim.hovered)
            direction = aim.point.position.x >= width / 2 ? 1 : -1;
        setCombat("windup", Sprites.windupMs);
    }

    function advance(elapsed) {
        if (!needsTick) return;
        timeMs += elapsed;
        if (combatState === "patrol") {
            if (hovered) {
                windUp();
                return;
            }
            const step = species.speed * elapsed / 1000 * (sheltered ? 3 : 1);
            if (move(step)) {
                direction = -direction;
                passedLandmark = false;
            } else if (!sheltered && !passedLandmark && Math.abs(x + width / 2 - home) <= step + Terrain.tile) {
                passedLandmark = true;
                windUp();
            }
            return;
        }

        if (combatState === "lunge")
            move(species.charge * Math.min(remaining, elapsed) / 1000);
        remaining = Math.max(0, remaining - elapsed);
        if (remaining > 0) return;

        if (combatState === "windup")
            setCombat("lunge", Sprites.lungeMs);
        else if (combatState === "lunge")
            setCombat("recover", Sprites.recoveryMs);
        else {
            if (combatState === "defeated") {
                health = species.health;
                position = homePosition;
                passedLandmark = true;
            }
            setCombat("patrol", 0);
        }
    }
}
