import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../delegates"

Item {
    id: root

    readonly property color primaryColor: "#2563EB"
    readonly property color dangerColor: "#DC2626"
    readonly property color warningColor: "#D97706"
    readonly property color successColor: "#16A34A"
    readonly property color surfaceColor: "#FFFFFF"
    readonly property color softRedColor: "#FEF2F2"
    readonly property color textColor: "#1F2937"
    readonly property color mutedColor: "#6B7280"
    readonly property color borderColor: "#E5E7EB"

    property var disputesModel: DisputesListViewModel.disputesListModel
    property bool canManage: false
    property bool isAgent: false

    function tintBg(status) {
        if (String(status).toLowerCase() === "resolved") return "#ECFDF5"
        if (String(status).toLowerCase() === "rejected") return "#F3F4F6"
        return "#FEF2F2"
    }

    function tintFg(status) {
        if (String(status).toLowerCase() === "resolved") return "#166534"
        if (String(status).toLowerCase() === "rejected") return "#4B5563"
        return "#B91C1C"
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: 14

        Label {
            Layout.fillWidth: true
            text: root.isAgent
                  ? qsTr("Disputes raised on your listings")
                  : qsTr("Disputes you raised")
            color: root.mutedColor
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        Rectangle {
            visible: root.disputesModel.count > 0
            Layout.fillWidth: true
            implicitHeight: disputeListCol.implicitHeight
            radius: 12
            color: root.surfaceColor
            border.color: root.borderColor
            border.width: 1

            ColumnLayout {
                id: disputeListCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 0

                Repeater {
                    model: root.disputesModel

                    delegate: DisputeDelegate {
                        disputeId: model.id
                        issue: model.issue
                        bookingId: model.bookingId
                        status: model.status
                        canManage: root.canManage
                        showSeparator: index < root.disputesModel.count - 1

                        onResolveRequested: function(id, idx) {
                            DisputesListViewModel.resolveDispute(idx, id, "Resolved")
                        }
                        onRejectRequested: function(id, idx) {
                            DisputesListViewModel.resolveDispute(idx, id, "Rejected")
                        }
                    }
                }
            }
        }

        ColumnLayout {
            visible: root.disputesModel.count === 0
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 2
            spacing: 6

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 20
                color: "#FEF2F2"
                border.color: "#FECACA"
                border.width: 1

                Image {
                    anchors.centerIn: parent
                    source: "qrc:/ui/assets/disputes-icon.svg"
                    sourceSize.width: 20
                    sourceSize.height: 20
                }
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("No open disputes")
                color: root.textColor
                font.pixelSize: 13
                font.bold: true
            }

            Label {
                Layout.alignment: Qt.AlignHCenter
                text: qsTr("All clear — no disputes on your listings.")
                color: root.mutedColor
                font.pixelSize: 11
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
            }
        }
    }
}
