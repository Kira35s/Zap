import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// One row of a browse page: a title, then posters (or channels) that scroll
// sideways. ← → move along it, Enter opens, the title's "See all" opens the
// whole category.
FocusScope {
    id: row
    required property var shelf      // {id, title, count, wide}
    property var exclude: ""         // a key to leave out, like the movie open above
    readonly property bool wide: !!shelf.wide
    readonly property int margin: win.pageMargin
    readonly property int cardWidth: wide ? Math.round(win.posterWidth * 1.5) : win.posterWidth
    readonly property int cardHeight: wide ? Math.round(cardWidth * 9 / 16) : Math.round(win.posterWidth * 1.5)
    // "Continue watching" resumes straight away instead of opening the sheet.
    readonly property bool direct: shelf.id.startsWith("continue") || shelf.id.startsWith("downloads")
    property var items: []
    property alias currentIndex: list.currentIndex
    readonly property int limit: 40

    implicitHeight: heading.height + 8 + list.height
    height: items.length > 0 ? implicitHeight : 0
    visible: items.length > 0

    function reload() {
        const fresh = backend.shelf(shelf.id, limit + 1).filter(e => e.key !== exclude).slice(0, limit)
        if (JSON.stringify(fresh) !== JSON.stringify(items))
            items = fresh
    }
    onShelfChanged: reload()
    onExcludeChanged: reload()
    Component.onCompleted: reload()
    Connections {
        target: backend
        function onLibraryChanged() { row.reload() }
    }

    function open(item) {
        if (item.kind === "live")
            win.play(item.key, true)
        else
            win.activate(item.key, row.direct)
    }
    function seeAll() {
        win.openShelf(shelf)
    }
    readonly property bool canSeeAll: shelf.id.startsWith("cat:") || shelf.id.startsWith("continue")
                                      || shelf.id.startsWith("favorites") || shelf.id === "live"
                                      || shelf.id === "downloads"

    RowLayout {
        id: heading
        x: row.margin
        width: row.width - 2 * row.margin
        spacing: 10
        Label {
            text: row.shelf.title
            color: win.ink
            font.pixelSize: win.compact ? 16 : 19
            font.bold: true
            elide: Text.ElideRight
            Layout.maximumWidth: heading.width - (more.visible ? more.width + 10 : 0)
        }
        Label {
            id: more
            visible: row.canSeeAll && (titleHover.hovered || win.touch || row.activeFocus)
            text: qsTr("See all ›")
            color: win.accent
            font.pixelSize: 13
            font.bold: true
            MouseArea {
                anchors.fill: parent
                anchors.margins: -8
                cursorShape: Qt.PointingHandCursor
                onClicked: row.seeAll()
            }
        }
        Item { Layout.fillWidth: true }
        HoverHandler { id: titleHover }
    }

    ListView {
        id: list
        anchors.top: heading.bottom
        anchors.topMargin: 8
        width: row.width
        // Room for a card to grow when it's picked.
        height: row.cardHeight + 16
        orientation: ListView.Horizontal
        model: row.items
        spacing: win.compact ? 8 : 10
        leftMargin: row.margin
        rightMargin: row.margin
        clip: false
        focus: true
        cacheBuffer: row.cardWidth * 4
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: 0
        highlightMoveDuration: 180
        keyNavigationEnabled: true

        // Keeps the picked card clear of the edges, room to grow included.
        function keepInView() {
            const item = itemAtIndex(currentIndex)
            if (!item)
                return
            const room = row.margin
            const left = item.x - contentX, right = left + item.width
            if (left < room)
                scroll.to = Math.max(originX - leftMargin, item.x - room)
            else if (right > width - room)
                scroll.to = Math.min(originX + contentWidth + rightMargin - width, item.x + item.width - width + room)
            else
                return
            scroll.restart()
        }
        NumberAnimation on contentX {
            id: scroll
            running: false
            duration: 180
            easing.type: Easing.OutCubic
        }
        onCurrentIndexChanged: {
            if (activeFocus && row.items[currentIndex])
                win.selectedKey = row.items[currentIndex].key
            Qt.callLater(keepInView)
        }
        onActiveFocusChanged: if (activeFocus && row.items[currentIndex]) win.selectedKey = row.items[currentIndex].key
        Keys.onReturnPressed: if (row.items[currentIndex]) row.open(row.items[currentIndex])
        Keys.onEnterPressed: if (row.items[currentIndex]) row.open(row.items[currentIndex])

        delegate: Item {
            id: cell
            required property int index
            required property var modelData
            readonly property bool picked: (ListView.isCurrentItem && list.activeFocus) || mouse.containsMouse
            width: row.cardWidth
            height: list.height
            z: picked ? 2 : 0

            Loader {
                id: card
                y: 8
                width: row.cardWidth
                height: row.cardHeight
                sourceComponent: row.wide ? liveCard : posterCard
                property var entry: cell.modelData
                property bool picked: cell.picked
                scale: cell.picked && !win.touch ? 1.07 : 1
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                id: mouse
                anchors.fill: card
                hoverEnabled: !win.touch
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: event => {
                    list.currentIndex = cell.index
                    if (event.button === Qt.RightButton)
                        win.toggleFavorite(cell.modelData.key)
                    else
                        row.open(cell.modelData)
                }
                onPressAndHold: win.toggleFavorite(cell.modelData.key)
            }
        }
    }

    Component {
        id: posterCard
        Rectangle {
            id: poster
            readonly property var item: parent.entry
            color: win.raised
            radius: win.small
            border.width: parent.picked && list.activeFocus ? 2 : 0
            border.color: win.accent
            clip: true

            Image {
                id: art
                anchors.fill: parent
                anchors.margins: poster.border.width
                source: poster.item.logo || ""
                asynchronous: true
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 300
            }
            // Without a poster, the name stands in for it.
            Label {
                anchors.fill: parent
                anchors.margins: 10
                visible: art.status !== Image.Ready
                text: poster.item.kind === "episode" && poster.item.seriesName ? poster.item.seriesName : poster.item.name
                color: "#b9b9c2"
                font.bold: true
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
            // The name shows on the picked card, and on episodes always.
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: parent.height * 0.45
                visible: art.status === Image.Ready && (poster.parent.picked || poster.item.kind === "episode")
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 1; color: "#e6000000" }
                }
                Label {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 8
                    anchors.bottomMargin: (poster.item.progress || 0) > 0 ? 12 : 8
                    text: poster.item.kind === "episode"
                          ? qsTr("S%1 E%2").arg(poster.item.season).arg(poster.item.episode)
                            + (poster.item.seriesName ? " · " + poster.item.seriesName : "")
                          : win.cleanName(poster.item.name, poster.item.year)
                    color: "white"
                    font.pixelSize: 12
                    font.bold: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
            Rectangle {
                visible: (poster.item.progress || 0) > 0
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 6
                height: 3
                radius: 1.5
                color: "#66ffffff"
                Rectangle {
                    width: parent.width * (poster.item.progress || 0)
                    height: parent.height
                    radius: parent.radius
                    color: win.accent
                }
            }
            Rectangle {
                visible: !!poster.item.offline
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 6
                width: 22
                height: 22
                radius: 11
                color: "#cc000000"
                Image {
                    anchors.centerIn: parent
                    source: "qrc:/icons/download.svg"
                    sourceSize.width: 14
                    sourceSize.height: 14
                }
            }
        }
    }

    Component {
        id: liveCard
        Rectangle {
            id: channel
            readonly property var item: parent.entry
            readonly property real elapsed: item.nowStop > item.nowStart
                ? Math.max(0, Math.min(1, (backend.now - item.nowStart) / (item.nowStop - item.nowStart))) : 0
            color: win.raised
            radius: win.small
            border.width: parent.picked && list.activeFocus ? 2 : 0
            border.color: win.accent
            clip: true
            gradient: Gradient {
                GradientStop { position: 0; color: "#2a2a31" }
                GradientStop { position: 1; color: "#17171b" }
            }

            Image {
                id: logo
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                anchors.topMargin: parent.height * 0.12
                width: parent.width * 0.55
                height: parent.height * 0.45
                source: channel.item.logo || ""
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize.width: 240
            }
            Label {
                anchors.centerIn: logo
                width: parent.width - 20
                visible: logo.status !== Image.Ready
                text: win.cleanName(channel.item.name)
                color: win.ink
                font.pixelSize: 15
                font.bold: true
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }
            ColumnLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 8
                spacing: 2
                Label {
                    text: channel.item.nowTitle || win.cleanName(channel.item.name)
                    color: win.ink
                    font.pixelSize: 12
                    font.bold: true
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Label {
                    visible: !!channel.item.nowTitle
                    text: win.cleanName(channel.item.name)
                    color: win.muted
                    font.pixelSize: 11
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Rectangle {
                    visible: channel.elapsed > 0
                    Layout.fillWidth: true
                    Layout.topMargin: 2
                    height: 3
                    radius: 1.5
                    color: "#40ffffff"
                    Rectangle {
                        width: parent.width * channel.elapsed
                        height: parent.height
                        radius: parent.radius
                        color: win.accent
                    }
                }
            }
            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: 6
                width: liveTag.implicitWidth + 10
                height: liveTag.implicitHeight + 4
                radius: 3
                color: "#d92d2d"
                Label {
                    id: liveTag
                    anchors.centerIn: parent
                    text: qsTr("LIVE")
                    color: "white"
                    font.pixelSize: 10
                    font.bold: true
                }
            }
        }
    }
}
