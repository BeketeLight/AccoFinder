.pragma library

var stackView = null
var rootView = null

// Repeated taps on the same root tab should not queue duplicate switches.
var lastRootRequest = { url: "", at: 0 }
var ROOT_TAP_DEBOUNCE_MS = 250

function init(mainStackview, appRoot) {
    stackView = mainStackview
    // MainStackview calls init with only the stack; keep the window once the
    // application root supplies it.
    if (appRoot !== undefined && appRoot !== null)
        rootView = appRoot
    console.log("NavigationUtils Initialized successfully")
}

// Root-level destinations (footer tabs) live in the window's cached page host.
// Going through here keeps every caller off the raw root Loader/StackView.
function showRootScreen(url) {
    if (!rootView) {
        console.warn("[NavigationUtils] root view not initialized")
        return
    }
    var source = url.toString()
    var now = Date.now()
    if (lastRootRequest.url === source && (now - lastRootRequest.at) < ROOT_TAP_DEBOUNCE_MS)
        return
    lastRootRequest = { url: source, at: now }
    rootView.showRootScreen(source)
}

// A failed/empty push would otherwise hide the footer and leave only the
// StackView's blank area on screen. Clear such a stack so the cached root page
// underneath becomes active again.
function ensureStackHasCurrentItem() {
    if (!stackView || stackView.depth === 0 || stackView.currentItem)
        return
    console.warn("[NavigationUtils] stack has no current item; clearing it")
    stackView.clear()
}

function push(screenUrl, properties = {}){
    if(!stackView){
        console.log("NavigationUtils cannot push :Stackview not initialized")
        return
    }
    stackView.push(screenUrl, properties)
    Qt.callLater(ensureStackHasCurrentItem)
}

function replace(screenUrl, properties = {}){
    if(!stackView){
        console.warn("NavigationUtils cannot replace: Stackview not initialized")
        return
    }
    stackView.replace(screenUrl, properties)
    Qt.callLater(ensureStackHasCurrentItem)
}
function replaceAll(screenUrl, properties = {}){
    if(!stackView){
        console.warn("NavigationUtils cannot replaceAll: Stackview not initialized")
        return
    }

    // Leave only this page on the stack so Back cannot return to prior screens.
    if (stackView.depth > 0)
        stackView.replace(stackView.get(0), screenUrl, properties)
    else
        stackView.push(screenUrl, properties)
    Qt.callLater(ensureStackHasCurrentItem)
}
function pop() {
    if (!stackView) {
        console.warn("[NavigationUtils] stackView is null");
        return;
    }

    console.log("[NavigationUtils] Current Stack Depth:", stackView.depth);

    if (stackView.depth > 1) {
        // Normal pop when multiple items are on the stack
        stackView.pop();
        console.log("[NavigationUtils] Popped successfully!");
    } else if (stackView.depth === 1) {
        // Root page on mainStack -> Clear stack to reveal the Loader/SignInScreen beneath!
        stackView.clear();
        console.log("[NavigationUtils] Stack cleared to reveal underlying Loader!");
    }
    else {
        console.warn("[NavigationUtils] Stack is already empty.");
    }
}
//=================SPECIFIC ROUTES FUNCTIONS=========
function navigateToBookings(){
    push("../features/bookings/screens/BookingsScreen.qml")
}
function navigateToDisputes(scope, initialDisputeId){
    push("../features/disputes/screens/DisputesScreen.qml", {
        scope: scope || "auto",
        initialDisputeId: initialDisputeId || ""
    })
}
function navigateToNotifications(){
    push("../features/notifications/screens/NotificationsScreen.qml")
}
function navigateToProperties(){
    push("../features/properties/screens/PropertiesScreen.qml")
}
function navigateToAddProperty(){
    push("../features/properties/screens/AddPropertyScreen.qml")
}
function navigateToDrafts(){
    push("../features/properties/screens/DraftsScreen.qml")
}
// Takes the booking context so the payment screen can show the provisional
// hold countdown and prefill what it is paying for. Previously it pushed the
// screen with no arguments at all, so PaymentsPage received an empty bookingId
// and amount.
function navigateToPayments(bookingId, amount, holdExpiresAt){
    push("../features/payments/screens/PaymentsScreen.qml", {
        bookingId: bookingId !== undefined ? bookingId : "",
        amount: amount !== undefined ? amount : 0,
        holdExpiresAt: holdExpiresAt !== undefined ? holdExpiresAt : null
    })
}
function navigateToSettings(){
    push("../features/settings/screens/SettingsScreen.qml")
}
function navigateToReviews(propertyId, agentId){
    push("../features/reviews/screens/ReviewsScreen.qml", {
        propertyId: propertyId || "",
        agentId: agentId || ""
    })
}
//========GLOBAL-AUTH=========
function navigateToAccount(){
    push("../features/auth/screens/SignInScreen.qml")
}
function navigateToAdmins(){
    push("../features/auth/admins/screens/OtpScree.qml")
}
function navigateToForgotPassword(){
    push("../features/auth/pages/ForgotPasswordPage.qml")
}
function navigateToResetPassword(email){
    push("../features/auth/pages/ResetPasswordPage.qml", {
        email: email || ""
    })
}
//===================AUTH=======================
function navigateToSignIn(){
    push("../features/auth/screens/SignInScreen.qml")
}
function resetToSignIn(){
    replaceAll("../features/auth/screens/SignInScreen.qml")
}
function navigateToSignUp(){
    push("../features/auth/screens/SignUpScreen.qml")
}
function navigateToCreateAccount(){
    if (typeof AppSettings !== "undefined" && AppSettings.isLoggedIn())
        push("../features/auth/pages/Profile.qml")
    else
        push("../features/auth/pages/CreateAccountPage.qml")
}
function navigateToProfile(){
    push("../features/auth/pages/Profile.qml")
}
function resetToProfile(){
    replaceAll("../features/auth/pages/Profile.qml")
}
function navigateToOtp(email, purpose, initialError){
    push("../features/auth/screens/OtpScree.qml", {
             email: email || "",
             purpose: purpose || "registration",
             initialError: initialError || ""
         })
}
//========================AUTH================
function navigateToPropertyDetails(){
    push("../features/properties/screens/PropertyDetailScreen.qml")
}
function navigateToPaymentStatus(){
    push("../features/payments/screens/PaymentStatusScreen.qml")
}
function navigateToSearchScreen(){
      push("../features/properties/screens/SearchPropertiesScreen.qml")
}
function navigateToAdminDashboard(){
    push("../features/dashboards/admins/screens/AdminsDashboardScreen.qml")
}

