// Wi-Fi network list: back, header with the radio switch, networks sorted
// by signal (connected first), and a link to the connection editor.
import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

Column {
    id: root

    signal back()

    spacing: 10

    Component.onCompleted: Network.scan()

    Item {
        width: parent.width
        height: 28

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Item {
                width: 28
                height: 28

                Icon {
                    anchors.centerIn: parent
                    path: Icons.chevronLeft
                    color: Theme.color.foreground
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.back()
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Wi-Fi"
                color: Theme.color.foreground
                font.family: Theme.font.family
                font.pixelSize: Theme.font.size + 1
                font.weight: Font.DemiBold
            }
        }

        LinkText {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            text: Network.wifiEnabled ? "Turn off" : "Turn on"
            onClicked: Network.setWifi(!Network.wifiEnabled)
        }
    }

    Text {
        width: parent.width
        visible: text !== ""
        wrapMode: Text.Wrap
        text: !Network.wifiEnabled ? "Wi-Fi is off."
            : Network.error !== "" ? Network.error
            : Network.scanning && Network.networks.length === 0 ? "Scanning…"
            : Network.networks.length === 0 ? "No networks found."
            : ""
        color: Network.error !== "" ? Theme.color.urgent : Theme.color.foregroundMuted
        font.family: Theme.font.family
        font.pixelSize: Theme.font.sizeSmall
    }

    ListView {
        width: parent.width
        height: Math.min(contentHeight, 300)
        visible: Network.wifiEnabled
        clip: true
        spacing: 2
        model: Network.networks
        boundsBehavior: Flickable.StopAtBounds

        delegate: ListRow {
            required property var modelData
            width: ListView.view.width
            text: modelData.ssid
            detail: (modelData.secure ? "Secured · " : "") + modelData.signal + "%"
            selected: modelData.active
            busy: Network.connecting === modelData.ssid
            onClicked: if (!modelData.active) Network.connect(modelData)
        }
    }

    LinkText {
        text: "Network settings…"
        onClicked: Network.openSettings()
    }
}
