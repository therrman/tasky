import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import Tasky

Dialog {
    id: dialog
    modal: true
    focus: true
    anchors.centerIn: parent
    width: 380
    padding: Theme.spacingLg

    property string taskId: ""
    property string taskListId: ""
    property string taskStatus: ""
    property bool createMode: false

    signal saved(string taskId, string taskListId, string title, string notes, string due)
    signal created(string taskListId, string title, string notes, string due)
    signal moved(string taskId, string oldListId, string newListId, string title, string notes, string due, string status)

    function pad(n) {
        return n < 10 ? "0" + n : "" + n
    }

    function formatIsoToText(due) {
        if (!due)
            return ""
        const d = new Date(due)
        if (isNaN(d.getTime()))
            return ""
        return pad(d.getDate()) + "." + pad(d.getMonth() + 1) + "." + d.getFullYear()
    }

    // Returns an ISO date string, "" for "no due date", or null for unparseable input.
    function parseTextToIso(text) {
        text = text.trim()
        if (text === "")
            return ""

        const parts = text.split(".").map(s => s.trim()).filter(s => s.length > 0)
        if (parts.length !== 3)
            return null

        const day = parseInt(parts[0], 10)
        const month = parseInt(parts[1], 10)
        const year = parseInt(parts[2], 10)
        if (isNaN(day) || isNaN(month) || isNaN(year) || month < 1 || month > 12 || day < 1 || day > 31)
            return null

        const d = new Date(Date.UTC(year, month - 1, day))
        if (d.getUTCDate() !== day || d.getUTCMonth() !== month - 1)
            return null

        return d.toISOString()
    }

    function setQuickDate(daysFromToday) {
        const d = new Date()
        d.setDate(d.getDate() + daysFromToday)
        dueField.text = pad(d.getDate()) + "." + pad(d.getMonth() + 1) + "." + d.getFullYear()
    }

    function openFor(task) {
        createMode = false
        taskId = task.id
        taskListId = task.listId
        taskStatus = task.status
        titleField.text = task.title
        notesField.text = task.notes
        dueField.text = formatIsoToText(task.due)
        errorLabel.text = ""

        let listIndex = 0
        for (let i = 0; i < taskListModel.rowCount(); i++) {
            if (taskListModel.get(i).id === task.listId) {
                listIndex = i
                break
            }
        }
        listPicker.currentIndex = listIndex

        open()
        titleField.forceActiveFocus()
    }

    function openForCreate(defaultListId) {
        createMode = true
        taskId = ""
        taskListId = defaultListId
        titleField.text = ""
        notesField.text = ""
        dueField.text = ""
        errorLabel.text = ""

        let defaultIndex = 0
        for (let i = 0; i < taskListModel.rowCount(); i++) {
            if (taskListModel.get(i).id === defaultListId) {
                defaultIndex = i
                break
            }
        }
        listPicker.currentIndex = defaultIndex

        open()
        titleField.forceActiveFocus()
    }

    background: Rectangle {
        color: Theme.surface
        radius: Theme.radiusSm
        border.width: 1
        border.color: Theme.divider
    }

    contentItem: ColumnLayout {
        spacing: Theme.spacingSm

        Label {
            text: dialog.createMode ? qsTr("New task") : qsTr("Edit task")
            font.family: Theme.fontDisplay
            font.pixelSize: 16
            font.weight: Font.DemiBold
            color: Theme.textPrimary
        }

        ComboBox {
            id: listPicker
            Layout.fillWidth: true
            model: taskListModel
            textRole: "title"
            valueRole: "id"

            contentItem: Text {
                text: listPicker.displayText
                color: Theme.textPrimary
                font.family: Theme.fontBody
                font.pixelSize: 13
                leftPadding: Theme.spacingSm
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                color: Theme.surfaceHover
                radius: Theme.radiusSm
                implicitHeight: 34
            }
            popup.background: Rectangle {
                color: Theme.surface
                border.width: 1
                border.color: Theme.divider
                radius: Theme.radiusSm
            }
            delegate: ItemDelegate {
                required property string title
                width: listPicker.width
                contentItem: Text {
                    text: title
                    color: Theme.textPrimary
                    font.family: Theme.fontBody
                    font.pixelSize: 13
                }
                background: Rectangle { color: hovered ? Theme.surfaceHover : "transparent" }
            }
        }

        TextField {
            id: titleField
            Layout.fillWidth: true
            placeholderText: qsTr("Title")
            color: Theme.textPrimary
            placeholderTextColor: Theme.textMuted
            background: Rectangle {
                color: Theme.surfaceHover
                radius: Theme.radiusSm
            }
        }

        TextArea {
            id: notesField
            Layout.fillWidth: true
            Layout.preferredHeight: 80
            placeholderText: qsTr("Notes")
            wrapMode: TextArea.Wrap
            color: Theme.textPrimary
            placeholderTextColor: Theme.textMuted
            background: Rectangle {
                color: Theme.surfaceHover
                radius: Theme.radiusSm
            }
        }

        TextField {
            id: dueField
            Layout.fillWidth: true
            placeholderText: qsTr("DD.MM.YYYY")
            color: Theme.textPrimary
            placeholderTextColor: Theme.textMuted
            font.family: Theme.fontMono
            background: Rectangle {
                color: Theme.surfaceHover
                radius: Theme.radiusSm
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingSm

            Repeater {
                model: [
                    { label: qsTr("Today"), days: 0 },
                    { label: qsTr("Tomorrow"), days: 1 },
                    { label: qsTr("Next week"), days: 7 }
                ]
                delegate: Button {
                    required property var modelData
                    text: modelData.label
                    flat: true
                    onClicked: dialog.setQuickDate(modelData.days)

                    contentItem: Text {
                        text: parent.text
                        font.family: Theme.fontBody
                        font.pixelSize: 11
                        color: parent.hovered ? Theme.accent : Theme.textSecondary
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: Theme.radiusPill
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.divider
                    }
                }
            }

            Button {
                text: qsTr("No due date")
                flat: true
                onClicked: dueField.text = ""

                contentItem: Text {
                    text: parent.text
                    font.family: Theme.fontBody
                    font.pixelSize: 11
                    color: parent.hovered ? Theme.textPrimary : Theme.textSecondary
                }
                background: Rectangle { color: "transparent" }
            }

            Item { Layout.fillWidth: true }
        }

        Label {
            id: errorLabel
            text: ""
            visible: text !== ""
            color: Theme.warning
            font.family: Theme.fontBody
            font.pixelSize: 11
        }
    }

    footer: Item {
        implicitHeight: footerRow.implicitHeight + Theme.spacingMd * 2

        RowLayout {
            id: footerRow
            anchors.fill: parent
            anchors.margins: Theme.spacingMd
            spacing: Theme.spacingSm

            Item { Layout.fillWidth: true }

            Button {
                text: qsTr("Cancel")
                flat: true
                onClicked: dialog.close()

                contentItem: Text {
                    text: parent.text
                    color: Theme.textSecondary
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                background: Rectangle { color: "transparent" }
            }

            Button {
                text: qsTr("Save")
                onClicked: {
                    const iso = dialog.parseTextToIso(dueField.text)
                    if (iso === null) {
                        errorLabel.text = qsTr("Invalid date, use DD.MM.YYYY")
                        return
                    }
                    if (titleField.text.trim() === "") {
                        errorLabel.text = qsTr("Enter a task title")
                        return
                    }
                    if (dialog.createMode) {
                        dialog.created(listPicker.currentValue, titleField.text, notesField.text, iso)
                    } else if (listPicker.currentValue !== dialog.taskListId) {
                        dialog.moved(dialog.taskId, dialog.taskListId, listPicker.currentValue,
                                     titleField.text, notesField.text, iso, dialog.taskStatus)
                    } else {
                        dialog.saved(dialog.taskId, dialog.taskListId, titleField.text, notesField.text, iso)
                    }
                    dialog.close()
                }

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
                    implicitWidth: 80
                    implicitHeight: 30
                }
            }
        }
    }
}
