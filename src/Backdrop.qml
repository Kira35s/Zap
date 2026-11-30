import QtQuick
import QtQuick.Effects

// A wide picture behind a title: the provider's backdrop, or the poster blurred
// into one, shaded so white text reads on it and fading into the page below.
Item {
    id: root
    property string backdrop
    property string poster
    // On a phone a poster fills the space as it is, like a cover.
    property bool coverOnPhone: true
    readonly property bool hasBackdrop: wide.status === Image.Ready
    readonly property bool showsPoster: !hasBackdrop && sharp.status === Image.Ready

    Rectangle {
        anchors.fill: parent
        color: "black"
    }
    Image {
        id: wide
        anchors.fill: parent
        source: root.backdrop
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 1600
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 400 } }
    }
    Image {
        id: sharp
        anchors.fill: parent
        source: root.poster
        visible: false
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: 700
    }
    MultiEffect {
        anchors.fill: parent
        visible: !root.hasBackdrop && sharp.status === Image.Ready
        source: sharp
        blurEnabled: !(win.compact && root.coverOnPhone)
        blur: 1.0
        blurMax: 48
        brightness: win.compact && root.coverOnPhone ? 0 : -0.15
    }

    Rectangle {
        anchors.fill: parent
        visible: !win.compact
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#e6000000" }
            GradientStop { position: 0.45; color: "#66000000" }
            GradientStop { position: 0.75; color: "transparent" }
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: parent.height * (win.compact ? 0.6 : 0.4)
        gradient: Gradient {
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 1; color: win.color }
        }
    }
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: win.headerHeight * 2
        gradient: Gradient {
            GradientStop { position: 0; color: "#b3000000" }
            GradientStop { position: 1; color: "transparent" }
        }
    }
}
