import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../properties/components"
import "../../../../utils/Utils.js" as Utils

Rectangle {
    id: root

    property string landlord: ""
    property real amount: 0
    property string status: ""
    property string propertyName: ""
    property string period: ""
    property string paymentId: ""
    property string bookingId: ""
    property string landlordId: ""
    property color mutedColor: "#6B7280"

    signal releaseRequested(var landlord, var paymentId, var bookingId, var landlordId)

    function statusVariant(status) {
        // Payout lifecycle (backend Payment.payouts entries): Pending ->
        // Processing -> Paid | Failed. "Processing" is an in-flight state and
        // must not render as a failure.
        if (status === "Completed" || status === "Paid" || status === "Settled") return "success"
        if (status === "Pending" || status === "Due" || status === "Processing") return "warning"
        return "danger"
    }

    Layout.fillWidth: true
    implicitHeight: payoutContent.implicitHeight + 20
    radius: 12
    color: "#FFFFFF"
    border.color: "#E5E7EB"
    border.width: 1

    ColumnLayout {
        id: payoutContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 6

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                Layout.fillWidth: true
                text: root.landlord + " · " + Utils.formatCurrency(root.amount)
                color: "#111827"
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
            }

            StatusChip {
                textValue: root.status
                variant: root.statusVariant(root.status)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Label {
                Layout.fillWidth: true
                text: root.propertyName + " · " + root.period
                color: root.mutedColor
                font.pixelSize: 11
            }

            Button {
                id: releaseButton
                visible: root.status === "Pending"
                Layout.preferredHeight: 28
                text: qsTr("Release payout")

                contentItem: Label {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: releaseButton.text
                    color: "#166534"
                    font.pixelSize: 10
                    font.bold: true
                }

                background: Rectangle {
                    radius: 14
                    color: releaseButton.down ? "#DCFCE7" : "#F0FDF4"
                    border.color: "#BBF7D0"
                    border.width: 1
                }

                onClicked: root.releaseRequested(root.landlord, root.paymentId, root.bookingId, root.landlordId)
            }
        }
    }
}