// ClientBookinDetailsPage.qml
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../delegates"
import "../components"
import "../../../utils/NavigationUtils.js" as NavUtils

Page {
    id: root
    background: Rectangle{
        color: "#F8F9FB"
    }
    property alias bookingId: detailDelegate.bookingId
    property alias status: detailDelegate.status
    property alias houseName: detailDelegate.houseName
    property alias ownerFirstName: detailDelegate.ownerFirstName
    property alias hostInitials: detailDelegate.hostInitials
    property alias hostName: detailDelegate.hostName
    property alias propertyLocation: detailDelegate.propertyLocation
    property alias propertyImage:detailDelegate.propertyImage
    property alias propertyId: detailDelegate.propertyId
    property alias roomType: detailDelegate.roomType
    property alias roomId: detailDelegate.roomId
    property alias clientName: detailDelegate.clientName
    property alias clientPhone: detailDelegate.clientPhone
    property alias clientEmail: detailDelegate.clientEmail
    readonly property alias canRaiseDispute: detailDelegate.canRaiseDispute

    property alias bookingDate: detailDelegate.bookingDate
    property alias price: detailDelegate.price
    property alias paymentStatus: detailDelegate.paymentStatus
    property alias paymentMethod: detailDelegate.paymentMethod
    property alias paymentDate: detailDelegate.paymentDate
    property alias holdExpiresAt: detailDelegate.holdExpiresAt
    //property string pageTitle: detailPage.status
    property bool showHeader: true
    property bool showBack: false
    property bool isSearchBar: false
    property bool showBottomBorder: false
    property bool collapsible: false
    property bool transparentHeader: true
    property real scrollY: scrollViewId.contentItem.contentY
    property bool mediaRequestStarted: false

    property Component leftComponentAction: Component {
        RowLayout {
            spacing: 12
            ToolButton {
                Layout.leftMargin: 10
                implicitWidth: 28
                implicitHeight: 28
                icon.source: "qrc:/ui/assets/back-icons.svg"
                icon.color: "#111111"
                icon.width: 10
                icon.height: 16
                onClicked: {
                    if (typeof NavUtils !== "undefined")
                        NavUtils.pop()
                }
                background: Rectangle{
                    radius: 14
                    color: "#FFFFFF"
                }
            }
            BookingStatusBadge {
                Layout.alignment: Qt.AlignVCenter
                status: root.status
            }
        }
    }

    ScrollView {
        id: scrollViewId
        anchors.topMargin: 6
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true
        ClientBookingDetailsDelegate {
            id: detailDelegate
            //anchors.topMargin: 10
            anchors.rightMargin: 10
            anchors.leftMargin: 10
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width - 32, 600)

            onPayNowRequested: function(bId, amt, expiresAt) {
                NavUtils.navigateToPayments(bId, amt, expiresAt)
            }

            onDisputeRequested: {
                NavUtils.navigateToRaiseDispute({
                    bookingId: root.bookingId,
                    propertyImage: root.propertyImage,
                    propertyLocation: root.propertyLocation,
                    houseName: root.houseName,
                    hostName: root.hostName,
                    status: root.status,
                    bookingDate: root.bookingDate
                })
            }
        }
    }
}