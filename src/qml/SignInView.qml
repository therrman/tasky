import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Tasky

Item {
    id: root

    function authStatusText() {
        switch (authenticator.statusKey) {
        case "not_signed_in": return qsTr("Not signed in.")
        case "signing_in": return qsTr("Signing in…")
        case "opening_browser": return qsTr("Opening browser for Google sign-in…")
        case "signed_in": return qsTr("Signed in.")
        case "sign_in_failed": return qsTr("Sign-in failed: %1").arg(authenticator.statusDetail)
        case "credentials_error": return authenticator.statusDetail
        default: return ""
        }
    }

    // Faint ambient glow behind the wordmark, built from a few concentric
    // low-opacity circles instead of pulling in an extra effects module.
    Item {
        anchors.centerIn: parent
        width: 1
        height: 1

        Repeater {
            model: [420, 300, 190]
            delegate: Rectangle {
                anchors.centerIn: parent
                width: modelData
                height: modelData
                radius: width / 2
                color: Theme.accent
                opacity: 0.035
            }
        }
    }

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.spacingLg

        ColumnLayout {
            spacing: Theme.spacingXs
            Layout.alignment: Qt.AlignHCenter

            Label {
                text: "Tasky"
                font.family: Theme.fontDisplay
                font.pixelSize: 40
                font.weight: Font.DemiBold
                color: Theme.textPrimary
                Layout.alignment: Qt.AlignHCenter
            }

            Label {
                text: qsTr("Your Google Tasks, on your desktop.")
                font.family: Theme.fontBody
                font.pixelSize: 13
                color: Theme.textSecondary
                Layout.alignment: Qt.AlignHCenter
            }
        }

        Label {
            text: root.authStatusText()
            font.family: Theme.fontMono
            font.pixelSize: 11
            color: Theme.textMuted
            Layout.alignment: Qt.AlignHCenter
            visible: text.length > 0
        }

        Button {
            id: signInButton
            text: qsTr("Sign in with Google")
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 220
            Layout.preferredHeight: 42
            onClicked: authenticator.startSignIn()

            contentItem: Text {
                text: signInButton.text
                font.family: Theme.fontBody
                font.pixelSize: 13
                font.weight: Font.Medium
                color: signInButton.hovered ? Theme.background : Theme.textPrimary
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                radius: Theme.radiusPill
                color: signInButton.hovered ? Theme.accent : "transparent"
                border.width: 1.5
                border.color: signInButton.hovered ? Theme.accent : Theme.textMuted

                Behavior on color { ColorAnimation { duration: 120 } }
                Behavior on border.color { ColorAnimation { duration: 120 } }
            }
        }
    }
}
