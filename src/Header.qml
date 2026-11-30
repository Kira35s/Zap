import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// The bar across the top: the name, the sections, search and a menu for the
// rest. Over a banner it starts see-through and darkens as the page scrolls.
Item {
    id: bar
    implicitHeight: win.headerHeight

    readonly property bool detail: backend.seriesOpen || backend.movieOpen
    readonly property bool inCategory: (backend.section === "movies" || backend.section === "series") && backend.category !== ""
    readonly property bool canGoBack: detail || (win.compact && inCategory)
    readonly property bool solid: !win.overlayHeader || (win.currentPage && win.currentPage.scrolled === true)

    readonly property var tabs: [
        { id: "home", label: qsTr("Home") },
        { id: "live", label: qsTr("Live TV") },
        { id: "guide", label: qsTr("TV guide") },
        { id: "movies", label: qsTr("Movies") },
        { id: "series", label: qsTr("Series") },
        { id: "favorites", label: qsTr("My list") }
    ]

    Rectangle {
        anchors.fill: parent
        color: win.color
        opacity: bar.solid ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }
    }
    Rectangle {
        anchors.fill: parent
        visible: !bar.solid
        gradient: Gradient {
            GradientStop { position: 0; color: "#99000000" }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: win.compact ? 4 : win.pageMargin
        anchors.rightMargin: win.compact ? 4 : win.pageMargin - 8
        spacing: win.compact ? 0 : 6

        ToolButton {
            visible: bar.canGoBack
            icon.source: "qrc:/icons/back.svg"
            icon.color: "white"
            onClicked: win.back()
        }

        // The wordmark; it takes you home.
        Label {
            id: logo
            visible: !(win.compact && bar.canGoBack)
            text: "ZAP"
            color: win.accent
            font.pixelSize: win.compact ? 26 : 30
            font.bold: true
            font.letterSpacing: 1
            Layout.leftMargin: win.compact ? 10 : 0
            Layout.rightMargin: win.compact ? 6 : 26
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: win.goSection("home")
            }
        }

        // On a phone the tabs are at the bottom; the bar names where we are.
        Label {
            visible: win.compact && backend.section !== "home"
            text: backend.movieOpen ? "" : backend.seriesOpen ? "" : bar.inCategory ? win.categoryTitle() : win.sectionTitle(backend.section)
            color: "white"
            font.pixelSize: 18
            font.bold: true
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        Repeater {
            model: win.compact ? [] : bar.tabs
            delegate: AbstractButton {
                id: tab
                required property var modelData
                readonly property bool current: backend.section === modelData.id
                    || (modelData.id === "favorites" && backend.section === "continue")
                focusPolicy: Qt.NoFocus
                implicitHeight: bar.height
                implicitWidth: tabLabel.implicitWidth + 20
                onClicked: win.goSection(modelData.id)
                contentItem: Item {
                    Label {
                        id: tabLabel
                        anchors.centerIn: parent
                        text: tab.modelData.label
                        color: tab.current ? "white" : tab.hovered ? "#d8d8de" : "#a8a8b2"
                        font.pixelSize: 15
                        font.bold: tab.current
                    }
                    Rectangle {
                        visible: tab.current
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12
                        width: tabLabel.implicitWidth
                        height: 2
                        radius: 1
                        color: win.accent
                    }
                }
                background: Item {}
            }
        }

        Item { Layout.fillWidth: true; visible: !win.compact || backend.section === "home" }

        BusyIndicator {
            running: backend.busy
            visible: running
            implicitWidth: 30
            implicitHeight: 30
            ToolTip.visible: hovered && !!backend.status
            ToolTip.text: backend.status
        }
        ToolButton {
            visible: win.compact && !bar.detail && backend.categories.length > 0
                     && ["live", "guide", "favorites"].indexOf(backend.section) >= 0
            icon.source: "qrc:/icons/categories.svg"
            icon.color: "white"
            onClicked: categoryDrawer.open()
        }
        ToolButton {
            icon.source: "qrc:/icons/search.svg"
            icon.color: backend.section === "search" ? win.accent : "white"
            focusPolicy: Qt.NoFocus
            onClicked: win.startSearch()
            ToolTip.visible: hovered && !win.touch
            ToolTip.text: qsTr("Search (/)")
        }
        ToolButton {
            visible: !win.compact
            icon.source: "qrc:/icons/download.svg"
            icon.color: backend.section === "downloads" ? win.accent : "white"
            focusPolicy: Qt.NoFocus
            onClicked: win.goSection("downloads")
            ToolTip.visible: hovered
            ToolTip.text: qsTr("Downloads")
        }
        ToolButton {
            id: moreButton
            icon.source: "qrc:/icons/more.svg"
            icon.color: ["sources", "settings", "continue"].indexOf(backend.section) >= 0 ? win.accent : "white"
            focusPolicy: Qt.NoFocus
            onClicked: moreMenu.open()

            Menu {
                id: moreMenu
                y: moreButton.height
                x: moreButton.width - width
                onClosed: Qt.callLater(win.restoreFocus)
                MenuItem { text: qsTr("Continue watching"); onTriggered: win.goSection("continue") }
                MenuItem {
                    text: qsTr("My list")
                    visible: win.compact
                    height: visible ? implicitHeight : 0
                    onTriggered: win.goSection("favorites")
                }
                MenuItem {
                    text: qsTr("TV guide")
                    visible: win.compact
                    height: visible ? implicitHeight : 0
                    onTriggered: win.goSection("guide")
                }
                MenuSeparator {}
                MenuItem { text: qsTr("Sources"); onTriggered: win.goSection("sources") }
                MenuItem { text: qsTr("Settings"); onTriggered: win.goSection("settings") }
                MenuItem { text: qsTr("Refresh the lists"); onTriggered: backend.refresh() }
                MenuItem {
                    text: qsTr("Keyboard shortcuts")
                    visible: !win.touch
                    height: visible ? implicitHeight : 0
                    onTriggered: win.helpVisible = true
                }
            }
        }
    }
}
