import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: root

    property string updateVersion: ""
    property string downloadUrl: ""
    property string installedVersion: ""

    signal laterRequested()
    signal downloadRequested()

    title: qsTr("Update available")
    modal: true
    // Centre against the window overlay rather than the (possibly
    // scrolled, much taller) page item, so the dialog cannot drift off
    // centre or off-screen on a phone.
    parent: Overlay.overlay
    width: Math.min(340, Overlay.overlay ? Overlay.overlay.width - 40 : 340)
    x: Overlay.overlay ? Math.round((Overlay.overlay.width - width) / 2) : 0
    y: Overlay.overlay ? Math.round((Overlay.overlay.height - height) / 2) : 0
    padding: 18

    contentItem: ColumnLayout {
        spacing: 12

        Label {
            Layout.fillWidth: true
            text: qsTr("Version %1 is available. Please download the latest version to get the newest features.")
                  .arg(root.updateVersion)
            color: "#334155"
            font.pixelSize: 13
            wrapMode: Text.WordWrap
        }

        Label {
            Layout.fillWidth: true
            text: qsTr("Your installed version is %1.").arg(root.installedVersion)
            color: "#64748B"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        Label {
            Layout.fillWidth: true
            text: qsTr("A new release was published.")
            color: "#64748B"
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 4
            spacing: 10

            Button {
                id: updateLaterButton
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                text: qsTr("Later")
                onClicked: root.laterRequested()

                background: Rectangle {
                    radius: 10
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
                id: updateDownloadButton
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                text: qsTr("Download")
                onClicked: root.downloadRequested()

                background: Rectangle {
                    radius: 10
                    color: "#2563EB"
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
