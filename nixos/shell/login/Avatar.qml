// A round user picture with a soft drop shadow (board A). Without a picture,
// the user's initial on accentSoft. The selected user has the accent ring;
// the carousel's side avatars are smaller, dimmer and ringless (board D).
import QtQuick
import QtQuick.Effects
import QtQuick.Window
import qs

Item {
    id: root

    property string picture: ""                // file URL of a pre-cropped circle
    property string initial: ""
    property color fill: Theme.login.avatarFill
    property real initialSize: Theme.login.avatarInitialSize
    property bool ring: true
    property int shadowY: Theme.login.avatarShadowY
    property int shadowBlur: Theme.login.avatarShadowBlur
    property color shadowColor: Theme.login.avatarShadow

    implicitWidth: Theme.login.avatarSize
    implicitHeight: Theme.login.avatarSize

    RectangularShadow {
        anchors.fill: disc
        radius: disc.radius
        offset.y: root.shadowY
        blur: root.shadowBlur
        color: root.shadowColor
    }

    Rectangle {
        id: disc
        anchors.fill: parent
        radius: width / 2
        color: root.fill

        Text {
            anchors.centerIn: parent
            visible: picture.status !== Image.Ready
            text: root.initial
            color: Theme.color.foreground
            font.family: Theme.font.family
            font.pixelSize: root.initialSize
            font.weight: Theme.login.avatarInitialWeight
        }

        Image {
            id: picture
            anchors.fill: parent
            source: root.picture
            sourceSize.width: Math.ceil(width * Screen.devicePixelRatio)
            sourceSize.height: Math.ceil(height * Screen.devicePixelRatio)
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            asynchronous: true
        }
    }

    // CSS `0 0 0 2px`: a ring just outside the disc.
    Rectangle {
        visible: root.ring
        anchors.fill: parent
        anchors.margins: -Theme.login.avatarRing
        radius: width / 2
        color: "transparent"
        border.width: Theme.login.avatarRing
        border.color: Theme.login.avatarRingColor
    }
}
