// The backdrop of the login and lock screens: the Tsukimi wallpaper
// (cover-cropped), a dim over it, and a content layer (the children) that
// fades in on show() and out on hide(). No blur.
//
// The wallpaper fades in from the deep colour once it has loaded, and the
// content waits for it. When the timer redraws the file (a lock screen can
// stay up all night), the new picture loads into a second Image and replaces
// the first only when it is ready, so there is never a blank frame.
import QtQuick
import QtQuick.Window
import Quickshell.Io
import qs

Item {
    id: root

    property color dim: Theme.login.dim
    default property alias content: layer.data

    // Emitted when hide() has finished fading.
    signal hidden()

    // Fade the content in (once the wallpaper is up).
    function show() {
        fadeOut.stop();
        wantShown = true;
    }

    // Fade the content out; with dimToo the dim goes with it, so the last
    // frame is the bare wallpaper (the login handoff to the desktop).
    function hide(dimToo) {
        wantShown = false;
        fadeIn.stop();
        dimTarget = dimToo ? 0 : 1;
        fadeOut.restart();
    }

    property bool wantShown: false
    property real dimTarget: 1
    readonly property bool wallpaperUp: front !== null
        && (front.status === Image.Ready || front.status === Image.Error)

    onWantShownChanged: if (wantShown && wallpaperUp) fadeIn.restart()
    onWallpaperUpChanged: if (wantShown && wallpaperUp) fadeIn.restart()

    // --- wallpaper -----------------------------------------------------------
    Rectangle {
        anchors.fill: parent
        color: Theme.color.deep
    }

    readonly property string url: "file://" + Theme.wallpaper
    // Decode at the size it is shown (cover-crop), not at 3840x2160.
    readonly property real decodeScale: Math.min(1,
        Math.max(width / Theme.wallpaperWidth, height / Theme.wallpaperHeight) * Screen.devicePixelRatio)

    // Two copies of the picture: the one shown (front) and the next one.
    component Wallpaper: Image {
        id: picture
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: Math.ceil(Theme.wallpaperWidth * root.decodeScale)
        sourceSize.height: Math.ceil(Theme.wallpaperHeight * root.decodeScale)
        visible: root.front === picture
        onStatusChanged: {
            if (status === Image.Ready && root.front !== picture) {
                const old = root.front;
                root.front = picture;
                old.source = "";                     // free the old picture
            }
        }
    }

    property Image front: imageA
    property int generation: 0

    function reload() {
        generation += 1;
        const back = front === imageA ? imageB : imageA;
        back.source = url + "?" + generation;      // a new URL: Image reloads it
    }

    Item {
        id: wall
        anchors.fill: parent
        opacity: root.wallpaperUp ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.surfaceFadeMs } }

        Wallpaper {
            id: imageA
            source: root.width > 0 ? root.url : ""
        }
        Wallpaper { id: imageB }
    }

    FileView {
        path: Theme.wallpaper
        watchChanges: true
        preload: false
        blockLoading: false
        printErrors: false
        onFileChanged: root.reload()
    }

    // --- dim and content -------------------------------------------------------
    Rectangle {
        id: dimLayer
        anchors.fill: parent
        color: root.dim
    }

    Item {
        id: layer
        anchors.fill: parent
        opacity: 0
    }

    NumberAnimation {
        id: fadeIn
        target: layer; property: "opacity"
        to: 1
        duration: Theme.surfaceFadeMs
        easing.type: Easing.OutCubic
    }

    ParallelAnimation {
        id: fadeOut
        onFinished: root.hidden()
        NumberAnimation {
            target: layer; property: "opacity"
            to: 0
            duration: Theme.surfaceFadeMs
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: dimLayer; property: "opacity"
            to: root.dimTarget
            duration: Theme.surfaceFadeMs
            easing.type: Easing.OutCubic
        }
    }
}
