import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../components/pages"
import "../../../components/navigations"
import "../../../utils/NavigationUtils.js" as NavUtils
import "../../../utils/Utils.js" as Utils
import "../pages"
import "../models/DisputeScope.js" as DisputeScope

// The single dispute screen for every role. Admins see all disputes with full
// reconciliation details; agents see only disputes raised on their own
// listings; clients see only disputes on their own bookings (read-only).
// `scope` and `initialDisputeId` let dashboard stat cards, activity rows and
// drawers reuse this exact screen and jump straight to a dispute's details.
Item {
    id: root

    property string pageTitle: DisputeScope.isAdmin()
                               ? qsTr("Dispute Management")
                               : qsTr("Open disputes")
    property bool showHeader: true
    property bool showBack: true

    // "auto" | "all" | "own". "all" is honoured only for admins.
    property string scope: "auto"
    property string initialDisputeId: ""

    property Component rightComponentAction: Component {
        AppNotificationBell {
            notificationScreen: Qt.resolvedUrl("../../notifications/screens/NotificationsScreen.qml")
            notificationRole: Utils.notificationRoleForViewer()
        }
    }

    signal disputeResolved(var disputeId)
    signal disputeRejected(var disputeId)

    function goBack() { NavUtils.pop() }

    property bool refreshing: false
    property bool loading: false
    property double _refreshStart: 0
    property int _minVisible: 600

    readonly property bool busy: DisputesListViewModel.isLoading
                                 || BookingViewModel.isLoading
                                 || RoomViewModel.isLoading
                                 || PropertyViewModel.isLoading

    Timer {
        id: hideLoaderTimer
        interval: root._minVisible
        repeat: false
        onTriggered: root.loading = false
    }

    function refresh() {
        if (root.refreshing || root.loading)
            return
        root._refreshStart = Date.now()
        root.refreshing = true
        root.loading = true
        disputesPage.refresh()
    }

    function onRequestsSettled() {
        if (root.busy)
            return
        root.refreshing = false
        var elapsed = Date.now() - root._refreshStart
        var remain = root._minVisible - elapsed
        if (remain > 0) {
            hideLoaderTimer.interval = remain
            hideLoaderTimer.restart()
        } else {
            hideLoaderTimer.stop()
            root.loading = false
        }
    }

    AppScrollablePage {
        id: scrollPage
        anchors.fill: parent
        pullEnabled: true
        refreshing: root.refreshing
        loading: root.loading || root.refreshing
        onRefreshRequested: root.refresh()

        DisputesManagementPage {
            id: disputesPage
            Layout.fillWidth: true
            scope: root.scope
            initialDisputeId: root.initialDisputeId

            onDisputeResolved: (disputeId) => root.disputeResolved(disputeId)
            onDisputeRejected: (disputeId) => root.disputeRejected(disputeId)
        }
    }

    Component.onCompleted: root.refresh()

    Connections {
        target: DisputesListViewModel
        function onIsLoadingChanged(loading) { root.onRequestsSettled() }
    }

    Connections {
        target: BookingViewModel
        function onIsLoadingChanged(loading) { root.onRequestsSettled() }
    }

    Connections {
        target: RoomViewModel
        function onIsLoadingChanged(loading) { root.onRequestsSettled() }
    }

    Connections {
        target: PropertyViewModel
        function onIsLoadingChanged(loading) { root.onRequestsSettled() }
    }
}
