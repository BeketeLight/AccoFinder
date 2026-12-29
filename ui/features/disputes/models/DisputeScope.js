// Shared role + ownership rules for every dispute surface (admin dashboard,
// agent dashboard, client profile, dispute management screen).
//
// Admins see and manage every dispute. Agents see only disputes raised on their
// own listings, and clients only disputes raised on their own bookings. The
// helpers here are also used by AgentDashboardModel so the dashboard count and
// the management screen can never disagree about what "my disputes" means.

function role() {
    return String(AppSettings ? AppSettings.userType() : "").toUpperCase()
}

function isAdmin() {
    var r = role()
    return r === "ADMIN" || r === "SUPER_ADMIN"
}

function isAgent() {
    return role() === "AGENT"
}

// Only platform admins adjudicate (Resolved / Rejected). Agents and clients
// are parties who can raise disputes, respond with evidence and read details.
function canManage() {
    return isAdmin()
}

// "all" is never granted to a non-admin, even if a caller asks for it.
// "auto" (the default for every entry point that does not pass a scope) means
// role-based scope: admins get all disputes, agents/clients get their own.
function effectiveScope(requested) {
    var s = String(requested || "auto").trim().toLowerCase()
    if (s === "own")
        return "own"
    return isAdmin() ? "all" : "own"
}

function normalizeStatus(value) {
    var s = String(value === undefined || value === null ? "" : value).trim().toLowerCase()
    if (s === "resolved") return "Resolved"
    if (s === "rejected") return "Rejected"
    return "Open"
}

// Human-readable timestamp for reconciliation rows. Unparseable or missing
// values return an empty string rather than "1 Jan 1970".
function formatDate(value) {
    if (value === undefined || value === null || String(value).trim().length === 0)
        return ""
    var d = new Date(String(value))
    if (isNaN(d.getTime()) || d.getTime() <= 0)
        return String(value)
    return Qt.formatDate(d, Qt.locale(), "d MMM yyyy")
           + " · " + Qt.formatTime(d, Qt.locale(), "HH:mm")
}

function propertyIdsOwned() {
    var myId = String(AppSettings.userId())
    var ids = []
    var server = (PropertyViewModel && PropertyViewModel.propertiesForView)
                 ? PropertyViewModel.propertiesForView() : []
    for (var s = 0; s < server.length; s++) {
        var sp = server[s] || {}
        var ownerId = String(sp.ownerId || sp.agentId || "")
        if (ownerId.length > 0 && ownerId !== myId)
            continue
        var id = String(sp.id || "")
        if (id.length > 0)
            ids.push(id)
    }
    return ids
}

function roomBelongsToMe(roomId, ownedIds) {
    if (!roomId)
        return false
    var owned = ownedIds || propertyIdsOwned()
    var rm = RoomViewModel ? RoomViewModel.roomListModel : null
    if (!rm)
        return false
    for (var i = 0; i < rm.count; i++) {
        var row = rm.at(i)
        if (String(row.id) === String(roomId)
                && owned.indexOf(String(row.propertyId)) !== -1)
            return true
    }
    return false
}

// Bookings are polymorphic (Room or Property), so check the room owner for
// room bookings and the property owner directly for whole-property bookings.
function bookingBelongsToMe(bookingId, ownedIds) {
    if (!bookingId)
        return false
    var owned = ownedIds || propertyIdsOwned()
    var bm = BookingViewModel ? BookingViewModel.bookingListModel : null
    if (!bm)
        return false
    for (var i = 0; i < bm.count; i++) {
        var b = bm.at(i)
        if (String(b.bookingId) !== String(bookingId))
            continue
        if (b.roomId && roomBelongsToMe(b.roomId, owned))
            return true
        if (b.propertyId && owned.indexOf(String(b.propertyId)) !== -1)
            return true
    }
    return false
}

function bookingBelongsToClient(bookingId, clientId) {
    if (!bookingId || !clientId)
        return false
    var bm = BookingViewModel ? BookingViewModel.bookingListModel : null
    if (!bm)
        return false
    for (var i = 0; i < bm.count; i++) {
        var b = bm.at(i)
        if (String(b.bookingId) === String(bookingId)
                && String(b.clientId || "") === String(clientId))
            return true
    }
    return false
}

function disputeVisibleToViewer(dispute, scope, ownedIds, myId) {
    if (effectiveScope(scope) === "all")
        return true
    var d = dispute || {}
    var bookingId = String(d.bookingId || "")
    var owner = ownedIds || propertyIdsOwned()
    var viewerId = myId || String(AppSettings.userId())
    if (isAgent())
        return bookingBelongsToMe(bookingId, owner)
    // Clients own the bookings they raised disputes on. Fall back to the
    // dispute's clientId (from the enriched details map) when the booking has
    // not been loaded yet.
    var details = d.details || {}
    if (!bookingBelongsToClient(bookingId, viewerId)
            && String(details.clientId || d.clientId || "") !== String(viewerId))
        return false
    return true
}
