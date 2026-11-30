// A module on the right side of the bar: an icon (`iconPath`, or a custom
// `iconDelegate`) and/or text. `open` draws the activePill behind it (the
// module whose panel is open). The pill and click target extend past the
// content by pillPaddingX without taking layout space, so module gaps
// match the mockup; `padX` adds real layout padding (clock).
import QtQuick
import qs
import qs.components

Item {
    id: root

    property alias text: label.text
    property color textColor: Theme.color.foreground
    property bool bold: false
    property bool open: false
    property int padX: 0
    property string iconPath: ""
    property color iconColor: textColor
    property Component iconDelegate: null

    readonly property bool hasIcon: iconDelegate !== null || iconPath !== ""

    signal clicked(var mouse)
    signal scrolled(var wheel)

    implicitWidth: content.implicitWidth + 2 * padX
    implicitHeight: Theme.bar.height

    Rectangle {
        id: pill
        anchors.centerIn: parent
        width: content.implicitWidth + 2 * Theme.bar.pillPaddingX
        height: Theme.bar.pillHeight
        radius: Theme.bar.pillRadius
        color: Theme.bar.activePill
        visible: root.open
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: root.hasIcon && label.text !== "" ? Theme.bar.iconGap : 0

        Loader {
            anchors.verticalCenter: parent.verticalCenter
            active: root.hasIcon
            sourceComponent: root.iconDelegate ?? defaultIcon
        }

        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            color: root.textColor
            font.family: Theme.font.family
            font.pixelSize: Theme.font.size
            font.weight: root.bold ? Font.Bold : Font.Normal
        }
    }

    Component {
        id: defaultIcon
        Icon {
            path: root.iconPath
            size: Theme.bar.iconSize
            color: root.iconColor
        }
    }

    MouseArea {
        anchors.fill: pill
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => root.scrolled(wheel)
    }
}
