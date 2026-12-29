import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../utils/Utils.js" as Utils
import "../../properties/components"
import "../components"

// Full dispute + reconciliation details for admins and agents (and read-only
// details for clients). Shown by DisputeDetailsScreen after tapping a dispute
// in the list or following a deep link to a specific dispute id.
Item {
    id: root

    property var dispute: null
    property bool canManage: false
    property string actionError: ""

    // Normalise the dispute so every reconciliation field is always a defined
    // value, even when the page is fed a partial payload.
    readonly property var d: {
        var base = {
            disputeId: "", bookingId: "", subject: "", detail: "", status: "",
            opened: "", property: "", propertyLocation: "", client: "",
            clientPhone: "", clientEmail: "", ownerName: "", ownerPhone: "",
            roomType: "", bookingDate: "", bookingStatus: "", bookingAmount: 0,
            paymentId: "", paymentAmount: 0, paymentStatus: "", paymentMethod: "",
            paymentDate: "", transactionRef: "", resolutionNote: "", updatedAt: "",
            raisedByRole: "", responseDeadline: "", responseTimedOut: false,
            fundsHeld: false, resolutionType: "none", resolutionAmount: 0,
            fundsAction: "none", manualRefundRequired: false, resolvedAt: "",
            evidence: [], responses: []
        }
        var src = root.dispute || {}
        for (var key in src)
            base[key] = src[key]
        return base
    }
    readonly property bool isOpen: String(d.status || "").toLowerCase() === "open"
    readonly property int responseCount: (d.responses || []).length
    readonly property int evidenceCount: (d.evidence || []).length

    signal decisionRequested(var disputeId, var status, var resolutionType,
                             var resolutionAmount, var resolutionNotes, var releaseFunds)
    signal respondRequested(var disputeId, var type, var note, var amount, var evidence)

    function statusVariant(status) {
        var s = String(status || "").toLowerCase()
        if (s === "resolved") return "success"
        if (s === "rejected") return "neutral"
        return "danger"
    }

    function responseTypeLabel(type) {
        var t = String(type || "")
        if (t === "accept") return qsTr("Accepted claim")
        if (t === "reject") return qsTr("Rejected claim")
        if (t === "counter_evidence") return qsTr("Counter-evidence")
        if (t === "settlement_offer") return qsTr("Settlement offer")
        return t
    }

    function resolutionTypeLabel(type) {
        var t = String(type || "none")
        if (t === "refund_full") return qsTr("Full refund")
        if (t === "refund_partial") return qsTr("Partial refund")
        if (t === "compensation") return qsTr("Compensation")
        if (t === "deduction") return qsTr("Deduction")
        return qsTr("No financial adjustment")
    }

    function fundsActionLabel(action) {
        var a = String(action || "none")
        if (a === "released") return qsTr("Funds released")
        if (a === "refund_recorded") return qsTr("Refund recorded")
        if (a === "manual_settlement") return qsTr("Manual settlement required")
        if (a === "held") return qsTr("Funds remain held")
        return qsTr("No fund action")
    }

    function safeLink(url, caption) {
        var safe = String(url || "").replace(/&/g, "&amp;").replace(/"/g, "&quot;")
        var text = String(caption || "").trim()
        if (text.length === 0)
            text = qsTr("Open evidence")
        return "<a href=\"" + safe + "\">" + text.replace(/</g, "&lt;").replace(/>/g, "&gt;") + "</a>"
    }

    implicitWidth: 400
    implicitHeight: contentColumn.implicitHeight

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 14

        // Header: subject, status and opened/ID metadata
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: headerCol.implicitHeight + 32
            radius: 14
            color: "#FFFFFF"
            border.color: "#E2E8F0"
            border.width: 1

            ColumnLayout {
                id: headerCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Label {
                        Layout.fillWidth: true
                        text: root.d.subject || qsTr("Dispute details")
                        font.pixelSize: 17
                        font.bold: true
                        color: "#0F172A"
                        wrapMode: Text.WordWrap
                    }

                    StatusChip {
                        textValue: root.d.status || qsTr("Open")
                        variant: root.statusVariant(root.d.status)
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: root.d.opened.length > 0 || root.d.disputeId.length > 0
                    text: [root.d.opened, root.d.disputeId.length > 0
                           ? qsTr("ID: %1").arg(root.d.disputeId) : ""]
                          .filter(Boolean).join("  ·  ")
                    font.pixelSize: 11
                    color: "#64748B"
                    elide: Text.ElideRight
                }
            }
        }

        // Issue / description
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            Label {
                text: qsTr("Issue reported")
                font.pixelSize: 12
                font.bold: true
                color: "#334155"
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: issueLabel.implicitHeight + 20
                radius: 10
                color: "#FEF2F2"
                border.color: "#FECACA"
                border.width: 1

                Label {
                    id: issueLabel
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 10
                    text: root.d.detail || root.d.subject || qsTr("No description provided.")
                    font.pixelSize: 12
                    color: "#7F1D1D"
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Case progress: response window, fund hold and decision summary
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            SectionHeader {
                Layout.fillWidth: true
                title: qsTr("Case progress")
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: progressCol.implicitHeight + 24
                radius: 12
                color: "#F8FAFC"
                border.color: "#E5E7EB"
                border.width: 1

                ColumnLayout {
                    id: progressCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 8

                    Flow {
                        Layout.fillWidth: true
                        spacing: 6

                        StatusChip {
                            visible: root.isOpen
                            textValue: root.d.responseTimedOut
                                       ? qsTr("Response window passed")
                                       : qsTr("Awaiting response")
                            variant: root.d.responseTimedOut ? "warning" : "info"
                        }
                        StatusChip {
                            visible: root.d.fundsHeld
                            textValue: qsTr("Funds held")
                            variant: "warning"
                        }
                        StatusChip {
                            visible: root.d.manualRefundRequired
                            textValue: qsTr("Manual settlement required")
                            variant: "warning"
                        }
                    }

                    DisputeDetailLine {
                        visible: root.d.raisedByRole.length > 0
                        label: qsTr("Raised by")
                        value: root.d.raisedByRole
                    }
                    DisputeDetailLine {
                        visible: root.d.responseDeadline.length > 0 && root.isOpen
                        label: qsTr("Response by")
                        value: root.d.responseDeadline
                    }
                    DisputeDetailLine {
                        visible: root.responseCount > 0
                        label: qsTr("Responses")
                        value: String(root.responseCount)
                    }
                    DisputeDetailLine {
                        visible: !root.isOpen
                        label: qsTr("Decision")
                        value: root.resolutionTypeLabel(root.d.resolutionType)
                    }
                    DisputeDetailLine {
                        visible: !root.isOpen && Number(root.d.resolutionAmount || 0) > 0
                        label: qsTr("Amount")
                        value: Utils.formatCurrency(root.d.resolutionAmount)
                    }
                    DisputeDetailLine {
                        visible: !root.isOpen && root.d.fundsAction.length > 0
                        label: qsTr("Funds")
                        value: root.fundsActionLabel(root.d.fundsAction)
                    }
                    DisputeDetailLine {
                        visible: root.d.resolvedAt.length > 0
                        label: qsTr("Decided at")
                        value: root.d.resolvedAt
                    }
                }
            }
        }

        // Evidence supplied by either party
        ColumnLayout {
            visible: root.evidenceCount > 0
            Layout.fillWidth: true
            spacing: 6

            SectionHeader {
                Layout.fillWidth: true
                title: qsTr("Evidence (%1)").arg(root.evidenceCount)
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: evidenceCol.implicitHeight + 24
                radius: 12
                color: "#FFFFFF"
                border.color: "#E2E8F0"
                border.width: 1

                ColumnLayout {
                    id: evidenceCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 6

                    Repeater {
                        model: root.d.evidence || []

                        delegate: Text {
                            required property var modelData
                            Layout.fillWidth: true
                            text: root.safeLink(modelData.url,
                                                 modelData.caption || modelData.url)
                            textFormat: Text.StyledText
                            font.pixelSize: 11
                            color: "#2563EB"
                            linkColor: "#2563EB"
                            wrapMode: Text.WordWrap
                            onLinkActivated: (link) => Qt.openUrlExternally(link)
                        }
                    }
                }
            }
        }

        // Other-party responses in chronological order
        ColumnLayout {
            visible: root.responseCount > 0
            Layout.fillWidth: true
            spacing: 6

            SectionHeader {
                Layout.fillWidth: true
                title: qsTr("Responses (%1)").arg(root.responseCount)
            }

            Repeater {
                model: root.d.responses || []

                delegate: Rectangle {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    implicitHeight: responseCol.implicitHeight + 20
                    radius: 10
                    color: "#FFFFFF"
                    border.color: "#E2E8F0"
                    border.width: 1

                    ColumnLayout {
                        id: responseCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.margins: 10
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Label {
                                Layout.fillWidth: true
                                text: root.responseTypeLabel(modelData.type)
                                      + (modelData.responderRole
                                         ? " · " + modelData.responderRole : "")
                                font.pixelSize: 11
                                font.bold: true
                                color: "#1E293B"
                                wrapMode: Text.WordWrap
                            }
                            Label {
                                text: modelData.createdAt || ""
                                font.pixelSize: 10
                                color: "#64748B"
                            }
                        }

                        Label {
                            visible: String(modelData.note || "").length > 0
                            Layout.fillWidth: true
                            text: modelData.note
                            font.pixelSize: 11
                            color: "#334155"
                            wrapMode: Text.WordWrap
                        }

                        Label {
                            visible: Number(modelData.amount || 0) > 0
                            Layout.fillWidth: true
                            text: qsTr("Offer: %1").arg(Utils.formatCurrency(modelData.amount))
                            font.pixelSize: 11
                            font.bold: true
                            color: "#1D4ED8"
                        }

                        Repeater {
                            model: modelData.evidence || []

                            delegate: Text {
                                required property var modelData
                                Layout.fillWidth: true
                                text: root.safeLink(modelData, modelData)
                                textFormat: Text.StyledText
                                font.pixelSize: 10
                                linkColor: "#2563EB"
                                wrapMode: Text.WordWrap
                                onLinkActivated: (link) => Qt.openUrlExternally(link)
                            }
                        }
                    }
                }
            }
        }

        // Reconciliation details
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6

            SectionHeader {
                Layout.fillWidth: true
                title: qsTr("Reconciliation details")
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: reconCol.implicitHeight + 24
                radius: 12
                color: "#F8FAFC"
                border.color: "#E5E7EB"
                border.width: 1

                ColumnLayout {
                    id: reconCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 6

                    DisputeDetailLine {
                        label: qsTr("Booking")
                        value: root.d.bookingId.length > 0
                               ? root.d.bookingId : qsTr("Not linked")
                    }
                    DisputeDetailLine {
                        visible: root.d.property.length > 0
                        label: qsTr("Property")
                        value: root.d.property
                    }
                    DisputeDetailLine {
                        visible: root.d.propertyLocation.length > 0
                        label: qsTr("Location")
                        value: root.d.propertyLocation
                    }
                    DisputeDetailLine {
                        visible: root.d.roomType.length > 0
                        label: qsTr("Room type")
                        value: root.d.roomType
                    }
                    DisputeDetailLine {
                        visible: root.d.client.length > 0
                        label: qsTr("Client")
                        value: root.d.client
                    }
                    DisputeDetailLine {
                        visible: root.d.clientPhone.length > 0
                        label: qsTr("Client phone")
                        value: root.d.clientPhone
                    }
                    DisputeDetailLine {
                        visible: root.d.clientEmail.length > 0
                        label: qsTr("Client email")
                        value: root.d.clientEmail
                    }
                    DisputeDetailLine {
                        visible: root.d.ownerName.length > 0
                        label: qsTr("Listing owner")
                        value: root.d.ownerName
                    }
                    DisputeDetailLine {
                        visible: root.d.ownerPhone.length > 0
                        label: qsTr("Owner phone")
                        value: root.d.ownerPhone
                    }
                    DisputeDetailLine {
                        visible: root.d.bookingDate.length > 0
                        label: qsTr("Booking date")
                        value: root.d.bookingDate
                    }
                    DisputeDetailLine {
                        visible: root.d.bookingStatus.length > 0
                        label: qsTr("Booking status")
                        value: root.d.bookingStatus
                    }
                    DisputeDetailLine {
                        visible: Number(root.d.bookingAmount || 0) > 0
                        label: qsTr("Booking amount")
                        value: Utils.formatCurrency(root.d.bookingAmount)
                    }

                    Rectangle {
                        visible: paymentCol.visible
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        Layout.bottomMargin: 4
                        Layout.preferredHeight: 1
                        color: "#E5E7EB"
                    }

                    ColumnLayout {
                        id: paymentCol
                        visible: root.d.paymentId.length > 0
                                  || root.d.paymentStatus.length > 0
                                  || Number(root.d.paymentAmount || 0) > 0
                        Layout.fillWidth: true
                        spacing: 6

                        Label {
                            text: qsTr("Payment")
                            font.pixelSize: 12
                            font.bold: true
                            color: "#334155"
                        }
                        DisputeDetailLine {
                            visible: root.d.paymentId.length > 0
                            label: qsTr("Payment ID")
                            value: root.d.paymentId
                        }
                        DisputeDetailLine {
                            visible: Number(root.d.paymentAmount || 0) > 0
                            label: qsTr("Amount paid")
                            value: Utils.formatCurrency(root.d.paymentAmount)
                        }
                        DisputeDetailLine {
                            visible: root.d.paymentStatus.length > 0
                            label: qsTr("Payment status")
                            value: root.d.paymentStatus
                        }
                        DisputeDetailLine {
                            visible: root.d.paymentMethod.length > 0
                            label: qsTr("Method")
                            value: root.d.paymentMethod
                        }
                        DisputeDetailLine {
                            visible: root.d.transactionRef.length > 0
                            label: qsTr("Transaction ref")
                            value: root.d.transactionRef
                        }
                        DisputeDetailLine {
                            visible: root.d.paymentDate.length > 0
                            label: qsTr("Paid at")
                            value: root.d.paymentDate
                        }
                    }

                    DisputeDetailLine {
                        visible: root.d.resolutionNote.length > 0
                        label: qsTr("Resolution note")
                        value: root.d.resolutionNote
                    }
                    DisputeDetailLine {
                        visible: root.d.updatedAt.length > 0
                        label: qsTr("Last updated")
                        value: root.d.updatedAt
                    }
                }
            }
        }

        // Inline error surfaced by DisputesListViewModel.disputeError
        Rectangle {
            visible: root.actionError.length > 0
            Layout.fillWidth: true
            implicitHeight: errLabel.implicitHeight + 16
            radius: 8
            color: "#FEF2F2"
            border.color: "#FECACA"
            border.width: 1

            Label {
                id: errLabel
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 8
                text: root.actionError
                font.pixelSize: 11
                color: "#B91C1C"
                wrapMode: Text.WordWrap
            }
        }

        // Response form: either party can reply while the dispute is open.
        // Silence never auto-decides; it only marks the SLA as passed.
        ColumnLayout {
            id: responseForm
            visible: root.isOpen && root.d.disputeId.length > 0
            Layout.fillWidth: true
            spacing: 8

            SectionHeader {
                Layout.fillWidth: true
                title: qsTr("Respond to this dispute")
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: responseFormCol.implicitHeight + 24
                radius: 12
                color: "#FFFFFF"
                border.color: "#E2E8F0"
                border.width: 1

                ColumnLayout {
                    id: responseFormCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 8

                    Label {
                        text: qsTr("Response type")
                        font.pixelSize: 11
                        font.bold: true
                        color: "#334155"
                    }

                    ComboBox {
                        id: responseTypeCombo
                        Layout.fillWidth: true
                        textRole: "label"
                        model: [
                            { label: qsTr("Accept claim"), value: "accept" },
                            { label: qsTr("Reject claim"), value: "reject" },
                            { label: qsTr("Counter-evidence"), value: "counter_evidence" },
                            { label: qsTr("Settlement offer"), value: "settlement_offer" }
                        ]
                    }

                    TextArea {
                        id: responseNoteField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 88
                        placeholderText: qsTr("Explain your response or attach context…")
                        wrapMode: TextEdit.Wrap
                        font.pixelSize: 12
                    }

                    TextField {
                        id: responseAmountField
                        visible: responseTypeCombo.currentIndex === 3
                        Layout.fillWidth: true
                        placeholderText: qsTr("Settlement amount")
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: 0; decimals: 2 }
                        font.pixelSize: 12
                    }

                    TextField {
                        id: responseEvidenceField
                        Layout.fillWidth: true
                        placeholderText: qsTr("Evidence image URL (optional, comma-separated)")
                        font.pixelSize: 12
                    }

                    Button {
                        id: submitResponseBtn
                        Layout.fillWidth: true
                        Layout.preferredHeight: 42
                        enabled: !DisputesListViewModel.isLoading
                                 && responseNoteField.text.trim().length >= 3
                        text: qsTr("Submit response")

                        contentItem: Label {
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: submitResponseBtn.text
                            color: "#FFFFFF"
                            font.pixelSize: 13
                            font.bold: true
                        }

                        background: Rectangle {
                            radius: 8
                            color: submitResponseBtn.enabled
                                   ? (submitResponseBtn.down ? "#1D4ED8" : "#2563EB")
                                   : "#93C5FD"
                        }

                        onClicked: root.respondRequested(
                            root.d.disputeId,
                            responseTypeCombo.model[responseTypeCombo.currentIndex].value,
                            responseNoteField.text,
                            Number(responseAmountField.text || 0),
                            responseEvidenceField.text)
                    }
                }
            }
        }

        // Platform-only adjudication: admin records the resolution type,
        // amount and notes, and decides whether to release held funds.
        ColumnLayout {
            id: decisionForm
            visible: root.canManage && root.isOpen && root.d.disputeId.length > 0
            Layout.fillWidth: true
            spacing: 8

            SectionHeader {
                Layout.fillWidth: true
                title: qsTr("Platform decision (admin)")
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: decisionFormCol.implicitHeight + 24
                radius: 12
                color: "#FFFFFF"
                border.color: "#E2E8F0"
                border.width: 1

                ColumnLayout {
                    id: decisionFormCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 12
                    spacing: 8

                    readonly property bool amountRequired: resolutionCombo.currentIndex >= 2

                    Label {
                        text: qsTr("Resolution")
                        font.pixelSize: 11
                        font.bold: true
                        color: "#334155"
                    }

                    ComboBox {
                        id: resolutionCombo
                        Layout.fillWidth: true
                        textRole: "label"
                        model: [
                            { label: qsTr("No financial adjustment"), value: "none" },
                            { label: qsTr("Full refund"), value: "refund_full" },
                            { label: qsTr("Partial refund"), value: "refund_partial" },
                            { label: qsTr("Compensation"), value: "compensation" },
                            { label: qsTr("Deduction"), value: "deduction" }
                        ]
                    }

                    TextField {
                        id: resolutionAmountField
                        visible: decisionFormCol.amountRequired
                        Layout.fillWidth: true
                        placeholderText: qsTr("Resolution amount")
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        validator: DoubleValidator { bottom: 0; decimals: 2 }
                        font.pixelSize: 12
                    }

                    TextArea {
                        id: resolutionNotesField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 88
                        placeholderText: qsTr("Decision notes shared with both parties…")
                        wrapMode: TextEdit.Wrap
                        font.pixelSize: 12
                    }

                    CheckBox {
                        id: releaseFundsCheck
                        Layout.fillWidth: true
                        checked: true
                        text: qsTr("Release held funds on decision")
                        font.pixelSize: 11
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Button {
                            id: rejectBtn
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            enabled: !DisputesListViewModel.isLoading
                                     && !decisionFormCol.amountRequired
                            text: qsTr("Reject")

                            contentItem: Label {
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: rejectBtn.text
                                color: "#B91C1C"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            background: Rectangle {
                                radius: 8
                                color: rejectBtn.down ? "#FEE2E2" : "#FEF2F2"
                                border.color: "#FECACA"
                                border.width: 1
                            }

                            onClicked: root.decisionRequested(
                                root.d.disputeId, "Rejected",
                                resolutionCombo.model[resolutionCombo.currentIndex].value,
                                Number(resolutionAmountField.text || 0),
                                resolutionNotesField.text,
                                releaseFundsCheck.checked)
                        }

                        Button {
                            id: resolveBtn
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            enabled: !DisputesListViewModel.isLoading
                                     && (!decisionFormCol.amountRequired
                                         || Number(resolutionAmountField.text || 0) > 0)
                            text: qsTr("Resolve")

                            contentItem: Label {
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: resolveBtn.text
                                color: "#FFFFFF"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            background: Rectangle {
                                radius: 8
                                color: resolveBtn.enabled
                                       ? (resolveBtn.down ? "#15803D" : "#16A34A")
                                       : "#86EFAC"
                            }

                            onClicked: root.decisionRequested(
                                root.d.disputeId, "Resolved",
                                resolutionCombo.model[resolutionCombo.currentIndex].value,
                                Number(resolutionAmountField.text || 0),
                                resolutionNotesField.text,
                                releaseFundsCheck.checked)
                        }
                    }
                }
            }
        }
    }

    property bool _formsReady: false

    // A refreshed dispute snapshot (e.g. after submitting a response) clears
    // the forms; a failed request leaves the text in place so it can be retried.
    onDChanged: {
        if (!root._formsReady)
            return
        responseNoteField.text = ""
        responseAmountField.text = ""
        responseEvidenceField.text = ""
        resolutionAmountField.text = ""
        resolutionNotesField.text = ""
    }

    Component.onCompleted: root._formsReady = true
}
