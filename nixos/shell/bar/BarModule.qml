// A text module on the right side of the bar. `open` draws the activePill
// behind it (the module whose panel is open). The pill and click target
// extend past the text by pillPaddingX without taking layout space, so
// module gaps match the mockup; `padX` adds real layout padding (clock).
import QtQuick
import qs

Item {
    id: root

    property alias text: label.text
    property color textColor: Theme.color.foreground
    property bool bold: false
    property bool open: false
    property int padX: 0

    signal clicked(var mouse)
    signal scrolled(var wheel)

    implicitWidth: label.implicitWidth + 2 * padX
    implicitHeight: Theme.bar.height

    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: label.implicitWidth + 2 * Theme.bar.pillPaddingX
        height: Theme.bar.pillHeight
        radius: Theme.bar.pillRadius
        color: Theme.bar.activePill
        visible: root.open
    }

    Text {
        id: label
        anchors.centerIn: parent
        color: root.textColor
        font.family: Theme.font.family
        font.pixelSize: Theme.font.size
        font.weight: root.bold ? Font.Bold : Font.Normal
    }

    MouseArea {
        anchors.fill: pill
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => root.scrolled(wheel)
    }
}
