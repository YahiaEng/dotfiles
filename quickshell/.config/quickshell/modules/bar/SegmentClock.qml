import QtQuick
import "../"

Grid {
    id: display
    required property string time
    required property bool vertical
    columns: vertical ? 2 : 5
    spacing: 4
    verticalItemAlignment: Grid.AlignVCenter

    Repeater {
        model: display.vertical ? display.time.split("") : (display.time.slice(0,2) + ":" + display.time.slice(2)).split("")
        delegate: Item {
            id: digit
            required property string modelData
            width: modelData === ":" ? 3 : 12
            height: 19
            readonly property string lit: ["abcdef","bc","abged","abgcd","fgbc","afgcd","afgecd","abc","abcdefg","abcdfg"][Number(modelData)] ?? ""
            Repeater {
                model: digit.modelData === ":" ? 2 : 7
                delegate: Rectangle {
                    required property int index
                    readonly property bool dot: digit.modelData === ":"
                    readonly property bool wide: [0,3,6].includes(index)
                    x: dot ? 0 : [1,10,10,1,0,0,1][index]
                    y: dot ? 5 + index * 7 : [0,1,10,17,10,1,8.5][index]
                    width: dot ? 3 : wide ? 10 : 2
                    height: dot ? 3 : wide ? 2 : 8
                    radius: 1
                    color: BarRoles.alternateAccent
                    opacity: dot || digit.lit.includes("abcdefg"[index]) ? 1 : 0.13
                }
            }
        }
    }
}
