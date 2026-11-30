// Month calendar for the control centre: header with the month and
// previous/next arrows (click the month to return to today), weekday names,
// and six weeks of days. Weeks start on Sunday, as LC_TIME en_US and the
// bar's clock. Days of the neighbouring months are dimmed; today is a circle.
import QtQuick
import Quickshell
import qs
import qs.components

Column {
    id: root

    // First day of the month being shown.
    property date month: firstOfMonth(new Date())

    function firstOfMonth(d) { return new Date(d.getFullYear(), d.getMonth(), 1); }
    function shift(months) { month = new Date(month.getFullYear(), month.getMonth() + months, 1); }
    function reset() { month = firstOfMonth(clock.date); }

    readonly property var locale: Qt.locale("en_US")
    readonly property real cellWidth: width / 7

    // 42 days starting on the Sunday on or before the 1st.
    readonly property var days: {
        const start = new Date(month.getFullYear(), month.getMonth(), 1 - month.getDay());
        const today = clock.date;
        const out = [];
        for (let i = 0; i < 42; i++) {
            const d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
            out.push({
                day: d.getDate(),
                inMonth: d.getMonth() === month.getMonth(),
                today: d.getFullYear() === today.getFullYear()
                    && d.getMonth() === today.getMonth()
                    && d.getDate() === today.getDate(),
            });
        }
        return out;
    }

    spacing: 4

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // Header: "November 2026"   <  >
    Item {
        width: parent.width
        height: 28

        Text {
            anchors {
                left: parent.left
                leftMargin: 2
                verticalCenter: parent.verticalCenter
            }
            text: root.month.toLocaleString(root.locale, "MMMM yyyy")
            color: Theme.color.foreground
            font.family: Theme.font.family
            font.pixelSize: Theme.font.size
            font.weight: Font.DemiBold

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.reset()
            }
        }

        Row {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: 2

            Repeater {
                model: [
                    { icon: Icons.chevronLeft, delta: -1, label: "Previous month" },
                    { icon: Icons.chevronRight, delta: 1, label: "Next month" },
                ]

                Rectangle {
                    required property var modelData
                    width: 28
                    height: 28
                    radius: Theme.cc.rowRadius
                    color: arrowArea.containsMouse ? Theme.color.surfaceHover : "transparent"
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.label

                    Icon {
                        anchors.centerIn: parent
                        size: 16
                        path: parent.modelData.icon
                        color: Theme.color.foreground
                    }

                    MouseArea {
                        id: arrowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.shift(parent.modelData.delta)
                    }
                }
            }
        }
    }

    // Weekday names.
    Row {
        Repeater {
            model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

            Text {
                required property string modelData
                width: root.cellWidth
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: Theme.color.foregroundMuted
                font.family: Theme.font.family
                font.pixelSize: Theme.font.sizeSmall - 1
            }
        }
    }

    Grid {
        columns: 7

        Repeater {
            model: root.days

            Item {
                required property var modelData
                width: root.cellWidth
                height: Theme.cc.calendarCell

                Rectangle {
                    anchors.centerIn: parent
                    width: Theme.cc.calendarToday
                    height: width
                    radius: width / 2
                    color: Theme.color.accentActive
                    visible: parent.modelData.today
                }

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.day
                    color: parent.modelData.today ? Theme.color.foreground
                         : parent.modelData.inMonth ? Theme.color.foreground
                         : Theme.color.inactive
                    font.family: Theme.font.family
                    font.pixelSize: Theme.font.sizeSmall
                    font.weight: parent.modelData.today ? Font.DemiBold : Font.Normal
                    font.features: { "tnum": 1 }
                }
            }
        }
    }
}
