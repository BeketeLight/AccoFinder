import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../properties/components"

// One delegate for every dispute surface:
//   * compact: false -> bordered card used by the management list, with a
//     Details / Review action that opens full reconciliation details.
//   * compact: true  -> plain row used inside the agent dashboard's
//     "Open disputes" section (replaces the old AgentDisputeRowDelegate).
Rectangle {
    id: root

    property string disputeId: ""
    property string subject: ""
    property string bookingId: ""
    property string propertyName: ""
    property string client: ""
    property string status: ""
    property string opened: ""
    property bool compact: false
    property bool canManage: true
    property bool showSeparator: true

    readonly property color primaryColor: "#2563EB"
    readonly property color mutedColor: "#6B7280"
    readonly property color borderColor: "#E5E7EB"
    readonly property bool isOpen: String(status).toLowerCase() === "open"

    signal detailsRequested(var disputeId)

    readonly property string variant: {
        if (String(status).toLowerCase() === "resolved") return "success"
        if (String(status).toLowerCase() === "rejected") return "neutral"
        if (String(status).toLowerCase() === "open") return "danger"
        return "neutral"
    }

    // Fill the whole width available from the parent list deck.
    Layout.fillWidth: true

    // Card: bordered for management list, plain for dashboard row.
    implicitHeight: compact ? dp(56) : dp(100)
    radius: compact ? 0 : 12
    color: compact ? "transparent" : "#FFFFFF"
    border.color: compact ? "transparent" : borderColor
    border.width: compact ? 0 : 1

    // ------------------------------------------------------------------
    // Tap target for compact mode. Declared FIRST so it sits behind the
    // non-interactive content (Labels/Rectangles don't consume clicks),
    // and fills the entire delegate. enabled: compact so it never
    // interferes with the non-compact button.
    // ------------------------------------------------------------------
    MouseArea {
        id: compactTap
        anchors.fill: parent
        enabled: compact
        visible: compact
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.detailsRequested(root.disputeId)
    }

    RowLayout {
        id: cardRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.margins: 6
        spacing: 6

        // Avatar: fixed size, same width for both modes.
        Rectangle {
            Layout.preferredWidth: dp(36)
            Layout.preferredHeight: dp(36)
            Layout.alignment: Qt.AlignVCenter
            radius: dp(18)
            color: variant === "success" ? "#ECFDF5"
                                         : variant === "danger" ? "#FEF2F2" : "#F3F4F6"

            Label {
                anchors.centerIn: parent
                text: compact
                      ? "?"
                      : (client.length > 0 ? client.charAt(0).toUpperCase() : "?")
                color: variant === "success" ? "#166534"
                                             : variant === "danger" ? "#B91C1C" : "#6B7280"
                font.pixelSize: 15
                font.bold: true
            }
        }

        // Details column: subject + booking/property + status info.
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Label {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: subject
                color: "#111827"
                font.pixelSize: 13
                font.bold: true
                elide: Text.ElideRight
            }

            Label {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: compact
                      ? qsTr("Booking %1").arg(bookingId.length > 0 ? bookingId : "—")
                      : ((propertyName.length > 0 ? propertyName : qsTr("Dispute"))
                         + (client.length > 0 ? " · " + client : ""))
                color: mutedColor
                font.pixelSize: 11
                elide: Text.ElideRight
            }

            RowLayout {
                visible: !compact
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 4

                StatusChip {
                    textValue: status.length > 0 ? status : qsTr("Open")
                    variant: variant
                    Layout.maximumWidth: dp(90)
                    Layout.minimumWidth: 0
                }

                Label {
                    visible: opened.length > 0
                    text: opened
                    color: "#9CA3AF"
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                }
            }
        }

        // Status chip: shown only in compact mode (dashboard row).
        StatusChip {
            visible: compact
            textValue: status.length > 0 ? status : qsTr("Open")
            variant: variant
            Layout.maximumWidth: dp(90)
        }

        // Review / Details button: shown only in non-compact mode (management list).
        Button {
            id: reviewButton
            visible: !compact
            Layout.preferredWidth: dp(68)
            Layout.minimumWidth: dp(68)
            Layout.maximumWidth: dp(68)
            Layout.preferredHeight: dp(30)
            Layout.alignment: Qt.AlignVCenter
            padding: 0
            text: canManage && isOpen ? qsTr("Review") : qsTr("Details")

            contentItem: Label {
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: reviewButton.text
                color: primaryColor
                font.pixelSize: 9          // was 8.5 — pixelSize is an int
                font.bold: true
            }

            background: Rectangle {
                radius: dp(15)
                color: reviewButton.down ? "#DBEAFE" : "#EFF6FF"
                border.color: "#BFDBFE"
                border.width: 1
            }

            onClicked: root.detailsRequested(root.disputeId)
        }
    }

    // Separator row under the delegate (visible only in compact mode).
    Rectangle {
        visible: compact && showSeparator
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: borderColor
    }

    // Debug: uncomment to verify the delegate's geometry at runtime.
    // Component.onCompleted: console.log("DisputeDelegate",
    //     "compact=", compact, "w=", width, "h=", height, "id=", disputeId)

    // Helper: device-independent pixel unit.
    function dp(value) {
        return value // QML handles device scaling; keep as logical pixels.
    }
}