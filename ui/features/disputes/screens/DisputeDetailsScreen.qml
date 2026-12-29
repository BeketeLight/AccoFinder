import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../components/pages"
import "../../../utils/NavigationUtils.js" as NavUtils
import "../pages"

// Full-screen dispute details pushed on top of DisputesScreen when a dispute is
// tapped (or when a dashboard row/deep link targets a specific dispute id).
// Parties can respond while the case is open; admin adjudication (Resolve /
// Reject) applies the decision through the list page's model and pops back so
// the list reloads with the updated status.
Item {
    id: root

    property string pageTitle: qsTr("Dispute details")
    property bool showHeader: true
    property bool showBack: true

    property var dispute: null
    property var managementModel: null
    property bool canManage: false
    property var decisionHandler: null
    property var respondHandler: null

    readonly property string disputeId: String((root.dispute || {}).disputeId || "")

    signal disputeResolved(var disputeId)
    signal disputeRejected(var disputeId)

    function goBack() { NavUtils.pop() }

    // Keep the open detail page in sync when a response is saved and the model
    // reloads, rather than making the user navigate back and reopen the case.
    function refreshDispute() {
        if (!root.managementModel || root.disputeId.length === 0)
            return
        var updated = root.managementModel.findDispute(root.disputeId)
        if (updated) {
            root.dispute = updated
            detailsPage.actionError = ""
        }
    }

    AppScrollablePage {
        id: scrollPage
        anchors.fill: parent

        DisputeDetailsPage {
            id: detailsPage
            Layout.fillWidth: true
            dispute: root.dispute
            canManage: root.canManage

            onRespondRequested: (id, type, note, amount, evidence) => {
                detailsPage.actionError = ""
                if (typeof root.respondHandler === "function")
                    root.respondHandler(id, type, note, amount, evidence)
            }

            onDecisionRequested: (id, status, resolutionType, amount, notes, releaseFunds) => {
                detailsPage.actionError = ""
                if (typeof root.decisionHandler === "function")
                    root.decisionHandler(id, status, resolutionType, amount, notes, releaseFunds)
                if (status === "Resolved")
                    root.disputeResolved(id)
                else
                    root.disputeRejected(id)
                root.goBack()
            }
        }
    }

    Connections {
        target: root.managementModel
        function onModelReloaded() { root.refreshDispute() }
    }

    Connections {
        target: DisputesListViewModel
        function onDisputeError(error) { detailsPage.actionError = String(error || "") }
    }
}
