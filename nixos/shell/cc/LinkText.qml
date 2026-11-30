import QtQuick
import qs

Text {
    id: root

    signal clicked()

    leftPadding: 4
    color: area.containsMouse ? Theme.color.foreground : Theme.color.foregroundMuted
    font.family: Theme.font.family
    font.pixelSize: Theme.font.size

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
