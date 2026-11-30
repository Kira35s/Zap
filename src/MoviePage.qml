import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// A movie's sheet: its backdrop across the top with the title and the buttons
// to watch it, then the synopsis, who's in it, and more like it.
FocusScope {
    id: page
    readonly property var info: (backend.revision, backend.movie)
    readonly property bool resumable: (info.position || 0) > 0
    readonly property bool scrolled: flick.contentY > 30
    property alias videoHost: preview

    function hours(seconds) {
        const m = Math.round(seconds / 60)
        return m >= 60 ? qsTr("%1 h %2").arg(Math.floor(m / 60)).arg(String(m % 60).padStart(2, "0"))
                       : qsTr("%1 min").arg(m)
    }
    function playFromStart() {
        backend.forget(info.key)
        win.activate(info.key, true)
    }

    Component.onCompleted: {
        win.selectedKey = info.key || ""
        playButton.forceActiveFocus()
    }
    onActiveFocusChanged: if (activeFocus) playButton.forceActiveFocus()
    Keys.onDownPressed: if (similar.visible) similar.forceActiveFocus()

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: body.implicitHeight + 32
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { visible: !win.touch }

        ColumnLayout {
            id: body
            width: flick.width
            spacing: 0

            Item {
                id: top
                Layout.fillWidth: true
                Layout.preferredHeight: win.compact ? Math.round(Math.min(width * 1.1, win.height * 0.62))
                                                    : Math.round(Math.min(width * 0.42, win.height * 0.68))

                Backdrop {
                    anchors.fill: parent
                    backdrop: page.info.backdrop || ""
                    poster: page.info.logo || ""
                }

                // What's playing keeps showing here while the sheet is open.
                Rectangle {
                    id: preview
                    visible: win.playingKey !== "" && !win.expanded && !win.compact
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.topMargin: win.headerHeight + 8
                    anchors.rightMargin: win.pageMargin
                    width: 320
                    height: 180
                    color: "#0b0b0d"
                    radius: theme.radius
                    clip: true
                }

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: win.pageMargin
                    anchors.rightMargin: win.compact ? win.pageMargin : parent.width * 0.35
                    anchors.bottomMargin: win.compact ? 8 : 28
                    spacing: 12

                    Label {
                        text: qsTr("MOVIE")
                        color: win.accent
                        font.pixelSize: 12
                        font.bold: true
                        font.letterSpacing: 3
                    }
                    Label {
                        text: win.cleanName(page.info.name, page.info.year)
                        color: "white"
                        font.pixelSize: win.compact ? 26 : Math.max(32, Math.min(50, page.width / 28))
                        font.bold: true
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        style: Text.Raised
                        styleColor: "#80000000"
                        Layout.fillWidth: true
                    }
                    Rectangle {
                        visible: (page.info.progress || 0) > 0
                        Layout.preferredWidth: 260
                        Layout.preferredHeight: 4
                        radius: 2
                        color: "#55ffffff"
                        Rectangle {
                            width: parent.width * (page.info.progress || 0)
                            height: parent.height
                            radius: 2
                            color: win.accent
                        }
                    }

                    // Wraps on a phone, where the buttons don't fit on one line.
                    Flow {
                        spacing: 10
                        Layout.topMargin: 4
                        Layout.fillWidth: true
                        HeroButton {
                            id: playButton
                            primary: true
                            iconName: "play"
                            text: page.resumable ? qsTr("Resume at %1").arg(win.duration(page.info.position)) : qsTr("Play")
                            onClicked: win.activate(page.info.key, true)
                            KeyNavigation.right: startButton.visible ? startButton : listButton
                        }
                        HeroButton {
                            id: startButton
                            visible: page.resumable
                            iconName: "rewind"
                            text: qsTr("From the start")
                            onClicked: page.playFromStart()
                            KeyNavigation.left: playButton
                            KeyNavigation.right: listButton
                        }
                        HeroButton {
                            id: listButton
                            iconName: page.info.favorite ? "check" : "add"
                            text: qsTr("My list")
                            onClicked: backend.toggleFavorite(page.info.key)
                            KeyNavigation.left: startButton.visible ? startButton : playButton
                            KeyNavigation.right: downloadButton.visible ? downloadButton : mpvButton
                        }
                        // Keeps a copy on the device, to watch without a connection.
                        HeroButton {
                            id: downloadButton
                            readonly property var d: (backend.downloads, backend.download(page.info.key || ""))
                            visible: backend.canDownload(page.info.key || "")
                            iconName: d.state === "done" ? "check" : "download"
                            text: win.downloadLabel(d).replace(/^[↓✓]\s+/, "")
                            onClicked: win.downloadAction(page.info.key, downloadButton)
                            KeyNavigation.left: listButton
                            KeyNavigation.right: mpvButton
                        }
                        HeroButton {
                            id: mpvButton
                            iconName: "open-external"
                            text: win.android ? qsTr("Open in another app") : qsTr("Open in mpv")
                            onClicked: backend.openExternally(page.info.key, page.info.position || 0)
                            KeyNavigation.left: downloadButton.visible ? downloadButton : listButton
                        }
                    }
                }
            }

            // Synopsis on the left; the people and the category on the right.
            GridLayout {
                Layout.fillWidth: true
                Layout.leftMargin: win.pageMargin
                Layout.rightMargin: win.pageMargin
                Layout.topMargin: 16
                columns: win.compact ? 1 : 2
                columnSpacing: 48
                rowSpacing: 16

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 2
                    Layout.alignment: Qt.AlignTop
                    spacing: 12

                    Label {
                        text: [page.info.year,
                               page.info.runtime > 0 ? page.hours(page.info.runtime) : "",
                               page.info.country].filter(s => s).join("   ")
                        visible: text !== ""
                        color: "#bcbcc4"
                        font.pixelSize: 15
                        Layout.fillWidth: true
                    }
                    Label {
                        visible: !!page.info.rating
                        text: "★ " + (page.info.rating || "")
                        color: win.accent
                        font.bold: true
                    }
                    BusyIndicator {
                        running: backend.movieLoading
                        visible: running
                    }
                    Label {
                        text: page.info.plot || (backend.movieLoading ? "" : qsTr("No synopsis for this movie."))
                        color: page.info.plot ? "#e4e4e8" : win.muted
                        font.pixelSize: 16
                        lineHeight: 1.25
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 10

                    component Fact: Label {
                        property string name
                        property string value
                        visible: value !== ""
                        text: "<span style='color:#8b8b96'>" + name + " : </span>" + value
                        textFormat: Text.StyledText
                        color: "#e4e4e8"
                        font.pixelSize: 14
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    Fact { name: qsTr("Cast"); value: (page.info.cast || []).slice(0, 8).join(", ") }
                    Fact { name: qsTr("Genres"); value: page.info.genre || "" }
                    Fact { name: qsTr("Director"); value: page.info.director || "" }
                    Fact { name: qsTr("Released"); value: page.info.released || "" }
                    Fact { name: qsTr("Category"); value: page.info.groupName || "" }
                }
            }

            ShelfRow {
                id: similar
                Layout.fillWidth: true
                Layout.topMargin: 32
                shelf: ({ id: "cat:" + (page.info.group || ""), title: qsTr("More like this"), count: 0 })
                exclude: page.info.key || ""
                Keys.onUpPressed: {
                    playButton.forceActiveFocus()
                    flick.contentY = 0
                }
                onActiveFocusChanged: if (activeFocus) flick.contentY = Math.max(0, flick.contentHeight - flick.height)
            }

            Label {
                visible: !win.touch
                text: qsTr("Enter: play · ← →: choose · ↓: more like this · F: favourite · D: download · Esc: back")
                color: win.muted
                font.pixelSize: 12
                Layout.leftMargin: win.pageMargin
                Layout.topMargin: 20
            }
        }
    }
}
