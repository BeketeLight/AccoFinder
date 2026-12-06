import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../properties/components"

ColumnLayout {
    id: root

    property string issue: ""
    property string disputeId: ""
    property string bookingId: ""
    property string status: ""
    property bool canManage: false
    property bool showSeparator: true

    signal resolveRequested(string disputeId, int index)
    signal rejectRequested(string disputeId, int index)

    readonly property bool isOpen: String(status).toLowerCase() === "open"

    property color textColor: "#1F2937"
    property color mutedColor: "#6B7280"
    property color borderColor: "#E5E7EB"

    function tintBg(s) {
        if (String(s).toLowerCase() === "resolved") return "#ECFDF5"
        if (String(s).toLowerCase() === "rejected") return "#F3F4F6"
        return "#FEF2F2"
    }

    function tintFg(s) {
        if (String(s).toLowerCase() === "resolved") return "#166534"
        if (String(s).toLowerCase() === "rejected") return "#4B5563"
        return "#B91C1C"
    }

    Layout.fillWidth: true
    spacing: 0

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: disputeRow.implicitHeight + 20
        color: "transparent"

        RowLayout {
            id: disputeRow
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: root.tintBg(root.status)

                Label {
                    anchors.centerIn: parent
                    text: "?"
                    color: root.tintFg(root.status)
                    font.pixelSize: 15
                    font.bold: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Label {
                    Layout.fillWidth: true
                    text: root.issue.length > 0 ? root.issue : qsTr("Dispute")
                    color: root.textColor
                    font.pixelSize: 13
                    font.bold: true
                    elide: Text.ElideRight
                }

                Label {
                    Layout.fillWidth: true
                    text: qsTr("Booking %1").arg(root.bookingId.length > 0 ? root.bookingId : "—")
                    color: root.mutedColor
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }

            StatusChip {
                textValue: root.status.length > 0 ? root.status : qsTr("Open")
                variant: String(root.status).toLowerCase() === "resolved" ? "warning" : "danger"
            }
        }
    }

    Rectangle {
        visible: root.showSeparator
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: root.borderColor
    }

    // Owner/agent resolution actions. The API only accepts Open -> Resolved or
    // Rejected, and only from the property owner or an admin, so the controls
    // are hidden for clients and for already-closed disputes.
    RowLayout {
        visible: root.canManage && root.isOpen && root.disputeId.length > 0
        Layout.fillWidth: true
        Layout.leftMargin: 54
        Layout.rightMargin: 10
        Layout.bottomMargin: 10
        spacing: 8

        Button {
            id: resolveBtn
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            text: qsTr("Resolve")

            contentItem: Label {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: resolveBtn.text
                color: "#FFFFFF"
                font.pixelSize: 12
                font.bold: true
            }

            background: Rectangle {
                radius: 8
                color: resolveBtn.down ? "#15803D" : "#16A34A"
            }

            onClicked: root.resolveRequested(root.disputeId, index)
        }

        Button {
            id: rejectBtn
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            text: qsTr("Reject")

            contentItem: Label {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: rejectBtn.text
                color: "#B91C1C"
                font.pixelSize: 12
                font.bold: true
            }

            background: Rectangle {
                radius: 8
                color: rejectBtn.down ? "#FEE2E2" : "#FEF2F2"
                border.color: "#FCA5A5"
                border.width: 1
            }

            onClicked: root.rejectRequested(root.disputeId, index)
        }
    }
}