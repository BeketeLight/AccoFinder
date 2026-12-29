import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Label/value row used by the dispute reconciliation dialog.
RowLayout {
    id: root

    property string label: ""
    property string value: ""

    Layout.fillWidth: true
    spacing: 8

    Label {
        Layout.preferredWidth: 110
        text: root.label
        color: "#64748B"
        font.pixelSize: 11
    }

    Label {
        Layout.fillWidth: true
        text: root.value
        color: "#1F2937"
        font.pixelSize: 11
        font.bold: true
        wrapMode: Text.WordWrap
        horizontalAlignment: Text.AlignRight
    }
}
