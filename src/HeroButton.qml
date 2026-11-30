import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts

// The big buttons on a banner: white for the main one, grey see-through for the rest.
AbstractButton {
    id: button
    property bool primary: false
    property string iconName
    implicitHeight: win.compact ? 40 : 44
    implicitWidth: row.implicitWidth + (win.compact ? 28 : 36)
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    scale: pressed ? 0.96 : 1
    background: Rectangle {
        radius: Math.min(6, Math.max(win.small, 4))
        color: button.primary ? (button.hovered || button.activeFocus ? "#e6ffffff" : "white")
                              : (button.hovered || button.activeFocus ? "#99808088" : "#806d6d74")
        border.width: button.activeFocus ? 2 : 0
        border.color: win.accent
    }
    contentItem: Item {
        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 8
            Image {
                source: "qrc:/icons/" + button.iconName + ".svg"
                sourceSize.width: 22
                sourceSize.height: 22
                layer.enabled: button.primary
                layer.effect: MultiEffect { colorization: 1; colorizationColor: "black" }
            }
            Label {
                text: button.text
                color: button.primary ? "black" : "white"
                font.pixelSize: win.compact ? 14 : 16
                font.bold: true
            }
        }
    }
}
