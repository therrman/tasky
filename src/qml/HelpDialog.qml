import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Tasky

Dialog {
    id: dialog
    modal: true
    focus: true
    anchors.centerIn: parent
    width: 560
    height: 600
    padding: Theme.spacingLg

    function openHelp() {
        helpText.text = translationManager.helpText(translationManager.language)
        open()
    }

    background: Rectangle {
        color: Theme.surface
        radius: Theme.radiusSm
        border.width: 1
        border.color: Theme.divider
    }

    contentItem: ScrollView {
        clip: true
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        Text {
            id: helpText
            width: dialog.availableWidth
            wrapMode: Text.Wrap
            textFormat: Text.MarkdownText
            color: Theme.textPrimary
            font.family: Theme.fontBody
            font.pixelSize: 13
            onLinkActivated: (link) => Qt.openUrlExternally(link)
        }
    }

    footer: Item {
        implicitHeight: closeRow.implicitHeight + Theme.spacingMd * 2

        RowLayout {
            id: closeRow
            anchors.fill: parent
            anchors.margins: Theme.spacingMd

            Item { Layout.fillWidth: true }

            Button {
                text: qsTr("Close")
                onClicked: dialog.close()

                contentItem: Text {
                    text: parent.text
                    color: Theme.background
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: Theme.radiusPill
                    color: Theme.accent
                    implicitWidth: 90
                    implicitHeight: 30
                }
            }
        }
    }
}
