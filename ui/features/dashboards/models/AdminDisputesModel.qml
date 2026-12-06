import QtQuick

Item {
    id: root

    // Delegate-facing API preserved. Real data sourced from the C++
    // DisputesListViewModel (DisputeController -> /disputes/ API).
    readonly property alias disputesModel: disputesModelId
    readonly property alias viewModel: viewModelId

    property string statusFilter: "ALL"   // ALL | Open | Resolved | Rejected

    property int openCount: 0
    property int rejectedCount: 0
    property int resolvedCount: 0

    function refresh() {
        var open = 0, rejected = 0, resolved = 0
        for (var i = 0; i < disputesModelId.count; i++) {
            var d = disputesModelId.get(i)
            if (!d) continue
            var s = d.status
            if (s === "Open") open++
            else if (s === "Rejected") rejected++
            else if (s === "Resolved") resolved++
        }
        root.openCount = open
        root.rejectedCount = rejected
        root.resolvedCount = resolved
        applyFilters()
    }

    function applyFilters() {
        viewModelId.clear()
        for (var i = 0; i < disputesModelId.count; i++) {
            var d = disputesModelId.get(i)
            if (!d) continue
            if (root.statusFilter !== "ALL" && d.status !== root.statusFilter)
                continue
            viewModelId.append({
                disputeId: d.disputeId || "", subject: d.subject || "", property: d.property || "",
                client: d.client || "", opened: d.opened || "", status: d.status || "Open",
                detail: d.detail || ""
            })
        }
    }

    function findDispute(disputeId) {
        for (var i = 0; i < disputesModelId.count; i++) {
            var d = disputesModelId.get(i)
            if (!d || d.disputeId !== disputeId) continue
            return { disputeId: d.disputeId, subject: d.subject, property: d.property,
                     client: d.client, opened: d.opened, status: d.status, detail: d.detail }
        }
        return null
    }

    function setStatus(disputeId, status) {
        // Optimistically reflect the new status locally, then persist via the
        // real API when the server confirms the change.
        for (var r = 0; r < disputesModelId.count; r++) {
            var d = disputesModelId.get(r)
            if (!d || d.disputeId !== disputeId) continue
            d.status = status
            disputesModelId.set(r, d)
            break
        }
        var cppModel = DisputesListViewModel.disputesListModel
        var idx = -1
        if (cppModel) {
            var n = cppModel.count
            for (var i = 0; i < n; i++) {
                if (cppModel.at(i).id === disputeId) {
                    idx = i
                    break
                }
            }
        }
        if (idx >= 0)
            DisputesListViewModel.resolveDispute(idx, disputeId, status)
        refresh()
    }

    function mapStatus(raw) {
        if (raw.toLowerCase() === "open") return "Open"
        if (raw.toLowerCase() === "resolved") return "Resolved"
        if (raw.toLowerCase() === "rejected") return "Rejected"
        return "Open"
    }

    ListModel {
        id: disputesModelId
    }

    ListModel {
        id: viewModelId
    }

    function reload() {
        disputesModelId.clear()
        var m = DisputesListViewModel.disputesListModel
        var cppSize = m ? m.count : 0
        for (var i = 0; i < cppSize; i++) {
            var item = m.at(i)
            if (!item) continue
            disputesModelId.append({
                disputeId: item.id, subject: item.issue,
                property: item.bookingId.length > 0 ? "Booking " + item.bookingId : "",
                client: "", opened: "", status: root.mapStatus(item.status),
                detail: item.issue
            })
        }
        root.refresh()
    }

    Connections {
        target: DisputesListViewModel.disputesListModel
        function onCountChanged() { root.reload() }
        function onDataChanged() { root.reload() }
        function onModelReset() { root.reload() }
    }

    // The optimistic row update above is only a hint. If the API rejects the
    // resolve, re-read the authoritative model so the card does not keep
    // showing a status the server never accepted.
    Connections {
        target: DisputesListViewModel
        function onDisputeError(error) { root.reload() }
    }

    Component.onCompleted: {
        DisputesListViewModel.getDisputes()
    }
}
