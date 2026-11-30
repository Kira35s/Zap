import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

// On a phone, the main sections sit under the thumb.
Rectangle {
    id: bar
    color: "#f20b0b0d"
    implicitHeight: 58

    readonly property var tabs: [
        { id: "home", label: qsTr("Home"), icon: "home" },
        { id: "live", label: qsTr("Live TV"), icon: "live" },
        { id: "movies", label: qsTr("Movies"), icon: "movie" },
        { id: "series", label: qsTr("Series"), icon: "series" },
        { id: "downloads", label: qsTr("Downloads"), icon: "download" }
    ]

    Rectangle {
        anchors.top: parent.top
        width: parent.width
        height: 1
        color: "#1f1f25"
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Repeater {
            model: bar.tabs
            delegate: AbstractButton {
                id: tab
                required property var modelData
                readonly property bool current: backend.section === modelData.id
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                focusPolicy: Qt.NoFocus
                onClicked: win.goSection(modelData.id)
                background: Item {}
                contentItem: ColumnLayout {
                    spacing: 3
                    Item { Layout.fillHeight: true }
                    Image {
                        Layout.alignment: Qt.AlignHCenter
                        source: "qrc:/icons/" + tab.modelData.icon + ".svg"
                        sourceSize.width: 24
                        sourceSize.height: 24
                        opacity: tab.current ? 1 : 0.55
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: tab.modelData.label
                        color: tab.current ? "white" : "#8b8b96"
                        font.pixelSize: 10
                        font.bold: tab.current
                        elide: Text.ElideRight
                        Layout.maximumWidth: tab.width - 4
                    }
                    Item { Layout.fillHeight: true }
                }
            }
        }
    }
}