function navigateToDashboard(role){
    switch(role){
        case "admin":
        case "ADMIN":
        case "SUPER_ADMIN":
            replace("../features/dashboards/admins/screens/AdminsDashboardScreen.qml")
            break;
        case "agent":
        case "AGENT":
            replace("../features/dashboards/Agets/screens/AgentsDashboardScreen.qml")
            break;
        case "client":
        case "CLIENT":
            // Clients don't have a separate dashboard screen; land on home
            replace("../features/home/screens/HomeScreen.qml")
            break;
        default:
            replace("../features/auth/screens/SignInScreen.qml")
    }

}

function navigateToBookingDetails(){
    push("../features/bookings/pages/BookingDetailsPage.qml")
}
function navigateToBookingsDetailsClient(data) {
    push("../features/bookings/pages/ClientBookingsDetailsPage.qml", {
        bookingId: data.bookingId || "",
        status: data.status || "Pending",
        ownerFirstName: data.ownerFirstName || "",
        hostInitials: data.hostInitials || "",
        hostName: data.hostName || "",
        houseName: data.houseName || "",
        propertyId: data.propertyId || "",
        propertyLocation: data.propertyLocation || data.location || "",
        roomType: data.roomType || "",
        roomId: data.roomId || "",
        bookingDate: data.bookingDate ||  "",
        price: data.price,
        clientName: data.clientName || "",
        clientPhone: data.clientPhone || "",
        clientEmail: data.clientEmail || "",
        holdExpiresAt: data.holdExpiresAt || ""
    })
}
function navigateToBookingsDetailsOwneByAgent(data){
    data = data || {}
        var price = Number(data.price !== null ? data.price
                        : (data.amount !== null ? data.amount : 0))
    push("../features/bookings/pages/AgentBookingsDetailsPage.qml", {
            bookingId: data.bookingId || "",
            status: data.status || "",
            houseName: data.houseName || "",
            propertyLocation: data.propertyLocation || "",
            propertyId: data.propertyId || "",
            roomType: data.roomType || "",
            roomId: data.roomId || "",
            clientName: data.clientName || "",
            clientPhone: data.clientPhone || "",
            clientEmail: data.clientEmail || "",
            clientInitial: data.clientInitial || "B" ,
            checkIn: data.checkIn || data.bookingDate || data.dateRange || "",
            price: price,
            agentShare: Number(data.agentShare || 0) > 0
                ? Number(data.agentShare)
                : price * (((100 - Number(AppSettings.platformPercentage())) / 2) / 100),
            landlord: data.landlord || "",
            landlordInitials: data.landlordInitials || "" ,
            landlordPhone: data.landlordPhone || ""
    });
}
function navigateToBookingDetailsForAdmin(data){
    push("../features/bookings/pages/AdminBookingsDetailsPage.qml",{
        bookingId: data.bookingId || "",
        houseName: data.houseName || "",
        hostName: data.hostName || "",
        hostInitials: data.hostInitials || "",
        hostEmail: data.hostEmail || "",
        hostPhone: data.hostPhone || "",
        status: data.status || "Pending payment",
        clientName: data.clientName || "",
        clientPhone: data.clientPhone || "",
        clientEmail: data.clientEmail || "",
        clientInitial: data.clientInitial || "",
        landlord: data.landlord || "",
        landlordInitials: data.landlordInitials,
        landlordPhone: data.landlordPhone,
        bookingDate: data.bookingDate ?? "",
        price: data.price, //? model.amount.toString() : "0",
        agentShare: Number(data.agentShare || 0) > 0
            ? Number(data.agentShare)
            : Number(data.price || 0) * (((100 - Number(AppSettings.platformPercentage())) / 2) / 100),
        propertyLocation: data.propertyLocation || "",
        roomType: data.roomType || "",
        //roomId: data.roomId || ""
        // Lets the detail screen fetch the booked room's photo when the caller
        // (e.g. the admin bookings list) has no image to hand over.
        propertyId: data.propertyId || "",
        roomId: data.roomId || "",
    });
}

