import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// A series: its backdrop and synopsis across the top, then the seasons and
// their episodes. ↑ ↓ choose an episode, ← → change season.
FocusScope {
    id: page
    readonly property var info: (backend.revision, backend.series)
    readonly property bool scrolled: episodes.contentY - episodes.originY > 30
    // The episode the big button plays: the one watched last, or the first.
    readonly property string resumeKey: {
        backend.library
        let key = backend.episodes.count > 0 ? backend.episodes.keyAt(0) : ""
        for (let i = 0; i < backend.episodes.count; ++i) {
            const e = backend.entry(backend.episodes.keyAt(i))
            if (e.progress > 0)
                key = e.key
        }
        return key
    }
    readonly property var resumeEntry: resumeKey ? (backend.revision, backend.entry(resumeKey)) : ({})

    function seasonIndex() {
        for (let i = 0; i < backend.seasons.length; ++i)
            if (backend.seasons[i].season === backend.season)
                return i
        return -1
    }
    function changeSeason(delta) {
        const i = seasonIndex() + delta
        if (i >= 0 && i < backend.seasons.length)
            backend.season = backend.seasons[i].season
    }
    function seasonName(number) {
        return number === 0 ? qsTr("Specials") : qsTr("Season %1").arg(number)
    }
    function minutes(seconds) {
        return seconds > 0 ? qsTr("%1 min").arg(Math.round(seconds / 60)) : ""
    }

    // Start on the episode watched last, else the first one.
    function reselect() {
        let index = backend.episodes.indexOf(win.playingKey)
        if (index < 0) {
            index = 0
            for (let i = 0; i < backend.episodes.count; ++i) {
                const e = backend.entry(backend.episodes.keyAt(i))
                if (e.progress > 0)
                    index = i
            }
        }
        episodes.currentIndex = backend.episodes.count > 0 ? index : -1
        win.selectedKey = backend.episodes.keyAt(episodes.currentIndex)
    }
    Connections {
        target: backend.episodes
        function onModelReset() { page.reselect() }
    }
    Component.onCompleted: reselect()

    ListView {
        id: episodes
        anchors.fill: parent
        focus: true
        clip: true
        model: backend.episodes
        highlightMoveDuration: 150
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: win.headerHeight + 40
        preferredHighlightEnd: height - 40
        boundsBehavior: Flickable.StopAtBounds
        keyNavigationEnabled: true
        bottomMargin: 32
        ScrollBar.vertical: ScrollBar { visible: !win.touch }
        onCurrentIndexChanged: win.selectedKey = backend.episodes.keyAt(currentIndex)
        onActiveFocusChanged: if (activeFocus) win.selectedKey = backend.episodes.keyAt(currentIndex)

        Keys.onReturnPressed: win.activate(backend.episodes.keyAt(currentIndex))
        Keys.onEnterPressed: win.activate(backend.episodes.keyAt(currentIndex))
        Keys.onLeftPressed: page.changeSeason(-1)
        Keys.onRightPressed: page.changeSeason(1)
        Keys.onUpPressed: event => {
            if (currentIndex <= 0) {
                playButton.forceActiveFocus()
                positionViewAtBeginning()
            } else {
                decrementCurrentIndex()
            }
        }

        header: Column {
            width: episodes.width

            Item {
                width: parent.width
                height: win.compact ? Math.round(Math.min(width * 1.1, win.height * 0.62))
                                    : Math.round(Math.min(width * 0.4, win.height * 0.64))

                Backdrop {
                    anchors.fill: parent
                    backdrop: page.info.backdrop || ""
                    poster: page.info.logo || ""
                }

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: win.pageMargin
                    anchors.rightMargin: win.compact ? win.pageMargin : parent.width * 0.38
                    anchors.bottomMargin: win.compact ? 8 : 24
                    spacing: 10

                    Label {
                        text: qsTr("SERIES")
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
                    Label {
                        text: [page.info.year, page.info.genre, page.info.rating ? "★ " + page.info.rating : "",
                               backend.seriesLoading ? "" : qsTr("%n seasons", "", backend.seasons.length)].filter(s => s).join("  ·  ")
                        visible: text !== ""
                        color: "#d0d0d6"
                        font.pixelSize: 14
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Label {
                        visible: !win.compact && !!page.info.plot
                        text: page.info.plot || ""
                        color: "#e4e4e8"
                        font.pixelSize: 15
                        lineHeight: 1.2
                        wrapMode: Text.Wrap
                        maximumLineCount: 3
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Flow {
                        spacing: 10
                        Layout.topMargin: 4
                        Layout.fillWidth: true
                        HeroButton {
                            id: playButton
                            primary: true
                            enabled: page.resumeKey !== ""
                            iconName: "play"
                            text: page.resumeEntry.season !== undefined
                                  ? ((page.resumeEntry.progress || 0) > 0 ? qsTr("Resume S%1 E%2") : qsTr("Play S%1 E%2"))
                                    .arg(page.resumeEntry.season).arg(page.resumeEntry.episode)
                                  : qsTr("Play")
                            onClicked: win.activate(page.resumeKey)
                            KeyNavigation.right: listButton
                            Keys.onDownPressed: episodes.forceActiveFocus()
                        }
                        HeroButton {
                            id: listButton
                            iconName: page.info.favorite ? "check" : "add"
                            text: qsTr("My list")
                            onClicked: backend.toggleFavorite(page.info.key)
                            KeyNavigation.left: playButton
                            Keys.onDownPressed: episodes.forceActiveFocus()
                        }
                    }
                }
            }

            // On a phone the synopsis goes under the picture.
            Label {
                visible: win.compact && !!page.info.plot
                x: win.pageMargin
                width: parent.width - 2 * win.pageMargin
                topPadding: 8
                text: page.info.plot || ""
                color: "#d4d4da"
                wrapMode: Text.Wrap
                maximumLineCount: 4
                elide: Text.ElideRight
            }
            Label {
                visible: (page.info.cast || []).length > 0 || !!page.info.director
                x: win.pageMargin
                width: parent.width - 2 * win.pageMargin
                topPadding: 8
                text: [(page.info.cast || []).length > 0 ? qsTr("With %1").arg((page.info.cast || []).slice(0, 6).join(", ")) : "",
                       page.info.director ? qsTr("Director: %1").arg(page.info.director) : ""].filter(s => s).join("   ·   ")
                color: win.muted
                font.pixelSize: 13
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            // The seasons, as tabs.
            ListView {
                id: seasonBar
                x: win.pageMargin
                width: parent.width - 2 * win.pageMargin
                height: 62
                topMargin: 22
                orientation: ListView.Horizontal
                spacing: 8
                clip: true
                model: backend.seasons
                currentIndex: page.seasonIndex()
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                delegate: AbstractButton {
                    id: seasonTab
                    required property var modelData
                    readonly property bool current: modelData.season === backend.season
                    height: 36
                    width: seasonLabel.implicitWidth + 28
                    focusPolicy: Qt.NoFocus
                    onClicked: {
                        backend.season = modelData.season
                        episodes.forceActiveFocus()
                    }
                    background: Rectangle {
                        radius: height / 2
                        color: seasonTab.current ? "white" : seasonTab.hovered ? "#3a3a42" : "#26262c"
                    }
                    contentItem: Label {
                        id: seasonLabel
                        text: page.seasonName(seasonTab.modelData.season)
                        color: seasonTab.current ? "black" : "#d4d4da"
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
            Item { width: 1; height: 8 }
        }

        delegate: Item {
            id: row
            required property int index
            required property string key
            required property string name
            required property string logo
            required property string plot
            required property int episode
            required property real progress
            required property bool favorite
            readonly property bool current: ListView.isCurrentItem
            readonly property var details: (backend.revision, backend.entry(key))
            width: ListView.view.width
            height: win.compact ? 96 : 128

            Rectangle {
                anchors.fill: parent
                anchors.leftMargin: win.pageMargin - 12
                anchors.rightMargin: win.pageMargin - 12
                radius: win.small
                color: row.current && episodes.activeFocus ? "#26262c" : hover.hovered ? "#1c1c21" : "transparent"
                border.width: row.current && episodes.activeFocus ? 1 : 0
                border.color: "#3a3a42"
            }
            Rectangle {
                anchors.bottom: parent.bottom
                x: win.pageMargin
                width: parent.width - 2 * win.pageMargin
                height: 1
                color: "#1f1f25"
            }
            HoverHandler { id: hover }
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    episodes.currentIndex = row.index
                    episodes.forceActiveFocus()
                    win.activate(row.key)
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: win.pageMargin
                anchors.rightMargin: win.pageMargin
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                spacing: win.compact ? 10 : 18
                Label {
                    visible: !win.compact
                    text: row.episode > 0 ? row.episode : ""
                    color: "#a8a8b2"
                    font.pixelSize: 22
                    horizontalAlignment: Text.AlignHCenter
                    Layout.preferredWidth: 34
                }
                Rectangle {
                    Layout.fillHeight: true
                    Layout.preferredWidth: Math.round(height * 16 / 9)
                    color: win.raised
                    radius: win.small
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: row.logo
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 320
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 36
                        height: 36
                        radius: 18
                        visible: hover.hovered || row.current || row.key === win.playingKey
                        color: "#99000000"
                        border.width: 1
                        border.color: "white"
                        Image {
                            anchors.centerIn: parent
                            source: "qrc:/icons/play.svg"
                            sourceSize.width: 20
                            sourceSize.height: 20
                        }
                    }
                    Rectangle {
                        visible: row.progress > 0
                        anchors.bottom: parent.bottom
                        width: parent.width * row.progress
                        height: 3
                        color: win.accent
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignTop
                    spacing: 4
                    RowLayout {
                        Layout.fillWidth: true
                        Label {
                            text: (win.compact && row.episode > 0 ? row.episode + ". " : "") + row.name + (row.favorite ? "  ★" : "")
                            color: win.ink
                            font.pixelSize: win.compact ? 14 : 16
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Label {
                            text: page.minutes(row.details.duration || 0)
                            color: win.muted
                            font.pixelSize: 13
                        }
                    }
                    Label {
                        text: row.plot
                        visible: row.plot !== ""
                        color: "#a8a8b2"
                        font.pixelSize: 13
                        lineHeight: 1.15
                        wrapMode: Text.Wrap
                        maximumLineCount: win.compact ? 2 : 3
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
                // Download for watching offline, or how far it's got.
                ToolButton {
                    id: downloadButton
                    readonly property var d: (backend.downloads, backend.download(row.key))
                    visible: backend.canDownload(row.key)
                    text: win.downloadGlyph(d)
                    font.pixelSize: d.state === "running" ? 13 : 18
                    Material.foreground: d.state === "done" ? win.accent : d.state === "failed" ? "#ff8a80" : win.ink
                    focusPolicy: Qt.NoFocus
                    Layout.preferredWidth: 52
                    onClicked: win.downloadAction(row.key, downloadButton)
                }
            }
        }

        footer: Item {
            width: episodes.width
            height: busy.running || empty.visible ? 120 : 0
            BusyIndicator {
                id: busy
                anchors.centerIn: parent
                running: backend.seriesLoading
            }
            Label {
                id: empty
                anchors.centerIn: parent
                visible: !backend.seriesLoading && episodes.count === 0
                text: qsTr("No episodes found.")
                color: win.muted
            }
        }
    }
}
