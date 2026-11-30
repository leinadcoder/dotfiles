// Which shell panels are open. The control centre (phase 4) sets
// controlCentreOpen; the volume OSD stays hidden while it is true.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    property bool controlCentreOpen: false
}