// Reachable from a client's booking details ("Report a problem"). Carries the
// booking context so the form can show what the dispute is about, and so the
// API receives the booking id the dispute is raised against.
function navigateToRaiseDispute(payload){
    payload = payload || {}
    push("../features/disputes/screens/CreateDisputeScreen.qml", {
        bookingId: payload.bookingId || "",
        propertyImage: payload.propertyImage || "",
        propertyLocation: payload.propertyLocation || "",
        houseName: payload.houseName || "",
        hostName: payload.hostName || "",
        status: payload.status || "",
        bookingDate: payload.bookingDate || ""
    })
}

var Navigation = {
    init: init,
    pop: pop,
    showRootScreen: showRootScreen,
    replaceAll: replaceAll,
    navigateToNotifications: navigateToNotifications,
    navigateToSignIn: navigateToSignIn,
    resetToSignIn: resetToSignIn,
    navigateToSignUp: navigateToSignUp,
    navigateToOtp: navigateToOtp,
    navigateToForgotPassword: navigateToForgotPassword,
    navigateToResetPassword: navigateToResetPassword,
    navigateToAccount: navigateToAccount,
    navigateToProfile: navigateToProfile,
    resetToProfile: resetToProfile,
    navigateToProperties: navigateToProperties,
    navigateToAddProperty: navigateToAddProperty,
    navigateToDrafts: navigateToDrafts,
    navigateToBookings: navigateToBookings,
    navigateToPropertyDetails: navigateToPropertyDetails,
    navigateToPayments: navigateToPayments,
    navigateToPaymentStatus:  navigateToPaymentStatus,
    navigateToBookingDetails: navigateToBookingDetails,
    navigateToBookingsDetailsClient: navigateToBookingsDetailsClient,
    navigateToDisputes: navigateToDisputes,
    navigateToRaiseDispute: navigateToRaiseDispute,
    navigateToReviews: navigateToReviews,
   // navigateToBookingsDetails: navigateToBookingsDetails,
    navigateToBookingsDetailsOwneByAgent: navigateToBookingsDetailsOwneByAgent
}
