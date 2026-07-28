import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtCore
import Tasky

ApplicationWindow {
    id: window
    width: 980
    height: 640
    minimumWidth: 640
    minimumHeight: 420
    visible: true
    title: "Tasky"
    color: Theme.background

    property bool locked: true
    property string errorMessage: ""

    readonly property var languages: [
        { code: "cs", label: "Čeština" },
        { code: "en", label: "English" },
        { code: "de", label: "Deutsch" },
        { code: "es", label: "Español" },
        { code: "sk", label: "Slovenčina" }
    ]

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

    Settings {
        category: "window"
        property alias width: window.width
        property alias height: window.height
    }

    // translationManager is a C++ context property, not a QML id, so it
    // can't be the target of a `property alias` (that requires a plain
    // in-file id reference, unlike `window`/`root` elsewhere in this app).
    // Sync explicitly instead.
    Settings {
        id: i18nSettings
        category: "i18n"
        property string language: ""
    }

    Component.onCompleted: {
        if (i18nSettings.language !== "")
            translationManager.language = i18nSettings.language
        else
            i18nSettings.language = translationManager.language
    }

    Connections {
        target: translationManager
        function onLanguageChanged() { i18nSettings.language = translationManager.language }
    }

    function resetToDefaults() {
        taskListView.resetToDefaults()
        translationManager.resetToSystemDefault()
        window.width = 980
        window.height = 640
    }

    Timer {
        id: errorTimer
        interval: 4000
        onTriggered: window.errorMessage = ""
    }

    Connections {
        target: tasksClient
        function onRequestFailed(message) { window.errorMessage = message; errorTimer.restart() }
        function onTaskSaveFailed(taskId, message) { window.errorMessage = message; errorTimer.restart() }
    }

    Shortcut {
        sequence: "Ctrl+N"
        enabled: authenticator.signedIn && !window.locked
        onActivated: taskListView.openCreateDialog()
    }

    Shortcut {
        sequence: "Ctrl+F"
        enabled: authenticator.signedIn
        onActivated: taskListView.focusSearch()
    }

    Shortcut {
        sequence: "Ctrl+L"
        enabled: authenticator.signedIn
        onActivated: window.locked = !window.locked
    }

    Shortcut {
        sequences: [StandardKey.Refresh]
        enabled: authenticator.signedIn
        onActivated: {
            tasksClient.fetchTaskLists()
            taskListView.refreshTasksData()
        }
    }

    header: Rectangle {
        height: 52
        color: Theme.background

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.divider
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacingLg
            anchors.rightMargin: Theme.spacingMd
            spacing: Theme.spacingMd

            RowLayout {
                spacing: Theme.spacingSm

                Image {
                    source: "qrc:/qt/qml/Tasky/assets/icon/AppIcon.iconset/icon_128x128.png"
                    sourceSize.width: 20
                    sourceSize.height: 20
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                }

                Label {
                    text: "Tasky"
                    font.family: Theme.fontDisplay
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                    color: Theme.textPrimary
                }
            }

            Rectangle {
                id: busyDot
                visible: tasksClient.busy
                width: 6
                height: 6
                radius: 3
                color: Theme.accent
                opacity: 0.3

                SequentialAnimation on opacity {
                    running: busyDot.visible
                    loops: Animation.Infinite
                    NumberAnimation { to: 1.0; duration: 500 }
                    NumberAnimation { to: 0.3; duration: 500 }
                }
            }

            Label {
                text: window.authStatusText()
                font.family: Theme.fontBody
                font.pixelSize: 12
                color: Theme.textMuted
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            ComboBox {
                id: languagePicker
                Layout.preferredWidth: 120
                model: window.languages
                textRole: "label"
                valueRole: "code"

                Component.onCompleted: currentIndex = indexOfValue(translationManager.language)
                Connections {
                    target: translationManager
                    function onLanguageChanged() { languagePicker.currentIndex = languagePicker.indexOfValue(translationManager.language) }
                }
                onActivated: translationManager.language = currentValue

                contentItem: Text {
                    text: languagePicker.displayText
                    color: Theme.textSecondary
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    leftPadding: Theme.spacingSm
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    color: "transparent"
                    implicitHeight: 28
                }
                popup.background: Rectangle {
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.divider
                    radius: Theme.radiusSm
                }
                delegate: ItemDelegate {
                    required property string label
                    width: languagePicker.width
                    contentItem: Text {
                        text: label
                        color: Theme.textPrimary
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                    }
                    background: Rectangle { color: hovered ? Theme.surfaceHover : "transparent" }
                }
            }

            Button {
                text: "⟳  " + qsTr("Refresh")
                enabled: authenticator.signedIn
                flat: true
                onClicked: {
                    tasksClient.fetchTaskLists()
                    taskListView.refreshTasksData()
                }

                ToolTip.text: qsTr("Refresh from server (⌘R)")
                ToolTip.visible: hovered
                ToolTip.delay: 500

                contentItem: Text {
                    text: parent.text
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    color: parent.enabled
                           ? (parent.hovered ? Theme.accent : Theme.textSecondary)
                           : Theme.textMuted
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { color: "transparent" }
            }

            Button {
                text: window.locked ? "🔒" : "🔓"
                enabled: authenticator.signedIn
                flat: true
                onClicked: window.locked = !window.locked

                ToolTip.text: (window.locked ? qsTr("Unlock editing") : qsTr("Lock editing")) + " (⌘L)"
                ToolTip.visible: hovered
                ToolTip.delay: 500

                contentItem: Text {
                    text: parent.text
                    font.pixelSize: 14
                    color: !parent.enabled
                           ? Theme.textMuted
                           : (window.locked ? Theme.textSecondary : Theme.accent)
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { color: "transparent" }
            }

            Button {
                text: "✏️"
                visible: authenticator.signedIn && !window.locked
                flat: true
                onClicked: taskListView.openCreateDialog()

                ToolTip.text: qsTr("New task (⌘N)")
                ToolTip.visible: hovered
                ToolTip.delay: 500

                contentItem: Text {
                    text: parent.text
                    font.pixelSize: 13
                    color: parent.hovered ? Theme.accent : Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { color: "transparent" }
            }

            Button {
                text: "↺"
                enabled: authenticator.signedIn
                flat: true
                onClicked: window.resetToDefaults()

                ToolTip.text: qsTr("Reset view to defaults (filters, sorting, window size, language)")
                ToolTip.visible: hovered
                ToolTip.delay: 500

                contentItem: Text {
                    text: parent.text
                    font.pixelSize: 14
                    color: parent.enabled
                           ? (parent.hovered ? Theme.accent : Theme.textSecondary)
                           : Theme.textMuted
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { color: "transparent" }
            }

            Button {
                text: qsTr("Sign out")
                enabled: authenticator.signedIn
                flat: true
                onClicked: authenticator.signOut()

                contentItem: Text {
                    text: parent.text
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    color: parent.enabled
                           ? (parent.hovered ? Theme.textPrimary : Theme.textSecondary)
                           : Theme.textMuted
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { color: "transparent" }
            }

            Button {
                text: "?"
                flat: true
                onClicked: helpDialog.openHelp()

                ToolTip.text: qsTr("Help")
                ToolTip.visible: hovered
                ToolTip.delay: 500

                contentItem: Text {
                    text: parent.text
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    color: parent.hovered ? Theme.accent : Theme.textSecondary
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle {
                    radius: Theme.radiusPill
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.divider
                    implicitWidth: 22
                    implicitHeight: 22
                }
            }
        }
    }

    HelpDialog {
        id: helpDialog
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 36
            visible: window.errorMessage !== ""
            color: "#3A2020"

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingLg
                anchors.rightMargin: Theme.spacingMd
                spacing: Theme.spacingSm

                Label {
                    text: window.errorMessage
                    color: Theme.warning
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Label {
                    text: "×"
                    color: Theme.warning
                    font.pixelSize: 16

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: window.errorMessage = ""
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            SignInView {
                anchors.fill: parent
                visible: !authenticator.signedIn
            }

            TaskListView {
                id: taskListView
                anchors.fill: parent
                visible: authenticator.signedIn
                locked: window.locked
            }
        }
    }
}
