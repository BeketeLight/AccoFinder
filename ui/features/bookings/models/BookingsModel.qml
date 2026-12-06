import QtQuick 2.15
import "../../../utils/Utils.js" as Utils

Item {
    id: root
    property bool joining: false
    property bool initialLoadDone: false
    property string bookingId: ""
    readonly property bool loading: (BookingViewModel && BookingViewModel.isLoading)
                                    || root.joining

    // Bookings is a cached root tab. Do not clear/re-append the QML mirror
    // while another tab is visible or while the current list is being flicked.
    property bool refreshAllowed: true
    readonly property bool canRebuild: root.refreshAllowed && Utils.isPageActive(root)
    property bool _reloadPending: false
    // Backend Enum Constants
    readonly property var bookingStatus: Object.freeze({
        PENDING_PAYMENT: 'Pending payment',
        PAYMENT_PROCESSING: 'Payment processing',
        CONFIRMED: 'Confirmed',
        EXPIRED: 'Expired',
        CANCELLED: 'Cancelled',
        PAYMENT_FAILED: 'Payment failed',
        PENDING: 'Pending' // legacy compatibility
    })

    // Filtering API matching UI tabs: "All", "Pending", "Confirmed", "Paid", "Cancelled"
    property string statusFilter: "All"
    property string searchText: ""
    property int resultCount: 0
    property int totalCount: 0
    property int pendingPaymentCount: 0
    property int confirmedCount: 0
    property int cancelledCount: 0

    readonly property alias bookingsModel: bookingsModelId
    readonly property alias filterChipsModel: filterChipsModelId

    ListModel {
        id: bookingsModelId
    }


    // Updated Filter Chips to reflect the actual backend status names
    ListModel {
        id: filterChipsModelId
        ListElement { label: "All" }
        ListElement { label: "Pending Payment" }
        ListElement { label: "Confirmed" } // Updated from "Approved" to align with BookingStatus
        ListElement { label: "Cancelled" }
    }
    //Looping and summing up statuses
    function updateStatusCount(){
        var total = 0
        var pendingPayment = 0
        var confirmed = 0
        var cancelled = 0

        for(var i = 0; i < bookingsModelId.count; i++){
            var status = String(bookingsModelId.get(i).status || "").trim().toUpperCase()
            total++

            switch(status){
            //Payment window----Anything related to payment before window expires will be counted a Pending_payment
            case "PENDING PAYMENT":
            case "PAYMENT PROCESSING":
            case "PAYMENT FAILED":
            case "PENDING":
                pendingPayment++
                break

            case "CONFIRMED":
            case "PAID":
                confirmed++
                break

            case "CANCELLED":
            case "EXPIRED":
                cancelled++
                break
            }
        }
        root.totalCount = total
        root.pendingPaymentCount = pendingPayment
        root.confirmedCount = confirmed
        root.cancelledCount  = cancelled
    }
    //Function to match filters
    function matchesStatusFilter(status){
        var currentStatus = String(status || "").trim().toUpperCase()
        var filter = String(root.statusFilter || "All").trim().toUpperCase()
        //ALL
        if(filter === "ALL")
            return true

        if(filter === "PENDING PAYMENT"){
            return currentStatus === "PENDING PAYMENT"
                || currentStatus === "PAYMENT PROCESSING"
                || currentStatus === "PAYMENT FAILED"
                || currentStatus === "PENDING"
        }

        if(filter === "CONFIRMED"){
            return currentStatus ===  "CONFIRMED"
                || currentStatus === "PAID"
        }

        if(filter === "CANCELLED"){
            return currentStatus === "CANCELLED"
                || currentStatus === "EXPIRED"
        }
        return false
    }
    // --- 1. SEARCH & FILTERING LOGIC ---
    function applyFilters() {
        var count = 0
        var q = root.searchText.trim().toLowerCase()
        for (var i = 0; i < bookingsModelId.count; i++) {
            var it = bookingsModelId.get(i)
            var okStatus = root.matchesStatusFilter(it.status)// status has to be matched from matchesStatusFilter function

            var okSearch = q.length === 0
                          || (it.clientName && it.clientName.toLowerCase().indexOf(q) !== -1)
                          || (it.houseName && it.houseName.toLowerCase().indexOf(q) !== -1)
                          || (it.district && it.district.toLowerCase().indexOf(q) !== -1)
                          || (it.village && it.village.toLowerCase().indexOf(q) !== -1)

            var match = okStatus && okSearch
            bookingsModelId.setProperty(i, "matches", match)
            if (match)
                count++
        }
        root.resultCount = count
    }

    // --- 2. FIND BOOKING HELPER ---
    function findBooking(matchValue, matchRole = "bookingId") {
        for (var i = 0; i < bookingsModelId.count; i++) {
            var it = bookingsModelId.get(i)
            if (String(it[matchRole]) === String(matchValue))
                return it
        }
        return null
    }
    ///used to extract field fro properties
    function findProperty(propId) {
        if (!propId || !PropertyViewModel || !PropertyViewModel.propertiesForView)
            return {}
        var list = PropertyViewModel.propertiesForView()
        if (!list || !list.length)
            return {}
        for (var i = 0; i < list.length; i++) {
            var row = list[i]
            if (row && String(row.id) === String(propId))
                return row
        }
        return {}
    }

    //Function to extract initials
    function initialsFromName(full) {
        var s = String(full || "").trim()
        if (!s.length)
            return "?"

        var parts = s.split(/\s+/).filter(function (p) { return p.length > 0 })

        if (parts.length === 1)
            return parts[0].charAt(0).toUpperCase()

        if (parts.length === 2)
            return (parts[0].charAt(0) + parts[1].charAt(0)).toUpperCase()

        // 3+: first name + last name (skip middle)
        return (parts[0].charAt(0) + parts[parts.length - 1].charAt(0)).toUpperCase()
    }

    // // --- 3. PAYLOAD GENERATOR FOR THE DETAIL PAGE ---
    function detailPayloadFor(bookingId) {
        var it = findBooking(bookingId, "bookingId")
        if (!it)
            return null

        return {
            "bookingId": it.bookingId,
            "status": it.status,
            "bookingDate": it.bookingDate,
            "createdAt": it.createdAt,

            // Financial Breakdown
            "amount": it.amount,
            // The agent earning is the equal remainder after the admin-set
            // platform share; the client pays the full booking fee.
            "agentShare": Number(it.agentShare || 0) > 0
                ? Number(it.agentShare)
                : (Number(it.amount) || 0) * (((100 - Number(AppSettings.platformPercentage())) / 2) / 100),
            "totalAmount": it.amount,

            // Joined Client Info
            "clientId": it.clientId,
            "clientName": it.clientName,
            "clientPhone": it.clientPhone,
            "clientEmail": it.clientEmail,

            // Joined Room & Property Details
            "roomId": it.roomId,
            "propertyId": it.propertyId,
            "roomType": it.roomType,
            "houseName": it.houseName,
            "district": it.district,
            "village": it.village,
            "location": (it.district && it.village) ? (it.district + ", " + it.village) : (it.district || it.village || "Location N/A"),
            "propertyImage": it.propertyImage,
            "landlord": it.landlord,
            "landlordPhone": it.landlordPhone,
            //Expiration window
            "holdExpiresAt": it.holdExpiresAt,
            "holdSecondsRemaining": it.holdSecondsRemaining,
            "holdActive": it.holdActive
        }

    }
    onCanRebuildChanged: {
        if (root.canRebuild && root._reloadPending && !reloadDebounce.running)
            reloadDebounce.start()
    }

    Timer {
        id: reloadDebounce
        interval: 80
        repeat: true
        running: false
        onTriggered: {
            if (!root.canRebuild)
                return
            stop()
            root._reloadPending = false
            root.reloadNow()
        }
    }
    function reload(){
        root._reloadPending = true
        if (root.canRebuild && !reloadDebounce.running)
            reloadDebounce.start()
    }

    // --- 4. RELOAD & DATA JOINING ENGINE ---
    function reloadNow() {
        root.joining = true
        bookingsModelId.clear()

        //Cach properties once per load
        var propList = (PropertyViewModel && PropertyViewModel.propertiesForView)
                       ? PropertyViewModel.propertiesForView() : []
        var propById = ({})
        for (var p = 0; p < propList.length; p++) {
            var row = propList[p]
            if (row && row.id)
                propById[String(row.id)] = row
        }
        var m = BookingViewModel ? BookingViewModel.bookingListModel : null
        var cppSize = m ? m.rowCount() : 0
        console.log("--> BookingsModel reload called. C++ row count:", cppSize)
        for (var i = 0; i < cppSize; i++) {
            var idx = m.index(i, 0)

            var bId = m.data(idx, Qt.UserRole)          // bookingId
            var cId = m.data(idx, Qt.UserRole + 1)          // clientId
            var rId = m.data(idx, Qt.UserRole + 2)          // roomId
            var bDate = m.data(idx, Qt.UserRole + 3)        // bookingDate
            var amt = m.data(idx, Qt.UserRole + 4)          // amount
            var rawStat = m.data(idx, Qt.UserRole + 6)      // status

            var stat = rawStat ? rawStat : root.bookingStatus.PENDING
            if (String(stat).toUpperCase() === "APPROVED")
                stat = root.bookingStatus.CONFIRMED

            // --- RELATIONAL JOIN: LOOKUP ROOM & PROPERTY ---
            var roomInfo = (RoomViewModel && RoomViewModel.getRoomById)
                           ? (RoomViewModel.getRoomById(rId) || {}) : {}
            // console.log("room count", RoomViewModel.roomListModel
            //     ? RoomViewModel.roomListModel.rowCount()
            //     : -1)
            var roomTypeVal = roomInfo.type || m.data(idx, Qt.UserRole + 11) || "Private Room"

            //Property details extraction
            var propId = (roomInfo && roomInfo.propertyId) ? roomInfo.propertyId : ""
            var propInfo = propId ? (propById[String(propId)] || {}) : {}

            var houseTitle = (propInfo && propInfo.title) ? propInfo.title : "Hostel/Apartment"
            var dist = (propInfo && propInfo.district) ? propInfo.district : ""
            var vill = (propInfo && propInfo.village) ? propInfo.village : ""
            //modelling property location from district & village
            var propertyLocation = (propInfo.district && propInfo.village)
                ? propInfo.district + ", " + propInfo.village
                : ""
            var landlord = (propInfo && propInfo.landlord) ? propInfo.landlord : ""
            var landlordPhone = (propInfo && propInfo.landlordPhone) ? propInfo.landlordPhone : ""

            var landlordInitials = initialsFromName(landlord)

            // console.log("propId", propId,
            //             "propInfo", JSON.stringify(propInfo))
            // console.log("landlord", landlord, "phone", landlordPhone)
            //Real Host
            var ownerFirstName = (propInfo && propInfo.ownerFirstName)
                ? propInfo.ownerFirstName
                : ""

            var ownerSurname = (propInfo && propInfo.ownerSurname)
                ? propInfo.ownerSurname
                : ""
            var hostEmail = (propInfo && propInfo.ownerEmail)
                ? propInfo.ownerEmail
                : ""
            var hostName = (ownerFirstName + " " + ownerSurname).trim()
            if (!hostName.length)
                hostName = propInfo.ownerName || propInfo.landlord || "Host"
            var hostPhone = (propInfo && propInfo.ownerPhone)
                ? propInfo.ownerPhone
                : ""
            // From Booking (populated clientId parsed in repository) — NOT UserViewModel
            var cName  = m.data(idx, Qt.UserRole + 7) || "Client"
            var cPhone = m.data(idx, Qt.UserRole + 8) || "N/A"
            var cEmail = m.data(idx, Qt.UserRole + 9) || "N/A"

            var holdExpiresAt = m.data(idx, Qt.UserRole + 10)
            var holdSecondsRemaining = m.data(idx, Qt.UserRole + 11)
            var holdActive = m.data(idx, Qt.UserRole + 12)
            // Extract first letter of client's full name
            var hostInitials = initialsFromName(hostName)
            var clientInitial = initialsFromName(cName)
            // Append aggregated item to QML model
            bookingsModelId.append({
                "bookingId": bId,
                "clientId": cId,
                "roomId": rId,
                "bookingDate": bDate,
                "amount": Number(amt) || 0, /// real property price
                // The agent earning is the equal remainder after the admin-set
                // platform share; compute it from the live split settings so a
                // retired per-booking commission value can never resurface.
                "agentShare": (Number(amt) || 0) * (((100 - Number(AppSettings.platformPercentage())) / 2) / 100),
                "status": stat,
                "matches": true,

                // Extracted Client Data
                "clientName": cName,
                "clientPhone": cPhone,
                "clientEmail": cEmail,

                // Extracted Room & Property Data
                "roomType": roomTypeVal,
                "houseName": houseTitle,
                "district": dist,
                "village": vill,
                //"propertyImage": imgUrl,
                "propertyId": propId,
                "propertyLocation": propertyLocation,
                //"propertyLocation": l
                "landlord": propInfo.landlord || "",
                "landlordPhone": propInfo.landlordPhone || "",
                "landlordInitials": landlordInitials,

                "hostName": hostName,
                "hostEmail": hostEmail,
                "hostInitials": hostInitials,
                "hostPhone": hostPhone,
                "clientInitial": clientInitial,

                "holdExpiresAt": holdExpiresAt,
                "holdSecondsRemaining": Number(holdSecondsRemaining) || 0,
                "holdActive": Boolean(holdActive)
            })
        }
        root.updateStatusCount()
        root.applyFilters()
        root.joining = false
        if (!BookingViewModel || !BookingViewModel.isLoading)
            root.initialLoadDone = true
    }

    // --- 5. SIGNAL LISTENERS & RE-INDEXING ---
    onStatusFilterChanged: root.applyFilters()
    onSearchTextChanged: root.applyFilters()

    Component.onCompleted: {
        if (RoomViewModel) RoomViewModel.loadRooms()
        if (PropertyViewModel) PropertyViewModel.getProperties("")
        if (BookingViewModel) BookingViewModel.fetchBookings()
       // reload()
    }

    Connections {
        target: BookingViewModel ? BookingViewModel.bookingListModel : null
        function onRowsInserted(parent, first, last) { root.requestReload() }
        function onRowsRemoved(parent, first, last) { root.requestReload() }
        function onModelReset() { root.requestReload() }
    }

    Connections {
        target: BookingViewModel
        function onIsLoadingChanged() {
            if (BookingViewModel && BookingViewModel.isLoading)
                root.initialLoadDone = false
        }
    }

    Connections {
        target: RoomViewModel ? RoomViewModel.roomListModel : null
        function onRowsInserted(parent, first, last) { root.requestReload() }
        function onModelReset() { root.requestReload() }
    }

    Connections {
        target: PropertyViewModel ? PropertyViewModel.propertyListModel : null
        function onRowsInserted(parent, first, last) { root.requestReload() }
        function onModelReset() { root.requestReload() }
    }
}