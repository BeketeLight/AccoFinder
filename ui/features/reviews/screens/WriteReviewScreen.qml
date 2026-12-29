import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../utils/NavigationUtils.js" as NavUtils
import "../pages"

Page {
    id: root

    property string propertyId: ""
    property string agentId: ""

    // Track our own submit so an unrelated model reload cannot pop this screen,
    // and so a rejected submission stays open with its error message visible.
    property bool submitPending: false
    property int initialReviewCount: 0

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            ToolButton {
                text: "←"
                onClicked: NavUtils.pop()
            }
            Label {
                text: qsTr("Write a review")
                font.bold: true
            }
        }
    }

    WriteReviewsPage {
        id: writePage
        anchors.fill: parent
        submitting: ReviewViewModel.loading

        onSubmit: (rating, comment) => {
            root.initialReviewCount = ReviewViewModel.model.count;
            root.submitPending = true;
            ReviewViewModel.submitReview(root.propertyId, root.agentId, rating, comment);
        }

        onCancel: NavUtils.pop()
    }

    Connections {
        target: ReviewViewModel
        // A successful submit adds the review to the model and then clears
        // loading, so check the count here rather than in onCountChanged.
        function onLoadingChanged() {
            if (root.submitPending
                    && !ReviewViewModel.loading
                    && ReviewViewModel.model.count > root.initialReviewCount) {
                root.submitPending = false;
                NavUtils.pop();
            }
        }
        function onErrorOccurred(msg) {
            root.submitPending = false;
            writePage.errorText = msg;
        }
    }
}
