import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Effects
import QtQuick.Layouts

// The banner on top of a browse page: one movie or series, full width, with
// its backdrop, synopsis and the buttons to watch it.
FocusScope {
    id: hero
    readonly property var info: backend.featured
    readonly property bool series: info.kind === "series"
    readonly property bool resumable: (info.position || 0) > 0
    signal down()

    implicitHeight: info.key
        ? (win.compact ? Math.round(Math.min(width * 1.25, win.height * 0.7)) : Math.round(Math.min(width * 0.42, win.height * 0.7)))
        : win.headerHeight + 8
    visible: !!info.key

    function playIt() {
        if (series)
            backend.openSeries(info.key)
        else
            win.activate(info.key, true)
    }
    function moreInfo() {
        series ? backend.openSeries(info.key) : backend.openMovie(info.key)
    }

    Backdrop {
        id: picture
        anchors.fill: parent
        backdrop: hero.info.backdrop || ""
        poster: hero.info.logo || ""
    }
    // The poster beside the title, when the backdrop is a blur of it.
    Rectangle {
        visible: !win.compact && picture.showsPoster
        anchors.right: parent.right
        anchors.rightMargin: win.pageMargin * 2
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: win.headerHeight / 2
        height: parent.height * 0.62
        width: height * 2 / 3
        radius: win.small
        color: "transparent"
        clip: true
        Image {
            anchors.fill: parent
            source: hero.info.logo || ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 600
            asynchronous: true
        }
    }

    ColumnLayout {
        id: text
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: win.pageMargin
        anchors.rightMargin: win.compact ? win.pageMargin : parent.width * 0.42
        anchors.bottomMargin: win.compact ? 16 : Math.round(parent.height * 0.12)
        spacing: win.compact ? 8 : 12

        Label {
            text: hero.series ? qsTr("SERIES") : qsTr("MOVIE")
            color: win.accent
            font.pixelSize: 12
            font.bold: true
            font.letterSpacing: 3
            Layout.alignment: win.compact ? Qt.AlignHCenter : Qt.AlignLeft
        }
        Label {
            text: win.cleanName(hero.info.name, hero.info.year)
            color: "white"
            font.pixelSize: win.compact ? 26 : Math.max(32, Math.min(52, hero.width / 26))
            font.bold: true
            font.letterSpacing: -0.5
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            horizontalAlignment: win.compact ? Text.AlignHCenter : Text.AlignLeft
            Layout.fillWidth: true
            style: Text.Raised
            styleColor: "#80000000"
        }
        Label {
            text: [hero.info.year, hero.info.genre, hero.info.rating ? "★ " + hero.info.rating : ""].filter(s => s).join("  ·  ")
            visible: text !== ""
            color: "#d0d0d6"
            font.pixelSize: 14
            elide: Text.ElideRight
            horizontalAlignment: win.compact ? Text.AlignHCenter : Text.AlignLeft
            Layout.fillWidth: true
        }
        Label {
            visible: !win.compact && !!hero.info.plot
            text: hero.info.plot || ""
            color: "#e4e4e8"
            font.pixelSize: 15
            lineHeight: 1.2
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.maximumWidth: 620
        }

        RowLayout {
            spacing: 10
            Layout.topMargin: 6
            Layout.alignment: win.compact ? Qt.AlignHCenter : Qt.AlignLeft

            HeroButton {
                id: playButton
                focus: true
                primary: true
                iconName: hero.series ? "series" : "play"
                text: hero.series ? qsTr("Episodes") : hero.resumable ? qsTr("Resume") : qsTr("Play")
                onClicked: hero.playIt()
                KeyNavigation.right: infoButton.visible ? infoButton : listButton
            }
            HeroButton {
                id: infoButton
                visible: !hero.series
                iconName: "info"
                text: qsTr("More info")
                onClicked: hero.moreInfo()
                KeyNavigation.left: playButton
                KeyNavigation.right: listButton
            }
            HeroButton {
                id: listButton
                iconName: hero.info.favorite ? "check" : "add"
                text: qsTr("My list")
                onClicked: win.toggleFavorite(hero.info.key)
                KeyNavigation.left: infoButton.visible ? infoButton : playButton
            }
        }
    }

    Keys.onDownPressed: hero.down()
}
