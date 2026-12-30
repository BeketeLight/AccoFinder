import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Non-modal bottom drawer shown when the app cannot reach AccoFinder.
// Unlike a dialog it does not block the screen: users can keep browsing
// cached content, swipe down, tap outside, or dismiss it with the X.
Drawer {
    id: root

    edge: Qt.BottomEdge
    width: Overlay.overlay ? Overlay.overlay.width : 360
    height: contentColumn.implicitHeight + 28
    modal: false
    dim: false
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    dragMargin: 0

    background: Rectangle {
        color: "#FFFFFF"
        radius: 22
        border.color: "#E2E8F0"
        border.width: 1
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 0

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 10
            Layout.preferredWidth: 40
            Layout.preferredHeight: 4
            radius: 2
            color: "#CBD5E1"
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 20
            Layout.rightMargin: 16
            Layout.topMargin: 14
            Layout.bottomMargin: 18
            spacing: 14

            Rectangle {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: 22
                color: "#FEF2F2"

                Image {
                    anchors.centerIn: parent
                    width: 24
                    height: 24
                    sourceSize.width: 48
                    sourceSize.height: 48
                    fillMode: Image.PreserveAspectFit
                    source: "qrc:/ui/assets/global-icons/network-error-icon.svg"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 4

                Label {
                    Layout.fillWidth: true
                    text: qsTr("Can't connect right now")
                    color: "#111827"
                    font.pixelSize: 15
                    font.bold: true
                    wrapMode: Text.WordWrap
                }

                Label {
                    Layout.fillWidth: true
                    text: qsTr("We couldn't reach AccoFinder just now. Please check your internet connection and try again in a moment.")
                    color: "#4B5563"
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    lineHeight: 1.25
                }
            }

            ToolButton {
                Layout.alignment: Qt.AlignTop | Qt.AlignRight
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
                padding: 0
                flat: true
                background: Rectangle {
                    color: parent.down ? "#F3F4F6" : "transparent"
                    radius: 8
                }
                contentItem: Text {
                    text: "✕"
                    color: "#6B7280"
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: root.close()
            }
        }
    }
}
