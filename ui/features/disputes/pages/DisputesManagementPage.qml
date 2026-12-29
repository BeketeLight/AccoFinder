import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../components/indicators"
import "../../../utils/NavigationUtils.js" as NavUtils
import "../../properties/components"
import "../delegates"
import "../models"

// Shared dispute management page used by admins, agents and clients. The scope
// ("auto" | "all" | "own") decides which disputes are visible and whether the
// viewer can resolve/reject them; "all" is only honoured for admins.
Item {
    id: root

    property string scope: "auto"
    property string initialDisputeId: ""
    property bool canManage: root.disputesModel.canManage

    property DisputesManagementModel disputesModel: DisputesManagementModel {
        scope: root.scope
    }

    signal disputeResolved(var disputeId)
    signal disputeRejected(var disputeId)

    implicitWidth: 400
    implicitHeight: contentColumn.implicitHeight

    readonly property color primaryColor: "#2563EB"
    readonly property color successColor: "#16A34A"
    readonly property color dangerColor: "#DC2626"
    readonly property color mutedColor: "#6B7280"

    readonly property string scopeHint: root.disputesModel.isAgentScope
                                        ? qsTr("Disputes raised on your listings")
                                        : root.disputesModel.canManage
                                          ? qsTr("All disputes across the platform")
                                          : qsTr("Disputes you raised")

    function refresh() { root.disputesModel.refresh() }

    // Used by the dispute cards, admin dashboard stat card / activity rows and
    // agent dashboard rows: push the dedicated full-screen details page for
    // this dispute's reconciliation details.
    function openDetails(disputeId) {
        var id = String(disputeId || "")
        if (id.length === 0)
            return
        var d = root.disputesModel.findDispute(id)
        if (!d)
            return
        var detailsUrl = Qt.resolvedUrl("../screens/DisputeDetailsScreen.qml")
        // Defer so a deep link firing during Component.onCompleted cannot push
        // onto the StackView while DisputesScreen itself is still being pushed.
        Qt.callLater(function () {
            NavUtils.push(detailsUrl, {
                dispute: d,
                managementModel: root.disputesModel,
                canManage: root.canManage,
                decisionHandler: function (id, status, resolutionType, amount, notes, releaseFunds) {
                    root.handleDecision(id, status, resolutionType, amount, notes, releaseFunds)
                },
                respondHandler: function (id, type, note, amount, evidence) {
                    root.handleRespond(id, type, note, amount, evidence)
                }
            })
        })
    }

    function handleDecision(disputeId, status, resolutionType, amount, notes, releaseFunds) {
        root.disputesModel.decide(disputeId, status, resolutionType, amount, notes, releaseFunds)
        if (status === "Resolved")
            root.disputeResolved(disputeId)
        else
            root.disputeRejected(disputeId)
    }

    function handleRespond(disputeId, type, note, amount, evidence) {
        root.disputesModel.respond(disputeId, type, note, amount, evidence)
    }

    property bool _initialDetailsOpened: false

    // A deep link may arrive before the backend has answered; open the target
    // dispute as soon as it shows up in the loaded model (once only).
    function tryOpenInitialDetails() {
        if (root._initialDetailsOpened || root.initialDisputeId.length === 0)
            return
        if (root.disputesModel.findDispute(root.initialDisputeId)) {
            root._initialDetailsOpened = true
            root.openDetails(root.initialDisputeId)
        }
    }

    Connections {
        target: root.disputesModel
        function onTotalCountChanged() { root.tryOpenInitialDetails() }
    }

    ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 14

        Label {
            Layout.fillWidth: true
            text: root.scopeHint
            color: root.mutedColor
            font.pixelSize: 12
            wrapMode: Text.WordWrap
        }

        StatSummaryBar {
            Layout.fillWidth: true
            model: [
                { value: String(root.disputesModel.openCount), label: qsTr("Open"), color: root.dangerColor },
                { value: String(root.disputesModel.rejectedCount), label: qsTr("Rejected"), color: root.mutedColor },
                { value: String(root.disputesModel.resolvedCount), label: qsTr("Resolved"), color: root.successColor }
            ]
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { key: "ALL", label: qsTr("All") },
                    { key: "Open", label: qsTr("Open") },
                    { key: "Resolved", label: qsTr("Resolved") },
                    { key: "Rejected", label: qsTr("Rejected") }
                ]

                delegate: Button {
                    id: filterPill
                    required property var model
                    readonly property bool isCurrent: root.disputesModel.statusFilter === filterPill.model.key
                    implicitHeight: 35
                    padding: 0

                    contentItem: Label {
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: filterPill.model.label
                        color: parent.isCurrent ? "#FFFFFF" : "#374151"
                        font.pixelSize: 11
                        font.bold: true
                    }

                    background: Rectangle {
                        radius: 15
                        color: parent.isCurrent ? root.primaryColor : "#FFFFFF"
                        border.color: parent.isCurrent ? root.primaryColor : "#E5E7EB"
                    }

                    onClicked: {
                        root.disputesModel.statusFilter = filterPill.model.key
                        root.disputesModel.applyFilters()
                    }
                }
            }
        }

        Repeater {
            model: root.disputesModel.viewModel

            delegate: DisputeCardDelegate {
                disputeId: model.disputeId
                subject: model.subject
                bookingId: model.bookingId
                propertyName: model.property
                client: model.client
                status: model.status
                opened: model.opened
                canManage: root.canManage
                onDetailsRequested: (id) => root.openDetails(id)
            }
        }

        AppEmptyState {
            visible: root.disputesModel.viewModel.count === 0
            Layout.fillWidth: true
            Layout.topMargin: 8
            iconSource: "qrc:/ui/assets/disputes-icon.svg"
            iconBgColor: "#FEF2F2"
            iconBorderColor: "#FECACA"
            title: qsTr("No disputes in this view")
            subtitle: root.scopeHint
        }
    }

    Component.onCompleted: root.tryOpenInitialDetails()
}
