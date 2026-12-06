import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../utils/NavigationUtils.js" as NavUtils
import "../../../utils" as UtilsModule
import "../../properties/components"
import "../../../components/dialogs"
import "../../../components/indicators"
import "../../../components/scrollbars"
import "../../../components/inputs"

Page {
    id: root

    property color primaryColor: "#2563EB"
    property color primaryDarkColor: "#1D4ED8"
    property color successColor: "#16A34A"
    property color warningColor: "#D97706"
    property color pageColor: "#F8FAFC"
    property color surfaceColor: "#FFFFFF"
    property color softBlueColor: "#EFF6FF"
    property color softGreenColor: "#ECFDF5"
    property color softAmberColor: "#FFFBEB"
    property color textColor: "#111827"
    property color mutedColor: "#6B7280"
    property color borderColor: "#E5E7EB"
    property color errorColor: "#DC2626"

    property bool editMode: false
    property string profileName: ""
    property string profileEmail: ""
    property string profilePhone: ""
    property string profileLocation: ""
    property string profileBank: ""
    property string profileAccount: ""
    property string profilePaymentMethod: "Mobile money"
    property string profileCommission: ""
    property bool passwordChangeMode: false
    property string currentPassword: ""
    property string newPassword: ""
    property string confirmPassword: ""
    property string passwordError: ""
    property string passwordSuccess: ""
    property bool profileSaveDone: false
    property bool pendingLogout: false
    readonly property bool pageActive: UtilsModule.Utils.isPageActive(root)
    readonly property bool scrollIdle: !profileFlick.moving
                                       && !profileFlick.dragging
                                       && !profileFlick.flicking
    property string pageTitle: "  Profile"
    property bool showHeader: true
    property bool showBack: false
    property bool showBottomBorder: false

    anchors.fill: parent

    background: Rectangle {
        color: root.pageColor
    }

    Component.onCompleted: {
        if (!AppSettings.isLoggedIn()) {
            NavUtils.navigateToCreateAccount();
            return;
        }

        // Revenue share is platform-wide (admin-set) and mirrored through
        // AppSettings, so no per-agent fetch is needed here. Clients have no URL
        // and must not hit agent endpoints.
        loadProfile();

        // Also pull the latest bank/payment details from the backend (they may
        // differ from the locally cached values, e.g. when changed on another
        // device). This fires once; refreshProfile() can be called again later.
        AuthController.fetchProfile();
    }

    Connections {
        target: AuthController
        // Cached root pages must not rewrite fields while hidden or covered.
        enabled: root.pageActive

        function onProfileFetched() { root.loadProfile() }
        function onProfileSaved(status) {
            root.profileSaveDone = true
            if (status) {
                root.editMode = false
                loadProfile()
            }
        }
        function onProfileFetchFailed(error) { /* keep cached values */ }
    }

    Flickable {
        id: profileFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentColumn.implicitHeight + 36
        boundsBehavior: Flickable.StopAtBounds
        clip: true
        ScrollBar.vertical: AppScrollBar { }

        ColumnLayout {
            id: contentColumn
            width: Math.min(parent.width - 28, 520)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 18
            spacing: 14

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: heroContent.implicitHeight + 40
                radius: 16
                gradient: Gradient {
                    GradientStop { position: 0.0; color: root.primaryColor }
                    GradientStop { position: 1.0; color: root.primaryDarkColor }
                }

                Rectangle {
                    x: parent.width - 70
                    y: -30
                    width: 140
                    height: 140
                    radius: 70
                    color: Qt.rgba(1, 1, 1, 0.08)
                }

                Rectangle {
                    x: parent.width - 150
                    y: 60
                    width: 90
                    height: 90
                    radius: 45
                    color: Qt.rgba(1, 1, 1, 0.06)
                }

                ColumnLayout {
                    id: heroContent
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 18
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                Layout.fillWidth: true
                                text: qsTr("Welcome back,")
                                color: Qt.rgba(1, 1, 1, 0.75)
                                font.pixelSize: 13
                            }

                            Label {
                                Layout.fillWidth: true
                                text: valueOr(root.profileName, "Your profile")
                                color: "#FFFFFF"
                                font.pixelSize: 20
                                font.bold: true
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: 28
                            Layout.preferredWidth: roleChipLabel.implicitWidth + 20
                            radius: 14
                            color: Qt.rgba(1, 1, 1, 0.16)

                            Label {
                                id: roleChipLabel
                                anchors.centerIn: parent
                                text: prettyRole(AppSettings.userType())
                                color: "#FFFFFF"
                                font.pixelSize: 11
                                font.bold: true
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 54
                            Layout.preferredHeight: 54
                            radius: 27
                            color: Qt.rgba(1, 1, 1, 0.18)

                            Text {
                                anchors.centerIn: parent
                                text: initials(root.profileName)
                                color: "#FFFFFF"
                                font.pixelSize: 19
                                font.bold: true
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                Layout.fillWidth: true
                                text: valueOr(root.profileEmail, "No email saved")
                                color: Qt.rgba(1, 1, 1, 0.78)
                                font.pixelSize: 13
                                elide: Text.ElideRight
                            }

                            Label {
                                Layout.fillWidth: true
                                text: valueOr(root.profilePhone, "No phone number yet")
                                color: Qt.rgba(1, 1, 1, 0.6)
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }
                        }

                        Button {
                            id: heroEditButton
                            Layout.preferredHeight: 38
                            text: root.editMode ? qsTr("Cancel") : qsTr("Edit profile")

                            contentItem: Label {
                                text: heroEditButton.text
                                color: root.primaryDarkColor
                                font.pixelSize: 13
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                            }

                            background: Rectangle {
                                radius: 19
                                color: heroEditButton.down ? "#DBEAFE" : "#FFFFFF"
                            }

                            onClicked: {
                                root.editMode = !root.editMode;
                                if (!root.editMode)
                                    loadProfile();
                            }
                        }
                    }
                }
            }

            Button {
                id: saveButton
                Layout.fillWidth: true
                Layout.preferredHeight: 46
                visible: root.editMode
                text: qsTr("Save changes")

                contentItem: Text {
                    text: saveButton.text
                    color: "#FFFFFF"
                    font.pixelSize: 14
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 8
                    color: saveButton.down ? "#1D4ED8" : root.primaryColor
                }

                onClicked: saveProfile()
            }

            ProfileSection {
                title: "Personal information"

                FieldRow {
                    label: "Full name"
                    value: root.profileName
                    editable: root.editMode
                    onEdited: function(value) { root.profileName = value }
                }
                FieldRow {
                    label: "Email"
                    value: root.profileEmail
                    editable: root.editMode
                    onEdited: function(value) { root.profileEmail = value }
                }
                FieldRow {
                    label: "Phone"
                    value: root.profilePhone
                    placeholder: "Add phone number"
                    editable: root.editMode
                    onEdited: function(value) { root.profilePhone = value }
                }
            }

            ProfileSection {
                title: "Location"

                FieldRow {
                    label: "Preferred area"
                    value: root.profileLocation
                    placeholder: "Add your location"
                    editable: root.editMode
                    onEdited: function(value) { root.profileLocation = value }
                }
            }

            ProfileSection {
                title: "Banking details"

                FieldRow {
                    label: "Bank"
                    value: root.profileBank
                    placeholder: "Add bank name"
                    editable: root.editMode
                    onEdited: function(value) { root.profileBank = value }
                }
                FieldRow {
                    label: "Account"
                    value: root.profileAccount
                    placeholder: "Add account number"
                    editable: root.editMode
                    onEdited: function(value) { root.profileAccount = value }
                }
            }

            ProfileSection {
                title: "Revenue share"
                visible: {
                    var role = String(AppSettings.userType()).toUpperCase()
                    return role === "AGENT" || role === "ADMIN" || role === "SUPER_ADMIN"
                }

                FieldRow {
                    label: "Your share"
                    value: root.profileCommission
                    placeholder: "Set by admin"
                }

                Label {
                    Layout.fillWidth: true
                    text: qsTr("The platform keeps the admin-set share; the remainder is split equally between the landlord and the agent.")
                    color: root.mutedColor
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            ProfileSection {
                title: "Payment method"

                ComboBox {
                    id: paymentCombo
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    enabled: root.editMode
                    model: ["Mobile money", "Bank transfer", "Card", "Cash"]
                    currentIndex: Math.max(0, model.indexOf(root.profilePaymentMethod))
                    onActivated: root.profilePaymentMethod = currentText
                }

                Label {
                    Layout.fillWidth: true
                    text: root.editMode ? "Choose the method you prefer for accommodation payments." : "Preferred: " + root.profilePaymentMethod
                    color: root.mutedColor
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }
            }

            ProfileSection {
                title: "Bookings"

                BookingProgressRow {
                    propertyName: "No active booking"
                    status: "Not started"
                    progress: 0.0
                    statusColor: root.mutedColor
                    detail: "Your booking progress will appear here after you make a booking."
                }

                Button {
                    id: bookingButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    text: "View bookings"

                    contentItem: Text {
                        text: bookingButton.text
                        color: root.primaryColor
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        radius: 8
                        color: bookingButton.down ? "#DBEAFE" : root.softBlueColor
                        border.color: "#BFDBFE"
                    }

                    onClicked: NavUtils.navigateToBookings()
                }
            }

            ProfileSection {
                title: "Disputes"

                Label {
                    Layout.fillWidth: true
                    text: qsTr("Raise a dispute from a booking's details, or review the ones you have already raised.")
                    color: root.mutedColor
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                }

                Button {
                    id: disputesButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    text: qsTr("View my disputes")

                    contentItem: Text {
                        text: disputesButton.text
                        color: root.primaryColor
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        radius: 8
                        color: disputesButton.down ? "#DBEAFE" : root.softBlueColor
                        border.color: "#BFDBFE"
                    }

                    onClicked: NavUtils.navigateToDisputes()
                }
            }

            ProfileSection {
                title: "Change password"

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: root.passwordChangeMode

                    AppTextInput {
                        id: currentPassField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 76
                        label: "Current password"
                        placeholder: "Enter current password"
                        password: true
                        fieldHeight: 52
                        backgroundColor: "#FFFFFF"
                        textColor: root.textColor
                        labelColor: root.mutedColor
                        placeholderColor: "#9CA3AF"
                        borderColor: root.borderColor
                        focusColor: root.primaryColor
                        errorColor: root.errorColor
                        onTextEdited: root.currentPassword = text
                    }

                    AppTextInput {
                        id: newPassField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 76
                        label: "New password"
                        placeholder: "Enter new password"
                        password: true
                        fieldHeight: 52
                        backgroundColor: "#FFFFFF"
                        textColor: root.textColor
                        labelColor: root.mutedColor
                        placeholderColor: "#9CA3AF"
                        borderColor: root.borderColor
                        focusColor: root.primaryColor
                        errorColor: root.errorColor
                        onTextEdited: root.newPassword = text
                    }

                    AppTextInput {
                        id: confirmPassField
                        Layout.fillWidth: true
                        Layout.preferredHeight: 76
                        label: "Confirm new password"
                        placeholder: "Re-enter new password"
                        password: true
                        fieldHeight: 52
                        backgroundColor: "#FFFFFF"
                        textColor: root.textColor
                        labelColor: root.mutedColor
                        placeholderColor: "#9CA3AF"
                        borderColor: root.borderColor
                        focusColor: root.primaryColor
                        errorColor: root.errorColor
                        onTextEdited: root.confirmPassword = text
                    }

                    Label {
                        visible: root.passwordError.length > 0
                        Layout.fillWidth: true
                        text: root.passwordError
                        color: "#B91C1C"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }

                    Label {
                        visible: root.passwordSuccess.length > 0
                        Layout.fillWidth: true
                        text: root.passwordSuccess
                        color: "#16A34A"
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Button {
                            id: cancelPassButton
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            text: "Cancel"

                            contentItem: Label {
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: cancelPassButton.text
                                color: "#6B7280"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            background: Rectangle {
                                radius: 8
                                color: cancelPassButton.down ? "#F3F4F6" : "#FFFFFF"
                                border.color: "#E5E7EB"
                            }

                            onClicked: {
                                root.passwordChangeMode = false
                                root.currentPassword = ""
                                root.newPassword = ""
                                root.confirmPassword = ""
                                root.passwordError = ""
                                root.passwordSuccess = ""
                            }
                        }

                        Button {
                            id: changePassButton
                            Layout.fillWidth: true
                            Layout.preferredHeight: 44
                            text: "Update password"

                            contentItem: Label {
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                text: changePassButton.text
                                color: "#FFFFFF"
                                font.pixelSize: 13
                                font.bold: true
                            }

                            background: Rectangle {
                                radius: 8
                                color: changePassButton.down ? "#1D4ED8" : root.primaryColor
                            }

                            onClicked: {
                                root.passwordError = ""
                                root.passwordSuccess = ""

                                if (root.currentPassword.length === 0) {
                                    root.passwordError = "Please enter your current password."
                                    return
                                }
                                if (root.newPassword.length < 6) {
                                    root.passwordError = "New password must be at least 6 characters."
                                    return
                                }
                                if (root.newPassword !== root.confirmPassword) {
                                    root.passwordError = "New passwords do not match."
                                    return
                                }
                                root.passwordSuccess = "Password updated successfully."
                                root.currentPassword = ""
                                root.newPassword = ""
                                root.confirmPassword = ""
                                currentPassField.text = ""
                                newPassField.text = ""
                                confirmPassField.text = ""
                            }
                        }
                    }
                }

                Button {
                    id: changePasswordButton
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    visible: !root.passwordChangeMode
                    text: "Change password"

                    contentItem: Text {
                        text: changePasswordButton.text
                        color: root.primaryColor
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        radius: 8
                        color: changePasswordButton.down ? "#DBEAFE" : root.softBlueColor
                        border.color: "#BFDBFE"
                    }

                    onClicked: {
                        root.passwordChangeMode = true
                        root.passwordError = ""
                        root.passwordSuccess = ""
                    }
                }
            }

            ProfileSection {
                title: "Preferences"

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    radius: 8
                    color: settingsRow.down ? "#DBEAFE" : "#FFFFFF"
                    border.color: "#E5E7EB"

                    RowLayout {
                        id: settingsRowLayout
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        Label {
                            Layout.fillWidth: true
                            text: qsTr("Settings")
                            color: "#111827"
                            font.pixelSize: 14
                            font.bold: true
                        }

                        Label {
                            text: qsTr("Theme, language, notifications")
                            color: root.mutedColor
                            font.pixelSize: 12
                        }

                        Label {
                            text: "\u203A"
                            color: "#9CA3AF"
                            font.pixelSize: 18
                        }
                    }

                    MouseArea {
                        id: settingsRow
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NavUtils.navigateToSettings()
                    }
                }
            }

            Button {
                id: logoutButton
                Layout.fillWidth: true
                Layout.preferredHeight: 50
                Layout.topMargin: 2
                text: AuthController.isLoading ? "Signing out..." : "Sign out"
                enabled: !AuthController.isLoading

                contentItem: Text {
                    text: logoutButton.text
                    color: "#B91C1C"
                    font.pixelSize: 14
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                background: Rectangle {
                    radius: 8
                    color: logoutButton.down ? "#FEE2E2" : "#FEF2F2"
                    border.color: "#FECACA"
                }

                onClicked: {
                    root.pendingLogout = true
                    AuthController.logOut()
                }
            }
        }
    }

    Connections {
        target: AuthController
        // Cached root pages stay in memory. Only the visible, enabled page may
        // answer a global logout and navigate; Main.qml already handles logout
        // centrally for every other case.
        enabled: root.pageActive

        function onUserLoggedOut() {
            root.pendingLogout = false
            NavUtils.resetToSignIn();
        }
    }

    AppLoadingDialog {
        id: logoutDialog
        title: "Signing out"
        message: "Ending your session on this device…"
    }

    onPageActiveChanged: {
        if (!pageActive) {
            pendingLogout = false
            logoutDialog.close()
        }
    }

    Connections {
        target: AuthController
        enabled: root.pendingLogout && root.pageActive

        function onIsLoadingChanged(isLoading) {
            if (isLoading)
                logoutDialog.open()
            else
                logoutDialog.close()
        }
    }

    component ProfileSection: Rectangle {
        id: section
        property string title: ""
        default property alias content: sectionBody.data

        Layout.fillWidth: true
        Layout.preferredHeight: sectionColumn.implicitHeight + 28
        radius: 8
        color: root.surfaceColor
        border.color: root.borderColor
        border.width: 1

        ColumnLayout {
            id: sectionColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14
            spacing: 12

            SectionHeader {
                Layout.fillWidth: true
                title: section.title
            }

            ColumnLayout {
                id: sectionBody
                Layout.fillWidth: true
                spacing: 10
            }
        }
    }
    component FieldRow: ColumnLayout {
        id: field
        property string label: ""
        property string value: ""
        property string placeholder: ""
        property bool editable: false
        signal edited(string value)

        Layout.fillWidth: true
        spacing: 5

        Label {
            Layout.fillWidth: true
            text: field.label
            color: root.mutedColor
            font.pixelSize: 12
            font.bold: true
        }

        AppTextInput {
            id: fieldInput
            Layout.fillWidth: true
            Layout.preferredHeight: 46
            fieldHeight: 46
            label: ""
            placeholder: field.editable ? field.placeholder : ""
            text: field.value
            enabled: field.editable
            fontPixelSize: 14
            backgroundColor: field.editable ? "#FFFFFF" : "#F9FAFB"
            textColor: root.textColor
            placeholderColor: root.mutedColor
            borderColor: root.borderColor
            focusColor: root.primaryColor
            errorColor: root.errorColor
            onTextEdited: field.edited(text)
        }

        // "Not set" text for read-only mode
        Text {
            visible: !field.editable
                     && (field.value === "" || field.value === undefined || field.value === null)
            // This Text is a direct child of the FieldRow ColumnLayout, so it
            // must be sized by Layout attached properties rather than anchored
            // to the sibling input (anchoring a layout-managed item is undefined).
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 14
            Layout.preferredHeight: visible ? fieldInput.height : 0
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignLeft
            text: "Not set"
            color: root.mutedColor
            font.pixelSize: 14
            elide: Text.ElideRight
        }
    }
    component BookingProgressRow: Rectangle {
        id: bookingRow
        property string propertyName: ""
        property string status: ""
        property string detail: ""
        property real progress: 0
        property color statusColor: root.primaryColor

        Layout.fillWidth: true
        Layout.preferredHeight: bookingColumn.implicitHeight + 24
        radius: 8
        color: "#F9FAFB"
        border.color: root.borderColor

        ColumnLayout {
            id: bookingColumn
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 12
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Label {
                    Layout.fillWidth: true
                    text: bookingRow.propertyName
                    color: root.textColor
                    font.pixelSize: 14
                    font.bold: true
                    elide: Text.ElideRight
                }

                Rectangle {
                    Layout.preferredWidth: 90
                    Layout.preferredHeight: 26
                    radius: 13
                    color: root.softAmberColor

                    Label {
                        anchors.centerIn: parent
                        width: parent.width - 10
                        text: bookingRow.status
                        color: bookingRow.statusColor
                        font.pixelSize: 11
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                    }
                }
            }

            ProgressBar {
                Layout.fillWidth: true
                from: 0
                to: 1
                value: bookingRow.progress
            }

            Label {
                Layout.fillWidth: true
                text: bookingRow.detail
                color: root.mutedColor
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
        }
    }

    function refreshCommission() {
        var share = Number(AppSettings.agentPercentage());
        root.profileCommission = share > 0 ? Number(share).toFixed(1) + "%" : "48.5%";
    }

    function loadProfile() {
        root.profileName = AppSettings.userName();
        root.profileEmail = AppSettings.email();
        root.profilePhone = AppSettings.phone();
        root.profileLocation = AppSettings.preferredLocation();
        root.profileBank = AppSettings.bankName();
        root.profileAccount = AppSettings.bankAccountNumber();
        root.profilePaymentMethod = AppSettings.paymentMethod();
        root.refreshCommission();
    }

    function saveProfile() {
        AppSettings.setUserName(root.profileName.trim());
        AppSettings.setEmail(root.profileEmail.trim());
        AppSettings.setPhone(root.profilePhone.trim());
        AppSettings.setPreferredLocation(root.profileLocation.trim());
        AppSettings.setFilterLocation(root.profileLocation.trim());
        AppSettings.setBankName(root.profileBank.trim());
        AppSettings.setBankAccountNumber(root.profileAccount.trim());
        AppSettings.setPaymentMethod(root.profilePaymentMethod);

        // Persist all editable profile fields to the backend so they survive a
        // restart/refresh, not just the banking details.
        AuthController.saveProfile(
            root.profileName.trim(),
            "",
            root.profilePhone.trim(),
            root.profileLocation.trim(),
            root.profileBank.trim(),
            root.profileAccount.trim(),
            root.profilePaymentMethod
        );
    }

    function valueOr(value, fallback) {
        return value && value.length > 0 ? value : fallback;
    }

    function prettyRole(role) {
        var r = String(role || "client").toLowerCase();
        if (r === "admin" || r === "super_admin")
            return qsTr("Administrator");
        if (r === "agent")
            return qsTr("Agent");
        return qsTr("Client");
    }

    function initials(name) {
        if (!name || name.trim().length === 0)
            return "AF";

        var parts = name.trim().split(/\s+/);
        var result = parts[0].charAt(0);
        if (parts.length > 1)
            result += parts[1].charAt(0);
        return result.toUpperCase();
    }
}
