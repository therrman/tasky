import QtQuick
import Tasky

// The one signature element: a hand-drawn-feeling status ring that fills and
// draws its own checkmark out of two short bars, rather than a stock
// checkbox glyph.
Item {
    id: root
    property bool completed: false
    implicitWidth: 18
    implicitHeight: 18

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.completed ? Theme.accent : "transparent"
        border.width: 1.5
        border.color: root.completed ? Theme.accent : Theme.textMuted

        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on border.color { ColorAnimation { duration: 150 } }
    }

    Item {
        anchors.centerIn: parent
        width: 10
        height: 8
        opacity: root.completed ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 150 } }

        Rectangle {
            width: 5
            height: 2
            radius: 1
            color: Theme.background
            x: 0
            y: 4
            rotation: 45
            transformOrigin: Item.Left
        }
        Rectangle {
            width: 9
            height: 2
            radius: 1
            color: Theme.background
            x: 3
            y: 5.3
            rotation: -45
            transformOrigin: Item.Left
        }
    }
}
