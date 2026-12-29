import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../../utils/NavigationUtils.js" as NavUtils
import "../pages"

Page {
    id: root

    property string propertyId: ""
    property string agentId: ""

    header: ToolBar {
        RowLayout {
            anchors.fill: parent
            ToolButton {
                text: "←"
                onClicked: NavUtils.pop()
            }
            Label {
                text: qsTr("Reviews")
                font.bold: true
            }
        }
    }

    ReviewsPage {
        anchors.fill: parent
        model: ReviewViewModel.model
        loading: ReviewViewModel.loading
        averageRating: ReviewViewModel.averageRating
        reviewCount: ReviewViewModel.reviewCount
        canReview: ReviewViewModel.canReview
        canReviewReason: ReviewViewModel.canReviewReason

        onWriteRequested: NavUtils.push(Qt.resolvedUrl("WriteReviewScreen.qml"), {
            propertyId: root.propertyId,
            agentId: root.agentId
        })
    }

    Component.onCompleted: {
        if (root.propertyId.length === 0)
            return;
        ReviewViewModel.loadForProperty(root.propertyId);
        ReviewViewModel.loadSummary(root.propertyId);
        ReviewViewModel.checkCanReview(root.propertyId);
    }

    Component.onDestruction: {
        ReviewViewModel.model.clear();
    }
}
