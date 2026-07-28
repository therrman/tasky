import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import QtCore
import Tasky

SplitView {
    id: root

    property var allTasks: allTasksRaw
    property var listTasks: listTasksRaw
    property var sourceTasks: []
    property string statusFilter: "incomplete"
    property bool sortIncompleteFirst: true
    property string dateSortMode: "desc"
    property string searchQuery: ""
    property string selectedFilterKey: "all"
    property int selectedListIndex: -1
    property bool locked: true
    property bool restoredSelection: false

    Settings {
        id: viewSettings
        category: "taskListView"
        property alias statusFilter: root.statusFilter
        property alias sortIncompleteFirst: root.sortIncompleteFirst
        property alias dateSortMode: root.dateSortMode
        property string persistedFilterKey: "all"
        property string persistedListId: ""
    }

    function resetToDefaults() {
        statusFilter = "incomplete"
        sortIncompleteFirst = true
        dateSortMode = "desc"
        searchQuery = ""
        selectFilter("all")
    }

    readonly property var smartFilters: [
        { key: "all", label: qsTr("All") },
        { key: "today", label: qsTr("Today") },
        { key: "tomorrow", label: qsTr("Tomorrow") },
        { key: "nodate", label: qsTr("No due date") }
    ]

    readonly property var statusFilters: [
        { key: "all", label: qsTr("All") },
        { key: "incomplete", label: qsTr("Incomplete") },
        { key: "completed", label: qsTr("Completed") }
    ]

    readonly property var dateSortLabels: ({
        "none": qsTr("Original order"),
        "asc": qsTr("Date ↑"),
        "desc": qsTr("Date ↓")
    })

    readonly property string currentTitle: {
        if (selectedFilterKey !== "") {
            for (let i = 0; i < smartFilters.length; i++) {
                if (smartFilters[i].key === selectedFilterKey)
                    return smartFilters[i].label
            }
            return ""
        }
        if (selectedListIndex >= 0 && selectedListIndex < taskListModel.rowCount())
            return taskListModel.get(selectedListIndex).title
        return ""
    }

    function cycleDateSort() {
        dateSortMode = dateSortMode === "none" ? "asc" : (dateSortMode === "asc" ? "desc" : "none")
    }

    function formatDue(due) {
        if (!due)
            return ""
        const d = new Date(due)
        if (isNaN(d.getTime()))
            return due
        return d.getDate() + ". " + (d.getMonth() + 1) + ". " + d.getFullYear()
    }

    function pad(n) {
        return n < 10 ? "0" + n : "" + n
    }

    function dateKey(d) {
        return d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
    }

    function isOverdue(due) {
        if (!due)
            return false
        return due.substring(0, 10) < dateKey(new Date())
    }

    function normalizeText(s) {
        return (s || "").normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
    }

    function matchesSearch(task) {
        const q = normalizeText(searchQuery).trim()
        if (q === "")
            return true
        return normalizeText(task.title).includes(q) || normalizeText(task.notes).includes(q)
    }

    function selectFilter(key) {
        selectedFilterKey = key
        selectedListIndex = -1
        sourceTasks = domainFilter(key)
        viewSettings.persistedFilterKey = key
        viewSettings.persistedListId = ""
    }

    function selectList(index, id) {
        selectedListIndex = index
        selectedFilterKey = ""
        tasksClient.fetchTasks(id)
        viewSettings.persistedFilterKey = ""
        viewSettings.persistedListId = id
    }

    function restoreSelection() {
        if (viewSettings.persistedListId !== "") {
            for (let i = 0; i < taskListModel.rowCount(); i++) {
                const item = taskListModel.get(i)
                if (item.id === viewSettings.persistedListId) {
                    selectList(i, item.id)
                    return
                }
            }
        }

        selectFilter(viewSettings.persistedFilterKey || "all")
    }

    function domainFilter(key) {
        const source = allTasks || []
        if (key === "all")
            return source

        const today = dateKey(new Date())
        const tomorrowDate = new Date()
        tomorrowDate.setDate(tomorrowDate.getDate() + 1)
        const tomorrow = dateKey(tomorrowDate)

        const filtered = []
        for (let i = 0; i < source.length; i++) {
            const t = source[i]
            const dueDay = t.due ? t.due.substring(0, 10) : ""

            switch (key) {
            case "today":
                if (dueDay === today)
                    filtered.push(t)
                break
            case "tomorrow":
                if (dueDay === tomorrow)
                    filtered.push(t)
                break
            case "nodate":
                if (!t.due)
                    filtered.push(t)
                break
            }
        }
        return filtered
    }

    function incompleteCountIn(tasks) {
        let n = 0
        for (let i = 0; i < tasks.length; i++) {
            if (tasks[i].status !== "completed")
                n++
        }
        return n
    }

    function countForDomain(key) {
        return incompleteCountIn(domainFilter(key))
    }

    function countForList(listId) {
        const source = allTasks || []
        let n = 0
        for (let i = 0; i < source.length; i++) {
            if (source[i].listId === listId && source[i].status !== "completed")
                n++
        }
        return n
    }

    function sortTasks(list) {
        const arr = list.slice()
        const hasDateSort = dateSortMode === "asc" || dateSortMode === "desc"
        if (!sortIncompleteFirst && !hasDateSort)
            return arr

        arr.sort((a, b) => {
            // "Nesplněné první" is always the dominant key; date only breaks
            // ties within a completion group, so the two never fight for
            // priority regardless of the underlying sort's stability.
            if (sortIncompleteFirst) {
                const ac = a.status === "completed" ? 1 : 0
                const bc = b.status === "completed" ? 1 : 0
                if (ac !== bc)
                    return ac - bc
            }

            if (hasDateSort) {
                const aHas = !!a.due
                const bHas = !!b.due
                if (aHas !== bHas)
                    return aHas ? -1 : 1
                if (aHas && bHas && a.due !== b.due) {
                    const cmp = a.due < b.due ? -1 : 1
                    return dateSortMode === "asc" ? cmp : -cmp
                }
            }

            return 0
        })
        return arr
    }

    function applyStatusFilter() {
        const source = sourceTasks || []
        let filtered
        if (statusFilter === "all") {
            filtered = source
        } else {
            filtered = []
            for (let i = 0; i < source.length; i++) {
                const completed = source[i].status === "completed"
                if ((statusFilter === "completed") === completed)
                    filtered.push(source[i])
            }
        }
        const searched = filtered.filter(t => root.matchesSearch(t))
        taskModel.setTasks(sortTasks(searched))
    }

    function refreshTasksData() {
        const ids = []
        for (let i = 0; i < taskListModel.rowCount(); i++)
            ids.push(taskListModel.get(i).id)
        tasksClient.fetchAllTasks(ids)
        if (selectedListIndex >= 0)
            tasksClient.fetchTasks(taskListModel.get(selectedListIndex).id)
    }

    function toggleTaskStatus(task) {
        if (locked)
            return
        const newStatus = task.status === "completed" ? "needsAction" : "completed"
        sourceTasks = sourceTasks.map(t => t.id === task.id ? Object.assign({}, t, { status: newStatus }) : t)
        tasksClient.setTaskStatus(task.listId, task.id, newStatus === "completed")
    }

    function saveTaskEdit(taskId, taskListId, title, notes, due) {
        sourceTasks = sourceTasks.map(t => t.id === taskId ? Object.assign({}, t, { title, notes, due }) : t)
        tasksClient.updateTask(taskListId, taskId, title, notes, due)
    }

    function deleteTask(taskListId, taskId) {
        sourceTasks = sourceTasks.filter(t => t.id !== taskId)
        tasksClient.deleteTask(taskListId, taskId)
    }

    function createTask(taskListId, title, notes, due) {
        tasksClient.createTask(taskListId, title, notes, due)
    }

    function moveTask(taskId, oldListId, newListId, title, notes, due, status) {
        sourceTasks = sourceTasks.filter(t => t.id !== taskId)
        tasksClient.createTask(newListId, title, notes, due, status)
        tasksClient.deleteTask(oldListId, taskId)
    }

    function openCreateDialog() {
        let defaultListId = ""
        if (selectedListIndex >= 0)
            defaultListId = taskListModel.get(selectedListIndex).id
        else if (taskListModel.rowCount() > 0)
            defaultListId = taskListModel.get(0).id
        editDialog.openForCreate(defaultListId)
    }

    function focusSearch() {
        searchField.forceActiveFocus()
        searchField.selectAll()
    }

    function createTaskList(title) {
        tasksClient.createTaskList(title)
    }

    function renameTaskList(taskListId, title) {
        tasksClient.renameTaskList(taskListId, title)
    }

    function deleteTaskListAction(taskListId) {
        if (selectedListIndex >= 0 && taskListModel.get(selectedListIndex).id === taskListId)
            selectFilter("all")
        tasksClient.deleteTaskList(taskListId)
    }

    Connections {
        target: tasksClient
        function onTaskSaveSucceeded(taskId) { root.refreshTasksData() }
        function onTaskSaveFailed(taskId, message) { root.refreshTasksData() }
        function onTaskListSaveSucceeded() { tasksClient.fetchTaskLists() }
        function onTaskListSaveFailed(message) { tasksClient.fetchTaskLists() }
    }

    onAllTasksChanged: {
        if (!restoredSelection) {
            restoredSelection = true
            restoreSelection()
        } else if (selectedFilterKey !== "") {
            sourceTasks = domainFilter(selectedFilterKey)
        }
    }

    onListTasksChanged: {
        if (selectedListIndex >= 0)
            sourceTasks = listTasks
    }

    onSourceTasksChanged: applyStatusFilter()
    onStatusFilterChanged: applyStatusFilter()
    onSortIncompleteFirstChanged: applyStatusFilter()
    onDateSortModeChanged: applyStatusFilter()
    onSearchQueryChanged: applyStatusFilter()

    Binding {
        target: dockBadge
        property: "count"
        value: root.countForDomain("today")
    }

    TaskEditDialog {
        id: editDialog
        onSaved: (taskId, taskListId, title, notes, due) => root.saveTaskEdit(taskId, taskListId, title, notes, due)
        onCreated: (taskListId, title, notes, due) => root.createTask(taskListId, title, notes, due)
        onMoved: (taskId, oldListId, newListId, title, notes, due, status) =>
            root.moveTask(taskId, oldListId, newListId, title, notes, due, status)
    }

    Popup {
        id: deleteConfirm
        modal: true
        anchors.centerIn: parent
        padding: Theme.spacingLg

        property string taskId: ""
        property string taskListId: ""

        function openFor(task) {
            taskId = task.id
            taskListId = task.listId
            open()
        }

        background: Rectangle {
            color: Theme.surface
            radius: Theme.radiusSm
            border.width: 1
            border.color: Theme.divider
        }

        contentItem: ColumnLayout {
            spacing: Theme.spacingMd

            Label {
                text: qsTr("Delete task?")
                font.family: Theme.fontBody
                font.pixelSize: 13
                color: Theme.textPrimary
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Theme.spacingSm

                Button {
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: deleteConfirm.close()

                    contentItem: Text {
                        text: parent.text
                        color: Theme.textSecondary
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                    }
                    background: Rectangle { color: "transparent" }
                }

                Button {
                    text: qsTr("Delete")
                    onClicked: {
                        root.deleteTask(deleteConfirm.taskListId, deleteConfirm.taskId)
                        deleteConfirm.close()
                    }

                    contentItem: Text {
                        text: parent.text
                        color: "#FBEAEA"
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: Theme.radiusPill
                        color: "#C0392B"
                        implicitWidth: 80
                        implicitHeight: 30
                    }
                }
            }
        }
    }

    Dialog {
        id: listNameDialog
        modal: true
        focus: true
        anchors.centerIn: parent
        width: 300
        padding: Theme.spacingLg

        property bool renameMode: false
        property string listId: ""

        function openForCreate() {
            renameMode = false
            listId = ""
            nameField.text = ""
            errorLabel.text = ""
            open()
            nameField.forceActiveFocus()
        }

        function openForRename(id, currentTitle) {
            renameMode = true
            listId = id
            nameField.text = currentTitle
            errorLabel.text = ""
            open()
            nameField.forceActiveFocus()
            nameField.selectAll()
        }

        function trySave() {
            const name = nameField.text.trim()
            if (name === "") {
                errorLabel.text = qsTr("Enter a list name")
                return
            }
            if (renameMode)
                root.renameTaskList(listId, name)
            else
                root.createTaskList(name)
            close()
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
                text: listNameDialog.renameMode ? qsTr("Rename list") : qsTr("New list")
                font.family: Theme.fontDisplay
                font.pixelSize: 16
                font.weight: Font.DemiBold
                color: Theme.textPrimary
            }

            TextField {
                id: nameField
                Layout.fillWidth: true
                placeholderText: qsTr("List name")
                color: Theme.textPrimary
                placeholderTextColor: Theme.textMuted
                background: Rectangle {
                    color: Theme.surfaceHover
                    radius: Theme.radiusSm
                }
                onAccepted: listNameDialog.trySave()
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
            implicitHeight: listNameFooterRow.implicitHeight + Theme.spacingMd * 2

            RowLayout {
                id: listNameFooterRow
                anchors.fill: parent
                anchors.margins: Theme.spacingMd
                spacing: Theme.spacingSm

                Item { Layout.fillWidth: true }

                Button {
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: listNameDialog.close()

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
                    onClicked: listNameDialog.trySave()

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

    Popup {
        id: deleteListConfirm
        modal: true
        anchors.centerIn: parent
        padding: Theme.spacingLg

        property string listId: ""
        property string listTitle: ""

        function openFor(id, title) {
            listId = id
            listTitle = title
            open()
        }

        background: Rectangle {
            color: Theme.surface
            radius: Theme.radiusSm
            border.width: 1
            border.color: Theme.divider
        }

        contentItem: ColumnLayout {
            spacing: Theme.spacingMd

            Label {
                text: qsTr("Delete list „%1“ and all its tasks?").arg(deleteListConfirm.listTitle)
                font.family: Theme.fontBody
                font.pixelSize: 13
                color: Theme.textPrimary
                wrapMode: Text.WordWrap
                Layout.preferredWidth: 240
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: Theme.spacingSm

                Button {
                    text: qsTr("Cancel")
                    flat: true
                    onClicked: deleteListConfirm.close()

                    contentItem: Text {
                        text: parent.text
                        color: Theme.textSecondary
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                    }
                    background: Rectangle { color: "transparent" }
                }

                Button {
                    text: qsTr("Delete")
                    onClicked: {
                        root.deleteTaskListAction(deleteListConfirm.listId)
                        deleteListConfirm.close()
                    }

                    contentItem: Text {
                        text: parent.text
                        color: "#FBEAEA"
                        font.family: Theme.fontBody
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    background: Rectangle {
                        radius: Theme.radiusPill
                        color: "#C0392B"
                        implicitWidth: 80
                        implicitHeight: 30
                    }
                }
            }
        }
    }

    handle: Rectangle {
        implicitWidth: 1
        color: Theme.divider
    }

    Rectangle {
        SplitView.preferredWidth: 230
        SplitView.minimumWidth: 170
        color: Theme.surface

        ColumnLayout {
            anchors.fill: parent
            anchors.topMargin: Theme.spacingMd
            spacing: 2

            Repeater {
                model: root.smartFilters

                delegate: Item {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: 36

                    readonly property bool current: root.selectedFilterKey === modelData.key

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingSm
                        anchors.rightMargin: Theme.spacingSm
                        radius: Theme.radiusSm
                        color: current ? Theme.surfaceSelected : (filterArea.containsMouse ? Theme.surfaceHover : "transparent")
                    }

                    Rectangle {
                        visible: current
                        width: 3
                        height: 16
                        radius: 1.5
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.spacingSm
                    }

                    Label {
                        text: modelData.label
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: current ? Font.DemiBold : Font.Normal
                        color: current ? Theme.textPrimary : Theme.textSecondary
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spacingLg
                        anchors.right: filterCount.left
                        anchors.rightMargin: Theme.spacingSm
                        elide: Text.ElideRight
                    }

                    Label {
                        id: filterCount
                        text: root.countForDomain(modelData.key)
                        visible: text !== "0"
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        color: current ? Theme.textSecondary : Theme.textMuted
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spacingLg
                    }

                    MouseArea {
                        id: filterArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.selectFilter(modelData.key)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacingSm
                Layout.rightMargin: Theme.spacingSm
                Layout.topMargin: Theme.spacingSm
                Layout.bottomMargin: Theme.spacingSm
                height: 1
                color: Theme.divider
            }

            ListView {
                id: listsView
                Layout.fillWidth: true
                Layout.fillHeight: true
                model: taskListModel
                clip: true
                spacing: 2

                delegate: Item {
                    width: listsView.width
                    height: 36

                    required property int index
                    required property string title
                    required property string id

                    readonly property bool current: root.selectedListIndex === index

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingSm
                        anchors.rightMargin: Theme.spacingSm
                        radius: Theme.radiusSm
                        color: current ? Theme.surfaceSelected : (rowArea.containsMouse ? Theme.surfaceHover : "transparent")
                    }

                    Rectangle {
                        visible: current
                        width: 3
                        height: 16
                        radius: 1.5
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                        x: Theme.spacingSm
                    }

                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.selectList(index, id)
                    }

                    Label {
                        text: title
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        font.weight: current ? Font.DemiBold : Font.Normal
                        color: current ? Theme.textPrimary : Theme.textSecondary
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spacingLg
                        anchors.right: rowTrailing.left
                        anchors.rightMargin: Theme.spacingSm
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        id: rowTrailing
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spacingLg
                        spacing: Theme.spacingSm

                        Label {
                            visible: !root.locked
                            text: "✏️"
                            font.pixelSize: 11
                            opacity: renameArea.containsMouse ? 1 : 0.55

                            ToolTip.text: qsTr("Rename list")
                            ToolTip.visible: renameArea.containsMouse
                            ToolTip.delay: 500

                            MouseArea {
                                id: renameArea
                                anchors.margins: -6
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: listNameDialog.openForRename(id, title)
                            }
                        }

                        Label {
                            visible: !root.locked
                            text: "🗑"
                            font.pixelSize: 11
                            opacity: deleteListArea.containsMouse ? 1 : 0.55

                            ToolTip.text: qsTr("Delete list")
                            ToolTip.visible: deleteListArea.containsMouse
                            ToolTip.delay: 500

                            MouseArea {
                                id: deleteListArea
                                anchors.margins: -6
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: deleteListConfirm.openFor(id, title)
                            }
                        }

                        Label {
                            id: listCount
                            text: root.countForList(id)
                            visible: text !== "0"
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: current ? Theme.textSecondary : Theme.textMuted
                        }
                    }
                }

                footer: Item {
                    width: listsView.width
                    height: root.locked ? 0 : 36
                    visible: !root.locked

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingSm
                        anchors.rightMargin: Theme.spacingSm
                        radius: Theme.radiusSm
                        color: newListArea.containsMouse ? Theme.surfaceHover : "transparent"
                    }

                    Label {
                        text: "+ " + qsTr("New list")
                        font.family: Theme.fontBody
                        font.pixelSize: 13
                        color: Theme.textMuted
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: Theme.spacingLg
                    }

                    MouseArea {
                        id: newListArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: listNameDialog.openForCreate()
                    }
                }
            }
        }
    }

    Rectangle {
        SplitView.fillWidth: true
        color: Theme.background

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacingLg
                Layout.rightMargin: Theme.spacingLg
                Layout.topMargin: Theme.spacingMd
                Layout.bottomMargin: Theme.spacingSm
                spacing: Theme.spacingMd

                Label {
                    text: root.currentTitle
                    font.family: Theme.fontDisplay
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                    color: Theme.textPrimary
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }

                TextField {
                    id: searchField
                    Layout.preferredWidth: 180
                    placeholderText: qsTr("Search…")
                    text: root.searchQuery
                    onTextChanged: root.searchQuery = text
                    color: Theme.textPrimary
                    placeholderTextColor: Theme.textMuted
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    leftPadding: Theme.spacingMd
                    rightPadding: clearSearchButton.visible ? 24 : Theme.spacingMd

                    background: Rectangle {
                        color: Theme.surfaceHover
                        radius: Theme.radiusPill
                        implicitHeight: 28
                    }

                    Label {
                        id: clearSearchButton
                        visible: searchField.text !== ""
                        text: "×"
                        color: Theme.textMuted
                        font.pixelSize: 14
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right
                        anchors.rightMargin: Theme.spacingSm

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -6
                            cursorShape: Qt.PointingHandCursor
                            onClicked: searchField.text = ""
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theme.spacingLg
                Layout.rightMargin: Theme.spacingLg
                Layout.bottomMargin: Theme.spacingSm
                spacing: Theme.spacingSm

                Repeater {
                    model: root.statusFilters

                    delegate: Rectangle {
                        required property var modelData

                        readonly property bool current: root.statusFilter === modelData.key

                        implicitWidth: statusLabel.implicitWidth + 20
                        implicitHeight: 26
                        radius: Theme.radiusPill
                        color: current ? Theme.accentMuted : "transparent"
                        border.width: current ? 0 : 1
                        border.color: Theme.divider

                        Label {
                            id: statusLabel
                            anchors.centerIn: parent
                            text: modelData.label
                            font.family: Theme.fontBody
                            font.pixelSize: 11
                            color: current ? Theme.accent : Theme.textSecondary
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.statusFilter = modelData.key
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    id: incompleteFirstChip
                    implicitWidth: incompleteFirstLabel.implicitWidth + 20
                    implicitHeight: 26
                    radius: Theme.radiusPill
                    color: root.sortIncompleteFirst ? Theme.accentMuted : "transparent"
                    border.width: root.sortIncompleteFirst ? 0 : 1
                    border.color: Theme.divider

                    Label {
                        id: incompleteFirstLabel
                        anchors.centerIn: parent
                        text: (root.sortIncompleteFirst ? "✓ " : "✗ ") + qsTr("Incomplete first")
                        font.family: Theme.fontBody
                        font.pixelSize: 11
                        color: root.sortIncompleteFirst ? Theme.accent : Theme.textMuted
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: root.sortIncompleteFirst = !root.sortIncompleteFirst
                    }
                }

                Rectangle {
                    id: dateSortChip
                    readonly property bool active: root.dateSortMode !== "none"
                    readonly property int stateIndex: root.dateSortMode === "none" ? 0 : (root.dateSortMode === "asc" ? 1 : 2)

                    implicitWidth: dateSortContent.implicitWidth + 20
                    implicitHeight: 26
                    radius: Theme.radiusPill
                    color: active ? Theme.accentMuted : "transparent"
                    border.width: active ? 0 : 1
                    border.color: Theme.divider

                    ToolTip.text: qsTr("Click to switch to: %1").arg(root.dateSortLabels[root.dateSortMode === "none" ? "asc" : (root.dateSortMode === "asc" ? "desc" : "none")])
                    ToolTip.visible: dateSortMouseArea.containsMouse
                    ToolTip.delay: 500

                    RowLayout {
                        id: dateSortContent
                        anchors.centerIn: parent
                        spacing: 6

                        Label {
                            text: root.dateSortLabels[root.dateSortMode]
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: dateSortChip.active ? Theme.accent : Theme.textSecondary
                        }

                        RowLayout {
                            spacing: 3
                            Layout.alignment: Qt.AlignVCenter

                            Repeater {
                                model: 3
                                delegate: Rectangle {
                                    required property int index
                                    width: 4
                                    height: 4
                                    radius: 2
                                    color: index === dateSortChip.stateIndex
                                           ? (dateSortChip.active ? Theme.accent : Theme.textSecondary)
                                           : Theme.divider
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: dateSortMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.cycleDateSort()
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

            ListView {
                id: tasksView
                anchors.fill: parent
                model: taskModel
                clip: true

                add: Transition {
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
                }
                remove: Transition {
                    NumberAnimation { property: "opacity"; to: 0; duration: 150; easing.type: Easing.InCubic }
                }
                displaced: Transition {
                    NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
                }
                removeDisplaced: Transition {
                    NumberAnimation { properties: "x,y"; duration: 220; easing.type: Easing.OutCubic }
                }

                delegate: Item {
                    id: taskDelegate
                    width: tasksView.width
                    height: notes ? 66 : 44

                    required property string id
                    required property string title
                    required property string notes
                    required property string due
                    required property string status
                    required property string listId

                    readonly property bool completed: status === "completed"

                    Rectangle {
                        anchors.fill: parent
                        color: (!root.locked && rowClickArea.containsMouse) ? Theme.surfaceHover : "transparent"
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.divider
                    }

                    MouseArea {
                        id: rowClickArea
                        anchors.fill: parent
                        enabled: !root.locked
                        hoverEnabled: !root.locked
                        cursorShape: root.locked ? Qt.ArrowCursor : Qt.PointingHandCursor
                        onClicked: editDialog.openFor(taskDelegate)
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingLg
                        anchors.rightMargin: Theme.spacingLg
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: Theme.spacingMd

                            TaskStatusMark {
                                id: statusMark
                                completed: taskDelegate.completed
                                Layout.alignment: Qt.AlignVCenter

                                ToolTip.text: taskDelegate.completed ? qsTr("Mark as incomplete") : qsTr("Mark as complete")
                                ToolTip.visible: !root.locked && statusMarkArea.containsMouse
                                ToolTip.delay: 500

                                MouseArea {
                                    id: statusMarkArea
                                    anchors.margins: -6
                                    anchors.fill: parent
                                    enabled: !root.locked
                                    hoverEnabled: !root.locked
                                    cursorShape: root.locked ? Qt.ArrowCursor : Qt.PointingHandCursor
                                    onClicked: root.toggleTaskStatus(taskDelegate)
                                }
                            }

                            Label {
                                text: taskDelegate.title
                                font.family: Theme.fontBody
                                font.pixelSize: 14
                                font.strikeout: taskDelegate.completed
                                color: taskDelegate.completed ? Theme.textMuted : Theme.textPrimary
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Rectangle {
                                readonly property bool overdue: !taskDelegate.completed && root.isOverdue(taskDelegate.due)

                                visible: taskDelegate.due !== ""
                                radius: Theme.radiusPill
                                color: overdue ? Theme.warningMuted : Theme.accentMuted
                                implicitWidth: dueLabel.implicitWidth + 14
                                implicitHeight: dueLabel.implicitHeight + 6
                                Layout.alignment: Qt.AlignVCenter

                                Label {
                                    id: dueLabel
                                    anchors.centerIn: parent
                                    text: root.formatDue(taskDelegate.due)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: parent.overdue ? Theme.warning : Theme.accent
                                }
                            }

                            Label {
                                visible: !root.locked
                                text: "🗑"
                                font.pixelSize: 13
                                opacity: trashArea.containsMouse ? 1 : 0.55
                                Layout.alignment: Qt.AlignVCenter

                                ToolTip.text: qsTr("Delete task")
                                ToolTip.visible: trashArea.containsMouse
                                ToolTip.delay: 500

                                MouseArea {
                                    id: trashArea
                                    anchors.margins: -6
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: deleteConfirm.openFor(taskDelegate)
                                }
                            }
                        }

                        Label {
                            visible: taskDelegate.notes !== ""
                            text: taskDelegate.notes
                            font.family: Theme.fontBody
                            font.pixelSize: 12
                            color: Theme.textMuted
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                            Layout.leftMargin: 18 + Theme.spacingMd
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                visible: tasksView.count === 0
                spacing: Theme.spacingXs

                Label {
                    text: root.searchQuery.trim() !== "" ? qsTr("No results found") : qsTr("No tasks")
                    font.family: Theme.fontBody
                    font.pixelSize: 14
                    color: Theme.textSecondary
                    Layout.alignment: Qt.AlignHCenter
                }

                Label {
                    visible: root.searchQuery.trim() !== ""
                    text: qsTr("for “%1”").arg(root.searchQuery.trim())
                    font.family: Theme.fontBody
                    font.pixelSize: 12
                    color: Theme.textMuted
                    Layout.alignment: Qt.AlignHCenter
                }
            }
            }
        }
    }
}
