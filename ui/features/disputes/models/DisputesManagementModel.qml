import QtQuick
import "./DisputeScope.js" as DisputeScope

// Single reusable model for every dispute management surface (admin, agent,
// client). It:
//   * reads the authoritative C++ DisputesListViewModel (GET /disputes/),
//   * applies role-based visibility (admin: all, agent: own listings,
//     client: own bookings),
//   * joins booking / room / property / payment context so the details dialog
//     has everything required for reconciliation,
//   * exposes status counts and status filtering to the shared page.
Item {
    id: root

    // "auto" | "all" | "own". "all" is only honoured for admins.
    property string scope: "auto"
    readonly property string effectiveScope: DisputeScope.effectiveScope(root.scope)
    readonly property bool canManage: DisputeScope.canManage()
    readonly property bool isAgentScope: DisputeScope.isAgent()

    property string statusFilter: "ALL"   // ALL | Open | Resolved | Rejected

    property int openCount: 0
    property int rejectedCount: 0
    property int resolvedCount: 0
    readonly property int totalCount: disputesModelId.count

    signal modelReloaded()

    readonly property alias disputesModel: disputesModelId
    readonly property alias viewModel: viewModelId

    ListModel { id: disputesModelId }
    ListModel { id: viewModelId }

    function refresh() {
        if (DisputesListViewModel)
            DisputesListViewModel.getDisputes()
        if (BookingViewModel)
            BookingViewModel.fetchBookings()
        if (PaymentsOverviewViewModel && DisputeScope.isAdmin())
            PaymentsOverviewViewModel.refresh()
        ensureContextLoaded()
        reload()
    }

    // Context models are already loaded by the dashboard in normal navigation;
    // fetch them on demand when a screen is reached directly (drawer, deep
    // link, or after a session change).
    function ensureContextLoaded() {
        if (RoomViewModel && RoomViewModel.roomListModel
                && RoomViewModel.roomListModel.count === 0)
            RoomViewModel.loadRooms()

        if (PropertyViewModel) {
            var pvm = PropertyViewModel.propertyListModel
            if (!pvm || pvm.count === 0) {
                if (DisputeScope.isAdmin())
                    PropertyViewModel.getAdminProperties()
                else
                    PropertyViewModel.getProperties()
            }
        }
    }

    function buildLookups() {
        var lookups = { bookings: {}, rooms: {}, properties: {}, payments: {} }
        var i, row

        var bm = BookingViewModel ? BookingViewModel.bookingListModel : null
        for (i = 0; bm && i < bm.count; i++) {
            row = bm.at(i)
            if (row && row.bookingId)
                lookups.bookings[String(row.bookingId)] = row
        }

        var rm = RoomViewModel ? RoomViewModel.roomListModel : null
        for (i = 0; rm && i < rm.count; i++) {
            row = rm.at(i)
            if (row && row.id)
                lookups.rooms[String(row.id)] = row
        }

        var props = (PropertyViewModel && PropertyViewModel.propertiesForView)
                    ? PropertyViewModel.propertiesForView() : []
        for (i = 0; i < props.length; i++) {
            row = props[i] || {}
            var pid = String(row.propertyId || row.id || "")
            if (pid.length > 0)
                lookups.properties[pid] = row
        }

        var pm = PaymentsOverviewViewModel ? PaymentsOverviewViewModel.paymentsModel : null
        for (i = 0; pm && i < pm.count; i++) {
            row = pm.at(i)
            var bid = String(row.bookingId || "")
            if (bid.length > 0)
                lookups.payments[bid] = row
        }
        return lookups
    }

    function reload() {
        disputesModelId.clear()
        var m = DisputesListViewModel ? DisputesListViewModel.disputesListModel : null
        if (!m)
            return

        var lookups = buildLookups()
        var owned = root.effectiveScope === "all" ? [] : DisputeScope.propertyIdsOwned()
        var myId = String(AppSettings.userId())
        var open = 0, rejected = 0, resolved = 0

        for (var i = 0; i < m.count; i++) {
            var d = m.at(i)
            if (!d)
                continue
            if (root.effectiveScope !== "all"
                    && !DisputeScope.disputeVisibleToViewer(d, root.scope, owned, myId))
                continue

            var details = d.details || {}
            var bid = String(d.bookingId || "")
            var booking = lookups.bookings[bid] || {}
            var room = lookups.rooms[String(booking.roomId || details.roomId || "")] || {}
            var property = lookups.properties[
                String(booking.propertyId || room.propertyId || details.propertyId || "")] || {}
            var payment = lookups.payments[bid] || {}
            var status = DisputeScope.normalizeStatus(d.status)
            var location = details.propertyLocation
                           || [property.district, property.village].filter(Boolean).join(", ")
            var ownerName = [property.ownerFirstName, property.ownerSurname]
                            .filter(Boolean).join(" ") || property.landlord || ""

            disputesModelId.append({
                disputeId: String(d.id || ""),
                bookingId: bid,
                subject: String(d.issue || qsTr("Dispute")),
                detail: String(d.issue || ""),
                status: status,
                opened: DisputeScope.formatDate(details.createdAt || booking.bookingDate || ""),
                property: details.propertyTitle || property.title || "",
                propertyLocation: location || "",
                client: details.clientName || booking.clientName || "",
                clientId: String(details.clientId || booking.clientId || ""),
                clientPhone: details.clientPhone || booking.clientPhone || "",
                clientEmail: details.clientEmail || booking.clientEmail || "",
                ownerName: ownerName,
                ownerPhone: property.ownerPhone || property.landlordPhone || "",
                roomType: details.roomType || room.type || "",
                bookingDate: DisputeScope.formatDate(details.bookingDate || booking.bookingDate || ""),
                bookingStatus: details.bookingStatus || booking.status || "",
                bookingAmount: Number(details.bookingAmount !== undefined
                                     ? details.bookingAmount : (booking.amount || 0)),
                paymentId: String(payment.paymentId || ""),
                paymentAmount: Number(payment.amount || 0),
                paymentStatus: String(payment.status || ""),
                paymentMethod: String(payment.method || ""),
                paymentDate: DisputeScope.formatDate(payment.date || ""),
                transactionRef: String(payment.transactionRef || ""),
                resolutionNote: String(details.resolutionNote || ""),
                updatedAt: DisputeScope.formatDate(details.updatedAt || ""),
                raisedByRole: String(details.raisedByRole || ""),
                responseDeadline: DisputeScope.formatDate(details.responseDeadline || ""),
                responseTimedOut: Boolean(details.responseTimedOut),
                fundsHeld: Boolean(details.fundsHeld),
                resolutionType: String(details.resolutionType || "none"),
                resolutionAmount: Number(details.resolutionAmount || 0),
                fundsAction: String(details.fundsAction || "none"),
                manualRefundRequired: Boolean(details.manualRefundRequired),
                resolvedAt: DisputeScope.formatDate(details.resolvedAt || ""),
                evidence: details.evidence || [],
                responses: details.responses || []
            })

            if (status === "Open") open++
            else if (status === "Resolved") resolved++
            else if (status === "Rejected") rejected++
        }

        root.openCount = open
        root.resolvedCount = resolved
        root.rejectedCount = rejected
        applyFilters()
        root.modelReloaded()
    }

    function applyFilters() {
        viewModelId.clear()
        for (var i = 0; i < disputesModelId.count; i++) {
            var d = disputesModelId.get(i)
            if (root.statusFilter !== "ALL" && d.status !== root.statusFilter)
                continue
            viewModelId.append(d)
        }
    }

    function findDispute(disputeId) {
        for (var i = 0; i < disputesModelId.count; i++) {
            var d = disputesModelId.get(i)
            if (d.disputeId === disputeId)
                return d
        }
        return null
    }

    function respond(disputeId, type, note, amount, evidence) {
        if (String(disputeId || "").length === 0 || String(type || "").length === 0)
            return
        var urls = []
        var raw = String(evidence || "").trim()
        if (raw.length > 0) {
            var parts = raw.split(/[\n,]+/)
            for (var i = 0; i < parts.length; i++) {
                var url = parts[i].trim()
                if (url.length > 0)
                    urls.push(url)
            }
        }
        if (DisputesListViewModel)
            DisputesListViewModel.respondToDispute(String(disputeId), String(type),
                                                   String(note || ""), Number(amount || 0), urls)
    }

    function decide(disputeId, status, resolutionType, resolutionAmount, resolutionNotes, releaseFunds) {
        if (!root.canManage || String(disputeId || "").length === 0)
            return
        if (DisputesListViewModel)
            DisputesListViewModel.resolveDispute(-1, String(disputeId), String(status),
                                                 String(resolutionType || "none"),
                                                 Number(resolutionAmount || 0),
                                                 String(resolutionNotes || ""),
                                                 releaseFunds !== false)
    }

    function setStatus(disputeId, status) {
        root.decide(disputeId, status, "none", 0, "", true)
    }

    // C++ list updates often emit several signals for one operation; coalesce
    // them into a single QML mirror rebuild.
    Timer {
        id: reloadTimer
        interval: 60
        repeat: false
        onTriggered: root.reload()
    }

    function scheduleReload() {
        reloadTimer.restart()
    }

    Connections {
        target: DisputesListViewModel ? DisputesListViewModel.disputesListModel : null
        function onModelReset() { root.scheduleReload() }
        function onCountChanged() { root.scheduleReload() }
        function onRowsInserted() { root.scheduleReload() }
        function onRowsRemoved() { root.scheduleReload() }
        function onDataChanged() { root.scheduleReload() }
    }

    Connections {
        target: DisputesListViewModel
        function onDisputeError(error) { root.scheduleReload() }
    }

    Connections {
        target: BookingViewModel ? BookingViewModel.bookingListModel : null
        function onModelReset() { root.scheduleReload() }
        function onCountChanged() { root.scheduleReload() }
        function onDataChanged() { root.scheduleReload() }
    }

    Connections {
        target: RoomViewModel ? RoomViewModel.roomListModel : null
        function onModelReset() { root.scheduleReload() }
        function onCountChanged() { root.scheduleReload() }
        function onDataChanged() { root.scheduleReload() }
    }

    Connections {
        target: PropertyViewModel ? PropertyViewModel.propertyListModel : null
        function onModelReset() { root.scheduleReload() }
        function onCountChanged() { root.scheduleReload() }
        function onDataChanged() { root.scheduleReload() }
    }

    Connections {
        target: PaymentsOverviewViewModel ? PaymentsOverviewViewModel.paymentsModel : null
        function onModelReset() { root.scheduleReload() }
        function onCountChanged() { root.scheduleReload() }
        function onDataChanged() { root.scheduleReload() }
    }
}
