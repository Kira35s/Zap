import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// Home, and movies or series before a category is picked: a banner, then rows
// that scroll sideways. ↑ ↓ move between rows.
FocusScope {
    id: page
    readonly property string pageId: backend.section
    readonly property bool scrolled: list.contentY - list.originY > 30
    property var rows: []
    // Until the user moves, a banner that shows up late takes the top and the focus.
    property bool moved: false

    function reload() {
        const fresh = backend.shelves(pageId)
        if (JSON.stringify(fresh) !== JSON.stringify(rows))
            rows = fresh
    }
    onPageIdChanged: {
        reload()
        backend.feature(pageId)
        list.positionViewAtBeginning()
        moved = false
        focusHero()
    }
    Component.onCompleted: {
        reload()
        backend.feature(pageId)
    }
    Connections {
        target: backend
        function onLibraryChanged() {
            page.reload()
            backend.feature(page.pageId)
        }
    }

    function focusHero() {
        list.currentIndex = -1
        if (list.headerItem && list.headerItem.visible) {
            if (page.activeFocus || !win.currentPage || win.currentPage === page)
                list.headerItem.forceActiveFocus()
            list.positionViewAtBeginning()
        } else if (rows.length > 0) {
            list.currentIndex = 0
            list.forceActiveFocus()
        }
    }
    // Coming back from a sheet, the card that opened it keeps the focus.
    onActiveFocusChanged: {
        if (!activeFocus || list.activeFocus || (list.headerItem && list.headerItem.activeFocus))
            return
        if (list.currentIndex >= 0)
            list.forceActiveFocus()
        else
            focusHero()
    }

    ListView {
        id: list
        anchors.fill: parent
        model: page.rows
        spacing: win.compact ? 18 : 26
        cacheBuffer: 1200
        clip: true
        bottomMargin: 32
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: -1
        highlightMoveDuration: 220
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: win.headerHeight + 20
        preferredHighlightEnd: height - 40
        keyNavigationEnabled: false
        ScrollBar.vertical: ScrollBar { visible: !win.touch; policy: ScrollBar.AsNeeded }

        header: Hero {
            width: list.width
            onDown: if (page.rows.length > 0) { list.currentIndex = 0; list.forceActiveFocus() }
            onHeightChanged: if (!page.moved) Qt.callLater(page.focusHero)
        }

        onMovementStarted: page.moved = true
        onCurrentIndexChanged: if (currentIndex > 0) page.moved = true
        Keys.onUpPressed: {
            if (currentIndex <= 0)
                page.focusHero()
            else
                decrementCurrentIndex()
        }
        Keys.onDownPressed: incrementCurrentIndex()

        delegate: ShelfRow {
            required property var modelData
            required property int index
            shelf: modelData
            width: list.width
            focus: ListView.isCurrentItem
        }

        Label {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 420)
            visible: page.rows.length === 0 && !(list.headerItem && list.headerItem.visible)
            text: backend.sources.length === 0
                  ? qsTr("No sources yet. Add an Xtream Codes account or an M3U playlist under Sources.")
                  : backend.busy ? qsTr("Loading…") : qsTr("Nothing to show yet.")
            color: win.muted
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
