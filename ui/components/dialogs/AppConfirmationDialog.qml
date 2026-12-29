import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string customText: qsTr("Confirm action")
    property string customInformativeText: ""
    property alias visibleDialog: confirmDialog.visible
    property bool destructive: false

    signal accepted()
    signal rejected()

    anchors.fill: parent

    function open()  { confirmDialog.open() }
    function close() { confirmDialog.close() }

    Dialog {
        id: confirmDialog

        parent: Overlay.overlay
        anchors.centerIn: parent

        width: Math.min(Overlay.overlay ? Overlay.overlay.width - 48 : 320, 380)
        padding: 0
        modal: true
        dim: true
        closePolicy: Popup.CloseOnEscape

        background: Rectangle {
            color: "#FFFFFF"
            radius: 20
            border.color: "#E2E8F0"
            border.width: 1
        }

        Overlay.modal: Rectangle {
            color: "#80000000"
        }

        contentItem: ColumnLayout {
            spacing: 0

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    Layout.topMargin: 22
                    Layout.leftMargin: 22
                    Layout.rightMargin: 22
                    Layout.fillWidth: true
                    text: root.customText
                    font.pixelSize: 19
                    font.bold: true
                    color: "#0F172A"
                    wrapMode: Text.WordWrap
                }

                Text {
                    Layout.leftMargin: 22
                    Layout.rightMargin: 22
                    Layout.bottomMargin: 24
                    Layout.fillWidth: true
                    text: root.customInformativeText
                    font.pixelSize: 13
                    color: "#64748B"
                    wrapMode: Text.WordWrap
                    lineHeight: 1.25
                    visible: root.customInformativeText.length > 0
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.margins: 18
                spacing: 12

                Item { Layout.fillWidth: true }

                Button {
                    text: qsTr("Cancel")
                    implicitWidth: 100
                    implicitHeight: 44
                    onClicked: {
                        confirmDialog.close()
                        root.rejected()
                    }
                    background: Rectangle {
                        radius: 12
                        color: "#F8FAFC"
                        border.color: "#CBD5E1"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "#475569"
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }

                Button {
                    text: qsTr("Confirm")
                    implicitWidth: 100
                    implicitHeight: 44
                    onClicked: {
                        confirmDialog.close()
                        root.accepted()
                    }
                    background: Rectangle {
                        radius: 12
                        color: root.destructive ? "#E11D48" : "#2563EB"
                    }
                    contentItem: Text {
                        text: parent.text
                        color: "white"
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }
        }
    }
}
