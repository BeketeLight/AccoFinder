import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../features/properties/components"

Rectangle {
    id: paymentCard
    property string cardTitle: "Payment Summary"
    property string cardIcon: "qrc:/ui/assets/payment-icon.svg"
    property int customIconHeight: 12
    property int customIconWidth: 12
    property string roomPrice: "0"
    property string   totalAmount: ""
    // What partner actually earned from this booking (the admin-set platform
    // share is taken out, the remainder goes to the landlord and agent). The
    // client always pays the booking fee in full, so no commission is added.
    property string shareLabel: "Agent share"
    property string commission: ""

    Layout.fillWidth: true
    implicitHeight: payCol.implicitHeight + 24
    radius: 12
    color: "#FFFFFF"
    border.color: "#E2E8F0"
    border.width: 1

    ColumnLayout {
        id: payCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 12
        spacing: 4

        SectionHeader{
            Layout.fillWidth: true
            title: paymentCard.cardTitle
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            // Rectangle {
            //     id: leftAccent
            //     Layout.leftMargin: 8
            //     Layout.preferredWidth: 5
            //     Layout.fillHeight: true
            //     color: "#2563EB"
            //     radius: 3
            // }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Room price"; font.pixelSize: 12; color: "#64748B" }
                    Item { Layout.fillWidth: true }
                    Text { text: paymentCard.roomPrice; font.pixelSize: 12; font.bold: true; color: "#0F172A" }
                }


                RowLayout {
                    visible: paymentCard.commission !== "" && paymentCard.commission !== "0"
                    Layout.fillWidth: true
                    Text { text: paymentCard.shareLabel; font.pixelSize: 12; color: "#64748B" }
                    Item { Layout.fillWidth: true }
                    Text { text: paymentCard.commission; font.pixelSize: 12; font.bold: true; color: "#16A34A" } // Green accent for commission
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 2
                    color: "#F1F5F9"
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "Total"; font.pixelSize: 13; font.bold: true; color: "#0F172A" }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: paymentCard.totalAmount
                        font.pixelSize: 13
                        font.bold: true
                        color: "#0F172A"
                    }
                }
            }
        }
    }
}