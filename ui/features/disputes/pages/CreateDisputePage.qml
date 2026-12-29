import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../utils/NavigationUtils.js" as NavUtils

// Body of the raise-a-dispute flow. The surrounding CreateDisputeScreen owns
// the page chrome (header/back/scroll), so this is plain layout content.
ColumnLayout {
    id: root

    // Assigned by NavUtils.navigateToRaiseDispute
    property string bookingId: ""
    property string propertyImage: ""
    property string propertyLocation: ""
    property string houseName: ""
    property string landlord: ""
    property string hostName: ""
    property string status: ""
    property string bookingDate: ""

    property string issueText: ""
    property string evidenceText: ""
    property string actionError: ""
    property bool submitting: false

    function evidenceUrls() {
        var raw = String(root.evidenceText || "").trim();
        if (raw.length === 0)
            return [];
        var parts = raw.split(/[\n,]+/);
        var urls = [];
        for (var i = 0; i < parts.length; i++) {
            var url = parts[i].trim();
            if (url.length > 0)
                urls.push(url);
        }
        return urls;
    }

    readonly property color primaryColor: "#2563EB"
    readonly property color dangerColor: "#DC2626"
    readonly property color mutedColor: "#6B7280"

    spacing: 14

    Rectangle {
        Layout.fillWidth: true
        visible: root.actionError.length > 0
        implicitHeight: errLabel.implicitHeight + 16
        radius: 8
        color: "#FEF2F2"
        border.color: "#FECACA"

        Label {
            id: errLabel
            anchors.fill: parent
            anchors.margins: 8
            text: root.actionError
            color: root.dangerColor
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: infoCol.implicitHeight + 24
        radius: 12
        color: "#FFFFFF"
        border.color: "#E5E7EB"
        border.width: 1

        ColumnLayout {
            id: infoCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 6

            Label {
                Layout.fillWidth: true
                text: root.houseName.length > 0 ? root.houseName : qsTr("Booking")
                color: "#111827"
                font.pixelSize: 14
                font.bold: true
                elide: Text.ElideRight
            }

            Label {
                Layout.fillWidth: true
                visible: root.propertyLocation.length > 0
                text: root.propertyLocation
                color: root.mutedColor
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }

            Label {
                Layout.fillWidth: true
                visible: root.bookingDate.length > 0
                text: qsTr("Booking: %1").arg(root.bookingDate)
                color: root.mutedColor
                font.pixelSize: 11
            }
        }
    }

    Label {
        Layout.fillWidth: true
        text: qsTr("Describe the problem")
        color: "#111827"
        font.pixelSize: 14
        font.bold: true
    }

    TextArea {
        id: issueField
        Layout.fillWidth: true
        Layout.preferredHeight: 140
        placeholderText: qsTr("Tell us what went wrong (at least 10 characters)")
        text: root.issueText
        onTextChanged: root.issueText = text
        wrapMode: TextEdit.Wrap
    }

    Label {
        Layout.fillWidth: true
        text: qsTr("%1 / 10 minimum").arg(root.issueText.trim().length)
        color: root.issueText.trim().length < 10 ? root.dangerColor : root.mutedColor
        font.pixelSize: 11
    }

    Label {
        Layout.fillWidth: true
        text: qsTr("Evidence links (optional)")
        color: "#111827"
        font.pixelSize: 14
        font.bold: true
    }

    TextArea {
        id: evidenceField
        Layout.fillWidth: true
        Layout.preferredHeight: 90
        placeholderText: qsTr("Paste image or file URLs, one per line (up to 6)")
        text: root.evidenceText
        onTextChanged: root.evidenceText = text
        wrapMode: TextEdit.Wrap
        font.pixelSize: 12
    }

    Label {
        Layout.fillWidth: true
        text: qsTr("Up to 6 links, http(s) URLs only")
        color: root.mutedColor
        font.pixelSize: 11
    }

    Button {
        id: submitBtn
        Layout.fillWidth: true
        Layout.preferredHeight: 46
        enabled: !root.submitting && root.issueText.trim().length >= 10 && root.bookingId.length > 0
        text: root.submitting ? qsTr("Submitting…") : qsTr("Submit dispute")

        contentItem: Label {
            text: submitBtn.text
            color: "#FFFFFF"
            font.pixelSize: 14
            font.bold: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }

        background: Rectangle {
            radius: 10
            color: submitBtn.enabled ? (submitBtn.down ? "#1D4ED8" : "#2563EB") : "#93C5FD"
        }

        onClicked: {
            root.actionError = ""
            var urls = root.evidenceUrls()
            if (urls.length > 6) {
                root.actionError = qsTr("You can attach up to 6 evidence links.")
                return
            }
            for (var i = 0; i < urls.length; i++) {
                if (urls[i].length > 500 || !/^https?:\/\/\S+$/i.test(urls[i])) {
                    root.actionError = qsTr("Each evidence link must be a valid http(s) URL (max 500 characters).")
                    return
                }
            }
            root.submitting = true
            DisputesListViewModel.raiseDispute(root.bookingId, root.issueText.trim(), urls)
        }
    }

    Connections {
        target: DisputesListViewModel

        // Pop only when the API confirms the dispute was created; isLoading is
        // shared with list/respond/resolve operations and cannot signal success.
        function onDisputeCreated(disputeId) {
            if (!root.submitting)
                return
            root.submitting = false
            NavUtils.pop()
        }

        function onDisputeError(error) {
            root.submitting = false
            root.actionError = String(error || qsTr("Failed to raise dispute"))
        }
    }
}
