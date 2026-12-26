import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "."

ApplicationWindow {
    id: window
    width: 1180
    height: 780
    minimumWidth: 920
    minimumHeight: 640
    visible: true
    title: "Morrow"
    color: colors.canvas

    property int currentPage: 0
    property int selectedGoalForTask: -1
    property int selectedRewardForRedeem: -1
    property bool sessionDialogDismissed: false
    property string previousTimerState: app.timerState
    property string pageTitle: ["Today", "Learning plan", "Reward time", "Your progress", "Settings"][currentPage]

    QtObject {
        id: colors
        readonly property color canvas: "#F8F5EF"
        readonly property color sidebar: "#F0E8DC"
        readonly property color paper: "#FFFCF7"
        readonly property color ink: "#342D28"
        readonly property color muted: "#6D6259"
        readonly property color faint: "#71665C"
        readonly property color line: "#E6DDD1"
        readonly property color cocoa: "#765744"
        readonly property color cocoaDark: "#5C4133"
        readonly property color sage: "#5D6A53"
    }

    function formatMinutes(value) {
        var minutes = Math.max(0, Math.floor(value || 0))
        var hours = Math.floor(minutes / 60)
        var remainder = minutes % 60
        if (hours > 0) return hours + "h " + (remainder > 0 ? remainder + "m" : "")
        return minutes + "m"
    }

    function formatTimer(seconds) {
        var value = Math.max(0, seconds || 0)
        var minutes = Math.floor(value / 60)
        var remainder = value % 60
        return String(minutes).padStart(2, "0") + ":" + String(remainder).padStart(2, "0")
    }

    function navigateToPage(page) {
        var nextPage = Math.max(0, Math.min(4, Number(page)))
        window.currentPage = nextPage

        // Move focus with a mouse-style reason so the old keyboard visual-focus
        // outline cannot linger on the previously selected navigation item.
        var navigationItem = sidebarNavigation.itemAt(nextPage)
        if (navigationItem) navigationItem.forceActiveFocus(Qt.MouseFocusReason)
    }

    function openCurrentSession() {
        if (app.timerState === "idle") return
        window.sessionDialogDismissed = false
        focusDialog.open()
    }

    function currentSessionSummary() {
        var state = app.timerState === "focus" ? "Focus"
            : (app.timerState === "break" ? "Break" : "Reward")
        return state + " · " + formatTimer(app.remainingSeconds)
            + (app.timerRunning ? "" : " · Paused")
    }

    function openTaskDialog(goalId) {
        selectedGoalForTask = goalId || -1
        taskTitle.text = ""
        taskDescription.text = ""
        taskDialog.open()
    }

    function taskGoalIndex(goalId) {
        for (var i = 0; i < app.goals.length; i++) {
            if (app.goals[i].id === goalId) return i
        }
        return 0
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // The sidebar is a quiet navigation rail, not a second dashboard.
        Rectangle {
            Layout.preferredWidth: 220
            Layout.fillHeight: true
            color: colors.sidebar

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 24
                anchors.rightMargin: 18
                anchors.topMargin: 29
                anchors.bottomMargin: 22
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    radius: 10
                    color: "#F7F1E8"
                    border.color: "#E4D9CC"
                    border.width: 1
                    Text {
                        text: "morrow"
                        color: colors.ink
                        font.family: "Noto Serif"
                        font.pixelSize: 25
                        font.weight: Font.Medium
                        anchors.left: parent.left
                        anchors.leftMargin: 13
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                Item { Layout.preferredHeight: 30 }
                Text {
                    text: "YOUR SPACE"
                    color: colors.faint
                    font.pixelSize: 9
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.5
                    leftPadding: 8
                }
                Item { Layout.preferredHeight: 11 }

                Repeater {
                    id: sidebarNavigation
                    model: [
                        { label: "Today", page: 0, glyph: "○" },
                        { label: "Learning plan", page: 1, glyph: "▤" },
                        { label: "Reward time", page: 2, glyph: "◷" },
                        { label: "Your progress", page: 3, glyph: "⌁" },
                        { label: "Settings", page: 4, glyph: "⚙" }
                    ]
                    delegate: Button {
                        focusPolicy: Qt.TabFocus
                        text: modelData.label
                        Layout.fillWidth: true
                        Layout.preferredHeight: 43
                        padding: 0
                        onClicked: window.navigateToPage(modelData.page)
                        background: Rectangle {
                            radius: 9
                            color: window.currentPage === modelData.page ? "#E3D8C9" : "transparent"
                            border.color: window.currentPage === modelData.page
                                ? "#C9B7A3"
                                : (parent.visualFocus ? "#D0C0AE" : "transparent")
                            border.width: window.currentPage === modelData.page || parent.visualFocus ? 1 : 0
                        }
                        contentItem: RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11
                            anchors.rightMargin: 10
                            spacing: 11
                            Text {
                                text: modelData.glyph
                                color: window.currentPage === modelData.page ? colors.cocoaDark : colors.muted
                                font.pixelSize: 18
                                Layout.preferredWidth: 18
                                horizontalAlignment: Text.AlignHCenter
                            }
                            Text {
                                text: modelData.label
                                color: window.currentPage === modelData.page ? colors.cocoaDark : colors.ink
                                font.pixelSize: 13
                                font.weight: window.currentPage === modelData.page ? Font.DemiBold : Font.Normal
                                Layout.fillWidth: true
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Rectangle { Layout.fillWidth: true; height: 1; color: "#DED3C5" }
                Item { Layout.preferredHeight: 14 }
                Text {
                    text: "A LITTLE, OFTEN, WELL."
                    color: colors.muted
                    font.family: "Noto Serif"
                    font.italic: true
                    font.pixelSize: 12
                }
                Text {
                    text: "Your progress belongs to you."
                    color: colors.faint
                    font.pixelSize: 10
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: colors.canvas

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 48
                anchors.rightMargin: 48
                anchors.topMargin: 30
                anchors.bottomMargin: 18
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    Text {
                        text: window.pageTitle
                        color: colors.ink
                        font.family: "Noto Serif"
                        font.pixelSize: 25
                        font.weight: Font.Medium
                    }
                    Item { Layout.fillWidth: true }
                    Button {
                        focusPolicy: Qt.TabFocus
                        visible: app.timerState !== "idle"
                        text: "Open current session"
                        onClicked: window.openCurrentSession()
                        padding: 6
                        background: Rectangle {
                            color: "transparent"
                            radius: 7
                        }
                        contentItem: RowLayout {
                            spacing: 8
                            Rectangle {
                                width: 7; height: 7; radius: 4
                                color: app.timerRunning ? colors.sage : colors.cocoa
                            }
                            Text {
                                text: window.currentSessionSummary()
                                color: colors.ink
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Open"
                                color: colors.cocoa
                                font.pixelSize: 11
                            }
                        }
                    }
                    Text {
                        visible: app.timerState === "idle"
                        text: formatMinutes(app.stats.rewardMinutes) + " to enjoy"
                        color: colors.cocoa
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                Item { Layout.preferredHeight: 19 }

                // TODAY ----------------------------------------------------
                ScrollView {
                    id: todayScroll
                    visible: window.currentPage === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ScrollBar.vertical.policy: ScrollBar.AsNeeded
                    ColumnLayout {
                        width: todayScroll.availableWidth
                        spacing: 25

                        ColumnLayout {
                            spacing: 5
                            Text {
                                text: "A good day to make a little progress."
                                color: colors.ink
                                font.family: "Noto Serif"
                                font.pixelSize: 31
                                wrapMode: Text.Wrap
                            }
                            Text {
                                text: Qt.formatDate(new Date(), "dddd, d MMMM")
                                color: colors.muted
                                font.pixelSize: 12
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Repeater {
                                model: [
                                    { label: "FOCUSED TODAY", value: formatMinutes(app.stats.todayMinutes) },
                                    { label: "CURRENT STREAK", value: app.stats.streakDays + (app.stats.streakDays === 1 ? " day" : " days") },
                                    { label: "TASKS COMPLETED", value: String(app.stats.completedTasks) }
                                ]
                                delegate: Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 53
                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 3
                                        Text {
                                            text: modelData.label
                                            color: colors.faint
                                            font.pixelSize: 9
                                            font.weight: Font.DemiBold
                                            font.letterSpacing: 1.05
                                        }
                                        Text {
                                            text: modelData.value
                                            color: colors.ink
                                            font.family: "Noto Serif"
                                            font.pixelSize: 22
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 26
                            Layout.alignment: Qt.AlignTop

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 520
                                Layout.minimumWidth: 340
                                color: colors.paper
                                border.color: colors.line
                                border.width: 1
                                radius: 13
                                implicitHeight: missionColumn.implicitHeight + 42

                                ColumnLayout {
                                    id: missionColumn
                                    anchors.fill: parent
                                    anchors.margins: 22
                                    spacing: 14
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text {
                                            text: app.timerState === "idle" ? "UP NEXT" : "SESSION IN PROGRESS"
                                            color: colors.cocoa
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                            font.letterSpacing: 1.5
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text {
                                            text: app.timerState === "idle" ? "ONE STEP AT A TIME"
                                                : (app.timerRunning ? "RUNNING" : "PAUSED")
                                            color: colors.faint
                                            font.pixelSize: 9
                                            font.letterSpacing: 0.8
                                        }
                                    }
                                    Text {
                                        visible: app.timerState !== "idle"
                                        text: app.sessionTitle
                                        color: colors.ink
                                        font.family: "Noto Serif"
                                        font.pixelSize: 25
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        visible: app.timerState !== "idle"
                                        text: app.sessionSubtitle
                                        color: colors.muted
                                        font.pixelSize: 12
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                    RowLayout {
                                        visible: app.timerState !== "idle"
                                        Layout.fillWidth: true
                                        spacing: 12
                                        Text {
                                            text: formatTimer(app.remainingSeconds)
                                            color: colors.ink
                                            font.family: "Noto Serif"
                                            font.pixelSize: 30
                                        }
                                        Text {
                                            text: app.timerRunning ? "remaining" : "remaining · paused"
                                            color: colors.muted
                                            font.pixelSize: 11
                                            Layout.alignment: Qt.AlignVCenter
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                    Text {
                                        visible: app.timerState === "idle" && app.openTasks.length > 0
                                        text: app.selectedTaskTitle
                                        color: colors.ink
                                        font.family: "Noto Serif"
                                        font.pixelSize: 25
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        visible: app.timerState === "idle" && app.openTasks.length > 0
                                        text: app.selectedGoalTitle
                                        color: colors.muted
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        visible: app.timerState === "idle" && app.openTasks.length === 0
                                        text: "Your next chapter starts here."
                                        color: colors.ink
                                        font.family: "Noto Serif"
                                        font.pixelSize: 24
                                        wrapMode: Text.Wrap
                                    }
                                    Text {
                                        visible: app.timerState === "idle" && app.openTasks.length === 0
                                        text: "Create a learning goal and add one small, specific task."
                                        color: colors.muted
                                        font.pixelSize: 12
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        Layout.fillWidth: true
                                        height: 1
                                        color: colors.line
                                    }
                                    RowLayout {
                                        visible: app.timerState === "idle" && app.openTasks.length > 0
                                        Layout.fillWidth: true
                                        spacing: 9
                                        Text { text: "SESSION LENGTH"; color: colors.faint; font.pixelSize: 9; font.weight: Font.DemiBold; font.letterSpacing: 0.8 }
                                        ComboBox {
                                            id: focusPreset
                                            model: ["25 min · classic", "50 min · deep work", "40 min · steady"]
                                            currentIndex: 0
                                            enabled: app.timerState === "idle"
                                            onActivated: app.setFocusPreset(currentIndex)
                                            implicitWidth: 190
                                            implicitHeight: 36
                                            font.pixelSize: 12
                                            contentItem: Text {
                                                leftPadding: 11
                                                rightPadding: 28
                                                text: focusPreset.displayText
                                                color: colors.ink
                                                font: focusPreset.font
                                                verticalAlignment: Text.AlignVCenter
                                                elide: Text.ElideRight
                                            }
                                            indicator: Text {
                                                text: "⌄"
                                                color: colors.cocoa
                                                font.pixelSize: 16
                                                anchors.right: parent.right
                                                anchors.rightMargin: 10
                                                anchors.verticalCenter: parent.verticalCenter
                                            }
                                            background: Rectangle {
                                                color: focusPreset.activeFocus ? colors.paper : "#F3EEE6"
                                                border.color: focusPreset.activeFocus ? colors.cocoa : colors.line
                                                border.width: focusPreset.activeFocus ? 1.4 : 1
                                                radius: 7
                                            }
                                            delegate: ItemDelegate {
                                                width: focusPreset.width
                                                height: 35
                                                highlighted: focusPreset.highlightedIndex === index
                                                contentItem: Text {
                                                    text: focusPreset.textAt(index)
                                                    color: colors.ink
                                                    font.pixelSize: 12
                                                    verticalAlignment: Text.AlignVCenter
                                                    leftPadding: 9
                                                }
                                                background: Rectangle {
                                                    color: parent.highlighted ? "#EDE4D8" : "transparent"
                                                    radius: 5
                                                }
                                            }
                                            popup: Popup {
                                                y: focusPreset.height + 4
                                                width: focusPreset.width
                                                padding: 4
                                                implicitHeight: Math.min(contentItem.implicitHeight, 190) + 8
                                                contentItem: ListView {
                                                    clip: true
                                                    implicitHeight: contentHeight
                                                    model: focusPreset.popup.visible ? focusPreset.delegateModel : null
                                                    currentIndex: focusPreset.highlightedIndex
                                                }
                                                background: Rectangle {
                                                    color: colors.paper
                                                    border.color: colors.line
                                                    radius: 8
                                                }
                                            }
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            visible: app.timerState === "idle" && app.openTasks.length > 0
                                            text: "Begin a focus session"
                                            onClicked: { app.startFocus(); window.navigateToPage(0) }
                                            contentItem: Text {
                                                text: parent.text
                                                color: colors.paper
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                                                background: Rectangle { radius: 8; color: parent.down ? "#4F382D" : (colors.cocoa); Behavior on color { ColorAnimation { duration: 120 } } }
                                            Layout.preferredHeight: 39
                                            Layout.preferredWidth: 174
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            visible: app.timerState !== "idle"
                                            text: "Return to current session"
                                            onClicked: window.openCurrentSession()
                                            contentItem: Text {
                                                text: parent.text
                                                color: colors.paper
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                                                background: Rectangle { radius: 8; color: parent.down ? "#4F382D" : (colors.cocoa); Behavior on color { ColorAnimation { duration: 120 } } }
                                            Layout.preferredHeight: 39
                                            Layout.preferredWidth: 190
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            visible: app.timerState !== "idle"
                                            text: app.timerRunning ? "Pause" : "Resume"
                                            onClicked: app.toggleTimer()
                                            contentItem: Text {
                                                text: parent.text
                                                color: colors.cocoa
                                                font.pixelSize: 12
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                                                background: Rectangle { radius: 8; color: parent.down ? "#E9DED2" : ("transparent"); border.color: colors.line; Behavior on color { ColorAnimation { duration: 120 } } }
                                            Layout.preferredHeight: 39
                                            Layout.preferredWidth: 92
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            visible: app.timerState === "idle" && app.openTasks.length === 0
                                            text: "Create a learning goal"
                                            onClicked: goalDialog.open()
                                            contentItem: Text {
                                                text: parent.text; color: colors.paper; font.pixelSize: 12
                                                font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                                                background: Rectangle { radius: 8; color: parent.down ? "#4F382D" : (colors.cocoa); Behavior on color { ColorAnimation { duration: 120 } } }
                                            Layout.preferredHeight: 39
                                            Layout.preferredWidth: 174
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            visible: app.timerState === "idle" && app.openTasks.length > 1
                                            text: "Choose task"
                                            onClicked: window.navigateToPage(1)
                                            contentItem: Text {
                                                text: parent.text; color: colors.cocoa; font.pixelSize: 12
                                                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                            }
                                                                background: Rectangle { radius: 8; color: parent.down ? "#E9DED2" : ("transparent"); border.color: colors.line; Behavior on color { ColorAnimation { duration: 120 } } }
                                            Layout.preferredHeight: 39
                                            Layout.preferredWidth: 105
                                        }
                                        Item { Layout.fillWidth: true }
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 280
                                Layout.minimumWidth: 210
                                spacing: 12
                                Text {
                                    text: "THIS WEEK"
                                    color: colors.cocoa
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1.5
                                }
                                Text {
                                    text: formatMinutes(app.stats.weekMinutes)
                                    color: colors.ink
                                    font.family: "Noto Serif"
                                    font.pixelSize: 25
                                }
                                Text {
                                    text: "of focused learning"
                                    color: colors.muted
                                    font.pixelSize: 11
                                }
                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 101
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 9
                                        Repeater {
                                            model: app.stats.week
                                            delegate: ColumnLayout {
                                                Layout.fillWidth: true
                                                Layout.fillHeight: true
                                                spacing: 5
                                                Item {
                                                    Layout.fillWidth: true
                                                    Layout.fillHeight: true
                                                    Rectangle {
                                                        width: 14
                                                        height: Math.max(4, Math.min(75, modelData.minutes / Math.max(1, weekMax()) * 75))
                                                        radius: 4
                                                        color: modelData.minutes > 0 ? colors.sage : "#EAE3D9"
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        anchors.bottom: parent.bottom
                                                    }
                                                }
                                                Text {
                                                    text: modelData.label.slice(0, 1)
                                                    color: colors.faint
                                                    font.pixelSize: 9
                                                    Layout.alignment: Qt.AlignHCenter
                                                }
                                            }
                                        }
                                    }
                                }
                                Text {
                                    text: "A steady rhythm matters more than a perfect week."
                                    color: colors.muted
                                    font.family: "Noto Serif"
                                    font.italic: true
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Your learning plan"
                                color: colors.ink
                                font.family: "Noto Serif"
                                font.pixelSize: 20
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                focusPolicy: Qt.TabFocus
                                text: "View plan"
                                onClicked: window.navigateToPage(1)
                                contentItem: Text { text: parent.text; color: colors.cocoa; font.pixelSize: 11 }
                                        background: Rectangle {
                                    radius: 5
                                    color: "transparent"
                                    border.width: parent.visualFocus ? 1 : 0
                                    border.color: parent.visualFocus ? "#D0C0AE" : "transparent"
                                }
                            }
                        }
                        Repeater {
                            model: app.goals.slice(0, 3)
                            delegate: ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 7
                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: modelData.title
                                        color: colors.ink
                                        font.pixelSize: 13
                                        font.weight: Font.DemiBold
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: modelData.completedCount + " / " + modelData.taskCount + " tasks"
                                        color: colors.muted
                                        font.pixelSize: 10
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 3
                                    radius: 2
                                    color: colors.line
                                    Rectangle {
                                        width: parent.width * (modelData.taskCount > 0 ? modelData.completedCount / modelData.taskCount : 0)
                                        height: parent.height
                                        radius: 2
                                        color: colors.sage
                                    }
                                }
                            }
                        }
                        Item { Layout.preferredHeight: 10 }
                    }
                }

                // LEARNING PLAN -------------------------------------------
                ScrollView {
                    id: planScroll
                    visible: window.currentPage === 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ColumnLayout {
                        width: planScroll.availableWidth
                        spacing: 22
                        RowLayout {
                            Layout.fillWidth: true
                            ColumnLayout {
                                spacing: 4
                                Text {
                                    text: "Make the next step clear."
                                    color: colors.ink
                                    font.family: "Noto Serif"
                                    font.pixelSize: 28
                                }
                                Text {
                                    text: "Break a bigger goal into small outcomes you can finish."
                                    color: colors.muted
                                    font.pixelSize: 12
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                focusPolicy: Qt.TabFocus
                                text: "New goal"
                                onClicked: goalDialog.open()
                                contentItem: Text { text: parent.text; color: colors.paper; font.pixelSize: 12; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        background: Rectangle { color: parent.down ? "#4F382D" : (colors.cocoa); radius: 8; Behavior on color { ColorAnimation { duration: 120 } } }
                                Layout.preferredWidth: 104; Layout.preferredHeight: 37
                            }
                            Button {
                                focusPolicy: Qt.TabFocus
                                text: "Add task"
                                onClicked: openTaskDialog(-1)
                                enabled: app.goals.length > 0
                                contentItem: Text { text: parent.text; color: parent.enabled ? colors.cocoa : colors.faint; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        background: Rectangle { color: parent.down ? "#E9DED2" : ("transparent"); border.color: colors.line; radius: 8; Behavior on color { ColorAnimation { duration: 120 } } }
                                Layout.preferredWidth: 93; Layout.preferredHeight: 37
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        Text {
                            visible: app.goals.length === 0
                            text: "Nothing to work on yet. Create a goal, then add a task with a clear finish line."
                            color: colors.muted
                            font.pixelSize: 13
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                        Repeater {
                            model: app.goals
                            delegate: ColumnLayout {
                                id: goalSection
                                property var goalData: modelData
                                Layout.fillWidth: true
                                spacing: 10
                                RowLayout {
                                    Layout.fillWidth: true
                                    ColumnLayout {
                                        spacing: 3
                                        Text { text: goalSection.goalData.title; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 22 }
                                        Text { text: goalSection.goalData.description || "Learning goal"; color: colors.muted; font.pixelSize: 11; visible: !!goalSection.goalData.description }
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: goalSection.goalData.completedCount + " of " + goalSection.goalData.taskCount + " complete"
                                        color: colors.muted
                                        font.pixelSize: 10
                                    }
                                    Button {
                                        focusPolicy: Qt.TabFocus
                                        text: "Add task"
                                        onClicked: openTaskDialog(goalSection.goalData.id)
                                        contentItem: Text { text: parent.text; color: colors.cocoa; font.pixelSize: 11 }
                                                background: Rectangle { radius: 5; color: parent.down ? "#F3E6E0" : "transparent" }
                                    }
                                    Button {
                                        focusPolicy: Qt.TabFocus
                                        text: "Remove"
                                        onClicked: { deleteGoalDialog.goalId = goalSection.goalData.id; deleteGoalDialog.open() }
                                        contentItem: Text { text: parent.text; color: colors.faint; font.pixelSize: 10 }
                                                background: Rectangle { radius: 5; color: parent.down ? "#F3E6E0" : "transparent" }
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 3; radius: 2; color: colors.line
                                    Rectangle {
                                        width: parent.width * (goalSection.goalData.taskCount > 0 ? goalSection.goalData.completedCount / goalSection.goalData.taskCount : 0)
                                        height: parent.height; radius: 2; color: colors.sage
                                    }
                                }
                                Repeater {
                                    model: app.tasks.filter(function(task) { return task.goalId === goalSection.goalData.id })
                                    delegate: RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: 9
                                        Layout.preferredHeight: 52
                                        spacing: 12
                                        Button {
                                            id: taskCompletionToggle
                                            focusPolicy: Qt.TabFocus
                                            Layout.preferredWidth: 24
                                            Layout.minimumWidth: 24
                                            Layout.maximumWidth: 24
                                            Layout.preferredHeight: 24
                                            Layout.minimumHeight: 24
                                            Layout.maximumHeight: 24
                                            Layout.alignment: Qt.AlignVCenter
                                            padding: 0
                                            onClicked: app.setTaskCompleted(modelData.id, !modelData.completed)
                                            Accessible.name: modelData.completed ? "Reopen task" : "Complete task"
                                            background: Rectangle {
                                                radius: width / 2
                                                color: modelData.completed
                                                    ? (taskCompletionToggle.down ? "#53604B" : colors.sage)
                                                    : (taskCompletionToggle.down ? "#E9DED2" : colors.paper)
                                                border.color: modelData.completed ? colors.sage : colors.faint
                                                border.width: 1.2
                                                Behavior on color { ColorAnimation { duration: 135 } }
                                            }
                                            contentItem: Item {
                                                implicitWidth: 24
                                                implicitHeight: 24
                                                visible: modelData.completed
                                                Item {
                                                    width: 14
                                                    height: 12
                                                    anchors.centerIn: parent
                                                    Rectangle {
                                                        x: 0; y: 6; width: 6; height: 2; radius: 1
                                                        color: colors.paper
                                                        rotation: 45
                                                    }
                                                    Rectangle {
                                                        x: 3.8; y: 4.8; width: 10; height: 2; radius: 1
                                                        color: colors.paper
                                                        rotation: -48
                                                    }
                                                }
                                            }
                                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 120
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 2
                                            Text {
                                                text: modelData.title
                                                color: modelData.completed ? colors.muted : colors.ink
                                                font.pixelSize: 12
                                                font.strikeout: modelData.completed
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                text: modelData.description || (modelData.estimatedMinutes + " min suggested")
                                                color: colors.faint
                                                font.pixelSize: 10
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }
                                        Text {
                                            visible: !modelData.completed && modelData.id === app.selectedTaskId
                                            text: "Selected"
                                            color: colors.sage
                                            font.pixelSize: 10
                                            font.weight: Font.DemiBold
                                            Layout.alignment: Qt.AlignVCenter
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: !modelData.completed && modelData.id !== app.selectedTaskId
                                            text: "Focus"
                                            onClicked: { app.selectTask(modelData.id); window.navigateToPage(0) }
                                            contentItem: Text { text: parent.text; color: colors.cocoa; font.pixelSize: 11 }
                                            background: Rectangle { radius: 5; color: parent.down ? "#E9DED2" : "transparent" }
                                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            Layout.alignment: Qt.AlignVCenter
                                            text: modelData.completed ? "Reopen" : "Complete"
                                            onClicked: app.setTaskCompleted(modelData.id, !modelData.completed)
                                            contentItem: Text {
                                                text: parent.text
                                                color: modelData.completed ? colors.cocoa : colors.sage
                                                font.pixelSize: 11
                                            }
                                            background: Rectangle {
                                                radius: 5
                                                color: parent.down ? "#E9DED2" : "transparent"
                                            }
                                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        }
                                        Button {
                                            focusPolicy: Qt.TabFocus
                                            Layout.alignment: Qt.AlignVCenter
                                            visible: !modelData.completed
                                            text: "×"
                                            onClicked: app.deleteTask(modelData.id)
                                            contentItem: Text { text: parent.text; color: colors.faint; font.pixelSize: 16 }
                                            background: Rectangle { radius: 5; color: parent.down ? "#F3E6E0" : "transparent" }
                                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        }
                                    }
                                }
                                Rectangle { Layout.fillWidth: true; height: 1; color: colors.line; Layout.topMargin: 5 }
                            }
                        }
                        Item { Layout.preferredHeight: 10 }
                    }
                }

                // REWARDS --------------------------------------------------
                ScrollView {
                    id: rewardsScroll
                    visible: window.currentPage === 2
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ColumnLayout {
                        width: rewardsScroll.availableWidth
                        spacing: 22
                        ColumnLayout {
                            spacing: 6
                            Text {
                                text: "Time for the things you enjoy."
                                color: colors.ink
                                font.family: "Noto Serif"
                                font.pixelSize: 29
                            }
                            Text {
                                text: "Focused learning adds time to your personal reward bank. Spend it deliberately."
                                color: colors.muted
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 24
                            ColumnLayout {
                                spacing: 2
                                Text { text: "AVAILABLE TO ENJOY"; color: colors.faint; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.3 }
                                Text { text: formatMinutes(app.stats.rewardMinutes); color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 48 }
                            }
                            Item { Layout.fillWidth: true }
                            ColumnLayout {
                                spacing: 4
                                Text { text: "HOW IT ADDS UP"; color: colors.cocoa; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.2 }
                                Text { text: "3 minutes of focused learning"; color: colors.ink; font.pixelSize: 12 }
                                Text { text: "earn 1 minute of leisure time"; color: colors.muted; font.pixelSize: 12 }
                                Text { text: "Completing a task adds 2 bonus minutes."; color: colors.muted; font.pixelSize: 11 }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Your rewards"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 21 }
                            Item { Layout.fillWidth: true }
                            Button {
                                focusPolicy: Qt.TabFocus
                                text: "Add reward activity"
                                        onClicked: rewardDialog.open()
                                padding: 0
                                contentItem: Text {
                                    text: parent.text
                                    color: colors.cocoa
                                    font.pixelSize: 11
                                    horizontalAlignment: Text.AlignHCenter
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                                background: Rectangle {
                                    color: parent.down ? "#E9DED2" : ("transparent")
                                    border.color: colors.line
                                    radius: 8
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                                Layout.preferredHeight: 35; Layout.preferredWidth: 143
                            }
                        }
                        Text {
                            visible: app.rewardCategories.length === 0
                            text: "Add the activities you want to earn time for — a game, an episode, or anything you choose."
                            color: colors.muted
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                        Repeater {
                            model: app.rewardCategories
                            delegate: RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 57
                                spacing: 12
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text { text: modelData.name; color: colors.ink; font.pixelSize: 13; font.weight: Font.DemiBold }
                                    Text { text: modelData.spentSeconds > 0 ? "Enjoyed " + formatMinutes(Math.floor(modelData.spentSeconds / 60)) + " so far" : "Ready when you are"; color: colors.muted; font.pixelSize: 10 }
                                }
                                Text {
                                    text: formatMinutes(app.stats.rewardMinutes) + " available"
                                    color: colors.muted
                                    font.pixelSize: 11
                                }
                                Button {
                                    focusPolicy: Qt.TabFocus
                                    text: "Use 5 min"
                                    enabled: app.stats.rewardMinutes >= 5
                                    onClicked: app.startReward(modelData.id, 5)
                                    contentItem: Text { text: parent.text; color: parent.enabled ? colors.cocoa : colors.faint; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                                background: Rectangle { color: parent.down ? "#E9DED2" : ("transparent"); border.color: colors.line; radius: 7; Behavior on color { ColorAnimation { duration: 120 } } }
                                    Layout.preferredWidth: 92; Layout.preferredHeight: 34
                                }
                                Button {
                                    focusPolicy: Qt.TabFocus
                                    text: "Use 15 min"
                                    enabled: app.stats.rewardMinutes >= 15
                                    onClicked: app.startReward(modelData.id, 15)
                                    contentItem: Text { text: parent.text; color: parent.enabled ? colors.paper : colors.faint; font.pixelSize: 11; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                                background: Rectangle { color: !parent.enabled ? "#E7DFD5" : (parent.down ? "#4F382D" : (colors.cocoa)); radius: 7; Behavior on color { ColorAnimation { duration: 120 } } }
                                    Layout.preferredWidth: 100; Layout.preferredHeight: 34
                                }
                                Button {
                                    focusPolicy: Qt.TabFocus
                                    text: "Use 30 min"
                                    enabled: app.stats.rewardMinutes >= 30
                                    onClicked: app.startReward(modelData.id, 30)
                                    contentItem: Text { text: parent.text; color: parent.enabled ? colors.cocoa : colors.faint; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                                background: Rectangle { color: parent.down ? "#E9DED2" : ("transparent"); border.color: colors.line; radius: 7; Behavior on color { ColorAnimation { duration: 120 } } }
                                    Layout.preferredWidth: 100; Layout.preferredHeight: 34
                                }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        Text {
                            text: "The reward bank is a personal agreement, not a blocker. You choose how to use the time."
                            color: colors.muted
                            font.family: "Noto Serif"
                            font.italic: true
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                    }
                }

                // STATISTICS ----------------------------------------------
                ScrollView {
                    id: statsScroll
                    visible: window.currentPage === 3
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ColumnLayout {
                        width: statsScroll.availableWidth
                        spacing: 22
                        ColumnLayout {
                            spacing: 5
                            Text { text: "Consistency, not perfection."
                                color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 29 }
                            Text { text: "A record of the time you gave your goals."
                                color: colors.muted; font.pixelSize: 12 }
                        }
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 4
                            columnSpacing: 25
                            rowSpacing: 14
                            Repeater {
                                model: [
                                    { label: "TOTAL FOCUS", value: formatMinutes(app.stats.totalMinutes) },
                                    { label: "THIS WEEK", value: formatMinutes(app.stats.weekMinutes) },
                                    { label: "SESSIONS", value: String(app.stats.sessionCount) },
                                    { label: "CURRENT STREAK", value: app.stats.streakDays + " days" }
                                ]
                                delegate: ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text { text: modelData.label; color: colors.faint; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 0.9 }
                                    Text { text: modelData.value; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 23 }
                                }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        Text { text: "Daily focus"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 20 }
                        Item {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 175
                            RowLayout {
                                anchors.fill: parent
                                spacing: 14
                                Repeater {
                                    model: app.stats.week
                                    delegate: ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        spacing: 8
                                        Text {
                                            text: modelData.minutes > 0 ? formatMinutes(modelData.minutes) : "—"
                                            color: colors.muted
                                            font.pixelSize: 10
                                            Layout.alignment: Qt.AlignHCenter
                                        }
                                        Item {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            Rectangle {
                                                width: 22
                                                height: Math.max(4, Math.min(112, modelData.minutes / Math.max(1, weekMax()) * 112))
                                                radius: 5
                                                color: modelData.minutes > 0 ? colors.sage : "#EAE3D9"
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.bottom: parent.bottom
                                            }
                                        }
                                        Text { text: modelData.label; color: colors.faint; font.pixelSize: 10; Layout.alignment: Qt.AlignHCenter }
                                    }
                                }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        Text { text: "Recent sessions"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 20 }
                        Text {
                            visible: app.recentSessions.length === 0
                            text: "Your first focus session will appear here."
                            color: colors.muted; font.pixelSize: 12
                        }
                        Repeater {
                            model: app.recentSessions
                            delegate: RowLayout {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 42
                                spacing: 12
                                Text { text: modelData.when; color: colors.faint; font.pixelSize: 10; Layout.preferredWidth: 112 }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text { text: modelData.taskTitle; color: colors.ink; font.pixelSize: 12 }
                                    Text { text: modelData.goalTitle; color: colors.muted; font.pixelSize: 10 }
                                }
                                Text { text: modelData.minutes + " min"; color: colors.cocoa; font.pixelSize: 12; font.weight: Font.DemiBold }
                            }
                        }
                    }
                }

                // SETTINGS -------------------------------------------------
                ScrollView {
                    id: settingsScroll
                    visible: window.currentPage === 4
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    ColumnLayout {
                        width: settingsScroll.availableWidth
                        spacing: 22
                        ColumnLayout {
                            spacing: 5
                            Text {
                                text: "Make Morrow work your way."
                                color: colors.ink
                                font.family: "Noto Serif"
                                font.pixelSize: 29
                            }
                            Text {
                                text: "A few practical details about your sessions and local data."
                                color: colors.muted
                                font.pixelSize: 12
                                wrapMode: Text.Wrap
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 9
                            Text { text: "Focus sessions"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 21 }
                            Text {
                                text: "Choose a session length on the Today page. Morrow records elapsed focus time with a monotonic timer so clock changes do not distort a session."
                                color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                            Text { text: "25 minutes · classic     5-minute short break"; color: colors.ink; font.pixelSize: 12 }
                            Text { text: "50 minutes · deep work   10-minute short break"; color: colors.ink; font.pixelSize: 12 }
                            Text { text: "40 minutes · steady       8-minute short break"; color: colors.ink; font.pixelSize: 12 }
                            Text { text: "A longer 20-minute break follows every fourth completed focus block."; color: colors.muted; font.pixelSize: 11 }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 9
                            Text { text: "Audio reminders"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 21 }
                            Text {
                                text: "Gentle chimes let you know when a focus block or break is nearly finished, so you can keep your attention on your work instead of watching the timer."
                                color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 14
                                Text {
                                    text: "Play audio reminders"
                                    color: colors.ink; font.pixelSize: 12
                                    Layout.fillWidth: true
                                }
                                Switch {
                                    id: audioRemindersSwitch
                                    objectName: "audioRemindersSwitch"
                                    focusPolicy: Qt.TabFocus
                                    Accessible.name: "Play audio reminders"
                                    checked: app.audioRemindersEnabled
                                    onToggled: app.setAudioRemindersEnabled(checked)
                                    indicator: Rectangle {
                                        x: 0
                                        y: (audioRemindersSwitch.height - 25) / 2
                                        implicitWidth: 46
                                        implicitHeight: 25
                                        radius: 13
                                        color: audioRemindersSwitch.checked ? colors.sage : "#E7DED2"
                                        border.color: audioRemindersSwitch.checked ? colors.sage : "#CFC2B3"
                                        border.width: 1
                                        Rectangle {
                                            width: 19; height: 19; radius: 10
                                            y: 2
                                            x: audioRemindersSwitch.checked ? 24 : 2
                                            color: colors.paper
                                            border.color: "#D8CEC2"
                                            border.width: 0.6
                                            Behavior on x { NumberAnimation { duration: 130 } }
                                        }
                                    }
                                    contentItem: Item { }
                                    Layout.preferredWidth: 46
                                    Layout.preferredHeight: 30
                                }
                            }
                            Text {
                                text: "5-minute heads-up · 1-minute warning · focus complete · break complete. Works while Morrow is in the system tray."
                                color: colors.faint; font.pixelSize: 11; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text { text: "System tray"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 21 }
                            Text {
                                text: app.trayAvailable
                                    ? "Morrow stays available in the system tray. Closing the main window during a session hides it there; the timer keeps running."
                                    : "No system tray was detected. Closing Morrow ends the application and safely records or refunds the current session."
                                color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: dangerColumn.implicitHeight + 34
                            color: "#F7F0EA"
                            border.color: "#E5CFC6"
                            radius: 10
                            ColumnLayout {
                                id: dangerColumn
                                anchors.fill: parent
                                anchors.margins: 17
                                spacing: 9
                                Text { text: "Danger zone"; color: "#884C42"; font.family: "Noto Serif"; font.pixelSize: 21 }
                                Text {
                                    text: "Resetting Morrow permanently deletes your goals, tasks, focus history, streaks, reward activities and available leisure time from this device."
                                    color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
                                }
                                Button {
                                    focusPolicy: Qt.TabFocus
                                    text: "Reset all Morrow data"
                                    onClicked: { resetConfirmField.text = ""; resetDialog.open() }
                                    contentItem: Text { text: parent.text; color: "#FFF9F2"; font.pixelSize: 12; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                                background: Rectangle { color: parent.down ? "#63352E" : "#884C42"; radius: 7; Behavior on color { ColorAnimation { duration: 120 } } }
                                    Layout.preferredHeight: 38
                                    Layout.preferredWidth: 180
                                }
                            }
                        }
                        Rectangle { Layout.fillWidth: true; height: 1; color: colors.line }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text { text: "Uninstall Morrow"; color: "#884C42"; font.family: "Noto Serif"; font.pixelSize: 21 }
                            Text {
                                text: "Remove the application, its launcher, installed icons, virtual environment and local configuration. You can choose whether to keep or permanently delete your learning history."
                                color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                            Button {
                                focusPolicy: Qt.TabFocus
                                text: "Uninstall Morrow…"
                                enabled: app.uninstallAvailable
                                        onClicked: {
                                    uninstallConfirmField.text = ""
                                    uninstallDeleteData.checked = true
                                    uninstallDialog.open()
                                }
                                contentItem: Text {
                                    text: parent.text
                                    color: parent.enabled ? "#FFF9F2" : colors.faint
                                    font.pixelSize: 12; font.weight: Font.DemiBold
                                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                }
                                background: Rectangle {
                                    radius: 7
                                    color: !parent.enabled ? "#E7DFD5" : (parent.down ? "#63352E" : "#884C42")
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                }
                                Layout.preferredHeight: 38
                                Layout.preferredWidth: 180
                            }
                            Text {
                                text: app.uninstallAvailable
                                    ? "Standalone uninstaller: ~/.local/bin/morrow-uninstall"
                                    : "The standalone uninstaller is not installed yet. Run ./uninstall.sh from the extracted Morrow folder."
                                color: colors.faint; font.pixelSize: 11; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                            Text {
                                text: "Command line: ~/.local/bin/morrow-uninstall --delete-data"
                                color: colors.muted; font.family: "monospace"; font.pixelSize: 10; wrapMode: Text.Wrap; Layout.fillWidth: true
                            }
                        }
                        Text { text: "Your data stays on this device. Morrow does not require an account."; color: colors.faint; font.family: "Noto Serif"; font.italic: true; font.pixelSize: 11 }
                    }
                }

                // SESSION STRIP -------------------------------------------
                Rectangle {
                    visible: app.lastMessage.length > 0
                    Layout.fillWidth: true
                    Layout.preferredHeight: 38
                    color: "#EEE7DC"
                    radius: 7
                    Layout.topMargin: 12
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 13
                        anchors.rightMargin: 7
                        Text { text: app.lastMessage; color: colors.cocoaDark; font.pixelSize: 11; Layout.fillWidth: true; elide: Text.ElideRight }
                        Button {
                            focusPolicy: Qt.TabFocus
                            text: "×"
                            onClicked: app.clearMessage()
                            contentItem: Text { text: parent.text; color: colors.muted; font.pixelSize: 16; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                background: Rectangle { radius: 5; color: parent.down ? "#F3E6E0" : "transparent" }
                            Layout.preferredWidth: 25; Layout.preferredHeight: 27
                        }
                    }
                }
            }
        }
    }

    function weekMax() {
        var maximum = 0
        for (var i = 0; i < app.stats.week.length; i++)
            maximum = Math.max(maximum, app.stats.week[i].minutes)
        return maximum
    }

    // FOCUS WINDOW: deliberately stripped back to timer, task and two actions.
    Dialog {
        id: focusDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(520, window.width - 50)
        padding: 28
        closePolicy: Popup.NoAutoClose
        onClosed: {
            if (app.timerState !== "idle") window.sessionDialogDismissed = true
        }
        background: Rectangle { color: colors.paper; border.color: colors.line; radius: 15 }
        contentItem: ColumnLayout {
            spacing: 18
            RowLayout {
                Layout.fillWidth: true
                Text { text: app.timerLabel; color: colors.cocoa; font.pixelSize: 9; font.weight: Font.Bold; font.letterSpacing: 1.5 }
                Item { Layout.fillWidth: true }
                Button {
                    focusPolicy: Qt.TabFocus
                    text: "Close"
                    hoverEnabled: true
                    onClicked: { window.sessionDialogDismissed = true; focusDialog.close() }
                    contentItem: Text { text: parent.text; color: colors.muted; font.pixelSize: 11; verticalAlignment: Text.AlignVCenter }
                    background: Rectangle {
                        radius: 6
                        color: parent.down ? "#E9DED2" : "transparent"
                        Behavior on color { ColorAnimation { duration: 120 } }
                    }
                }
            }
            Text {
                text: app.sessionTitle
                color: colors.ink
                font.family: "Noto Serif"
                font.pixelSize: 22
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
            Text {
                text: app.sessionSubtitle
                color: colors.muted
                font.pixelSize: 11
            }
            Item { Layout.preferredHeight: 5 }
            Text {
                text: formatTimer(app.remainingSeconds)
                color: colors.ink
                font.family: "Noto Serif"
                font.pixelSize: 72
                Layout.alignment: Qt.AlignHCenter
            }
            Rectangle {
                Layout.fillWidth: true
                height: 4
                radius: 2
                color: colors.line
                Rectangle {
                    width: parent.width * (app.timerDurationSeconds > 0 ? app.remainingSeconds / app.timerDurationSeconds : 0)
                    height: parent.height
                    radius: 2
                    color: app.timerState === "break" ? colors.sage : colors.cocoa
                }
            }
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: 10
                PopupActionButton {
                    visible: (app.timerState === "focus" || app.timerState === "reward") && !app.timerRunning
                    text: "Continue"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                    onClicked: app.resumeTimer()
                    Layout.preferredWidth: 115; Layout.preferredHeight: 39
                }
                PopupActionButton {
                    visible: (app.timerState === "focus" || app.timerState === "reward") && app.timerRunning
                    text: app.timerState === "reward" ? "Pause reward" : "Pause"
                    accentColor: colors.cocoa; onClicked: app.pauseTimer()
                    Layout.preferredWidth: 95; Layout.preferredHeight: 39
                }
                PopupActionButton {
                    visible: app.timerState === "focus"
                    text: "Finish block"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                    onClicked: app.finishFocus()
                    Layout.preferredWidth: 125; Layout.preferredHeight: 39
                }
                PopupActionButton {
                    visible: app.timerState === "reward"
                    text: "End reward"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                    onClicked: app.finishReward()
                    Layout.preferredWidth: 120; Layout.preferredHeight: 39
                }
                PopupActionButton {
                    visible: app.timerState === "break"
                    text: app.timerRunning ? "Pause break" : "Resume break"
                    accentColor: colors.cocoa
                    onClicked: app.timerRunning ? app.pauseTimer() : app.startBreak()
                    Layout.preferredWidth: 115; Layout.preferredHeight: 39
                }
                PopupActionButton {
                    visible: app.timerState === "break"
                    text: "Back to learning"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                    onClicked: { app.skipBreak(); focusDialog.close() }
                    Layout.preferredWidth: 130; Layout.preferredHeight: 39
                }
            }
            Text {
                text: app.timerState === "break" ? "Rest is part of the work. Your session remains on Today." : (app.timerState === "reward" ? "Unused time is returned if you end this early." : "Close this timer view whenever you like; your session remains on Today.")
                color: colors.faint
                font.family: "Noto Serif"
                font.italic: true
                font.pixelSize: 11
                Layout.alignment: Qt.AlignHCenter
            }
        }
    }

    Dialog {
        id: goalDialog
        modal: true
        anchors.centerIn: parent
        width: 455
        padding: 22
        background: Rectangle { color: colors.paper; border.color: colors.line; radius: 12 }
        header: Rectangle {
            implicitHeight: 42
            color: colors.sidebar
            radius: 9
            Text { text: "New learning goal"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 17; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        footer: Item {
            implicitHeight: 52
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 8
                anchors.bottomMargin: 8
            spacing: 8
            Item { Layout.fillWidth: true }
            PopupActionButton {
                text: "Cancel"; accentColor: colors.cocoa; onClicked: goalDialog.reject()
                Layout.preferredWidth: 90; Layout.preferredHeight: 36
            }
            PopupActionButton {
                text: "Save goal"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                enabled: goalTitle.text.trim().length > 0; onClicked: goalDialog.accept()
                Layout.preferredWidth: 105; Layout.preferredHeight: 36
            }
        
            }
        }
        onAccepted: { app.createGoal(goalTitle.text, goalDescription.text); goalTitle.text = ""; goalDescription.text = "" }
        contentItem: ColumnLayout {
            spacing: 11
            Text { text: "What would you like to learn?"; color: colors.muted; font.pixelSize: 11 }
            TextField {
                id: goalTitle; Layout.fillWidth: true; Layout.preferredHeight: 39; placeholderText: "e.g. Physics — mechanics"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? colors.cocoa : colors.line; border.width: parent.activeFocus ? 1.4 : 1; radius: 7 }
            }
            TextField {
                id: goalDescription; Layout.fillWidth: true; Layout.preferredHeight: 39; placeholderText: "A short description (optional)"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? colors.cocoa : colors.line; border.width: parent.activeFocus ? 1.4 : 1; radius: 7 }
            }
        }
    }

    Dialog {
        id: taskDialog
        modal: true
        anchors.centerIn: parent
        width: 480
        padding: 22
        background: Rectangle { color: colors.paper; border.color: colors.line; radius: 12 }
        header: Rectangle {
            implicitHeight: 42; color: colors.sidebar; radius: 9
            Text { text: "Add a learning task"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 17; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        onOpened: {
            if (selectedGoalForTask > 0) goalCombo.currentIndex = taskGoalIndex(selectedGoalForTask)
            else goalCombo.currentIndex = 0
        }
        onAccepted: {
            var goal = app.goals.length > 0 ? app.goals[goalCombo.currentIndex] : null
            if (goal) app.createTask(goal.id, taskTitle.text, taskDescription.text, parseInt(taskEstimate.text) || 25)
            taskTitle.text = ""; taskDescription.text = ""; taskEstimate.text = "25"
        }
        footer: Item {
            implicitHeight: 52
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 8
                anchors.bottomMargin: 8
            spacing: 8; Item { Layout.fillWidth: true }
            PopupActionButton {
                text: "Cancel"; accentColor: colors.cocoa; onClicked: taskDialog.reject()
                Layout.preferredWidth: 90; Layout.preferredHeight: 36
            }
            PopupActionButton {
                text: "Save task"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                enabled: taskTitle.text.trim().length > 0 && app.goals.length > 0; onClicked: taskDialog.accept()
                Layout.preferredWidth: 105; Layout.preferredHeight: 36
            }
        
            }
        }
        contentItem: ColumnLayout {
            spacing: 10
            Text { text: "Choose one clear outcome to work towards."; color: colors.muted; font.pixelSize: 11 }
            ComboBox {
                id: goalCombo
                Layout.fillWidth: true; implicitHeight: 38
                model: app.goals; textRole: "title"; valueRole: "id"
                contentItem: Text { leftPadding: 11; rightPadding: 28; text: goalCombo.displayText; color: colors.ink; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight }
                indicator: Text { text: "⌄"; color: colors.cocoa; font.pixelSize: 16; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter }
                background: Rectangle { color: goalCombo.activeFocus ? colors.paper : "#F3EEE6"; border.color: goalCombo.activeFocus ? colors.cocoa : colors.line; radius: 7 }
                delegate: ItemDelegate {
                    width: goalCombo.width; height: 35; highlighted: goalCombo.highlightedIndex === index
                    contentItem: Text { text: goalCombo.textAt(index); color: colors.ink; font.pixelSize: 12; verticalAlignment: Text.AlignVCenter; leftPadding: 9 }
                    background: Rectangle { color: parent.highlighted ? "#EDE4D8" : (parent.hovered ? "#F6F1EA" : "transparent"); radius: 5 }
                }
                popup: Popup {
                    y: goalCombo.height + 4; width: goalCombo.width; padding: 4
                    implicitHeight: Math.min(contentItem.implicitHeight, 210) + 8
                    contentItem: ListView { clip: true; implicitHeight: contentHeight; model: goalCombo.popup.visible ? goalCombo.delegateModel : null; currentIndex: goalCombo.highlightedIndex }
                    background: Rectangle { color: colors.paper; border.color: colors.line; radius: 8 }
                }
            }
            TextField {
                id: taskTitle; Layout.fillWidth: true; Layout.preferredHeight: 39; placeholderText: "e.g. Solve three energy problems"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? colors.cocoa : colors.line; border.width: parent.activeFocus ? 1.4 : 1; radius: 7 }
            }
            TextField {
                id: taskDescription; Layout.fillWidth: true; Layout.preferredHeight: 39; placeholderText: "What does done look like? (optional)"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? colors.cocoa : colors.line; border.width: parent.activeFocus ? 1.4 : 1; radius: 7 }
            }
            RowLayout {
                Text { text: "Suggested focus time"; color: colors.muted; font.pixelSize: 11 }
                Item { Layout.fillWidth: true }
                TextField {
                    id: taskEstimate; text: "25"; Layout.preferredWidth: 66; Layout.preferredHeight: 36; horizontalAlignment: TextInput.AlignHCenter; inputMethodHints: Qt.ImhDigitsOnly
                    color: colors.ink; font.pixelSize: 12
                    background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? colors.cocoa : colors.line; radius: 7 }
                }
                Text { text: "min"; color: colors.muted; font.pixelSize: 11 }
            }
        }
    }

    Dialog {
        id: rewardDialog
        modal: true; anchors.centerIn: parent; width: 450; padding: 22
        background: Rectangle { color: colors.paper; border.color: colors.line; radius: 12 }
        header: Rectangle {
            implicitHeight: 42; color: colors.sidebar; radius: 9
            Text { text: "Add a reward activity"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 17; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        footer: Item {
            implicitHeight: 52
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 8
                anchors.bottomMargin: 8
            spacing: 8; Item { Layout.fillWidth: true }
            PopupActionButton {
                text: "Cancel"; accentColor: colors.cocoa; onClicked: rewardDialog.reject()
                Layout.preferredWidth: 90; Layout.preferredHeight: 36
            }
            PopupActionButton {
                text: "Save activity"; primary: true; accentColor: colors.cocoa; accentHoverColor: "#6D4F3E"
                enabled: rewardName.text.trim().length > 0; onClicked: rewardDialog.accept()
                Layout.preferredWidth: 115; Layout.preferredHeight: 36
            }
        
            }
        }
        onAccepted: { app.createRewardCategory(rewardName.text); rewardName.text = "" }
        contentItem: ColumnLayout {
            spacing: 10
            Text { text: "What would you like to earn time for?"; color: colors.muted; font.pixelSize: 11 }
            TextField {
                id: rewardName; Layout.fillWidth: true; Layout.preferredHeight: 39; placeholderText: "e.g. Gaming, a film, reading"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? colors.cocoa : colors.line; border.width: parent.activeFocus ? 1.4 : 1; radius: 7 }
            }
        }
    }

    Dialog {
        id: deleteGoalDialog
        property int goalId: -1
        modal: true; anchors.centerIn: parent; width: 440; padding: 22
        background: Rectangle { color: colors.paper; border.color: colors.line; radius: 12 }
        header: Rectangle {
            implicitHeight: 42; color: colors.sidebar; radius: 9
            Text { text: "Remove this goal?"; color: colors.ink; font.family: "Noto Serif"; font.pixelSize: 17; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        footer: Item {
            implicitHeight: 52
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 8
                anchors.bottomMargin: 8
            spacing: 8; Item { Layout.fillWidth: true }
            PopupActionButton {
                text: "Keep goal"; accentColor: colors.cocoa; onClicked: deleteGoalDialog.reject()
                Layout.preferredWidth: 100; Layout.preferredHeight: 36
            }
            PopupActionButton {
                text: "Remove"; danger: true; onClicked: deleteGoalDialog.accept()
                Layout.preferredWidth: 95; Layout.preferredHeight: 36
            }
        
            }
        }
        onAccepted: app.deleteGoal(goalId)
        contentItem: Text {
            text: "The goal and its tasks will be removed. Recorded focus sessions will remain in your statistics."
            color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.preferredWidth: 350
        }
    }

    Dialog {
        id: resetDialog
        modal: true; anchors.centerIn: parent; width: 500; padding: 22
        background: Rectangle { color: colors.paper; border.color: "#E5CFC6"; radius: 12 }
        header: Rectangle {
            implicitHeight: 42; color: "#F1E2DA"; radius: 9
            Text { text: "Reset all Morrow data?"; color: "#884C42"; font.family: "Noto Serif"; font.pixelSize: 17; anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter }
        }
        footer: Item {
            implicitHeight: 52
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 8
                anchors.bottomMargin: 8
            spacing: 8; Item { Layout.fillWidth: true }
            PopupActionButton {
                text: "Cancel"; accentColor: colors.cocoa; onClicked: resetDialog.reject()
                Layout.preferredWidth: 90; Layout.preferredHeight: 36
            }
            PopupActionButton {
                text: "Delete everything"; danger: true
                enabled: resetConfirmField.text.trim().toUpperCase() === "RESET"; onClicked: resetDialog.accept()
                Layout.preferredWidth: 145; Layout.preferredHeight: 36
            }
        
            }
        }
        onAccepted: { app.resetAll(); resetConfirmField.text = ""; window.navigateToPage(0); window.sessionDialogDismissed = false }
        contentItem: ColumnLayout {
            spacing: 10
            Text {
                text: "This permanently removes all goals, tasks, session history, streaks, reward activities and unspent reward time from this device. This cannot be undone."
                color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
            }
            Text { text: "Type RESET to confirm."; color: "#884C42"; font.pixelSize: 11; font.weight: Font.DemiBold }
            TextField {
                id: resetConfirmField; Layout.fillWidth: true; Layout.preferredHeight: 39; placeholderText: "RESET"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle { color: "#FFFCF7"; border.color: parent.activeFocus ? "#884C42" : colors.line; radius: 7 }
            }
        }
    }


    Dialog {
        id: uninstallDialog
        modal: true
        anchors.centerIn: parent
        width: 520
        padding: 22
        background: Rectangle { color: colors.paper; border.color: "#E5CFC6"; radius: 12 }
        header: Rectangle {
            implicitHeight: 42; color: "#F1E2DA"; radius: 9
            Text {
                text: "Uninstall Morrow?"
                color: "#884C42"; font.family: "Noto Serif"; font.pixelSize: 17
                anchors.left: parent.left; anchors.leftMargin: 14; anchors.verticalCenter: parent.verticalCenter
            }
        }
        footer: Item {
            implicitHeight: 52
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22; anchors.rightMargin: 22
                anchors.topMargin: 8; anchors.bottomMargin: 8
                spacing: 8
                Item { Layout.fillWidth: true }
                PopupActionButton {
                    text: "Cancel"; accentColor: colors.cocoa
                    onClicked: uninstallDialog.reject()
                    Layout.preferredWidth: 90; Layout.preferredHeight: 36
                }
                PopupActionButton {
                    text: "Uninstall Morrow"; danger: true
                    enabled: uninstallConfirmField.text.trim().toUpperCase() === "UNINSTALL"
                    onClicked: app.requestUninstall(uninstallDeleteData.checked)
                    Layout.preferredWidth: 145; Layout.preferredHeight: 36
                }
            }
        }
        contentItem: ColumnLayout {
            spacing: 11
            Text {
                text: "Morrow will close, then remove its application files, launcher entry, installed icons, cache and configuration. This action cannot be undone."
                color: colors.muted; font.pixelSize: 12; wrapMode: Text.Wrap; Layout.fillWidth: true
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 40
                spacing: 10
                Button {
                    id: uninstallDeleteData
                    checkable: true
                    checked: true
                    hoverEnabled: true
                    focusPolicy: Qt.TabFocus
                    Layout.preferredWidth: 18
                    Layout.minimumWidth: 18
                    Layout.maximumWidth: 18
                    Layout.preferredHeight: 18
                    Layout.alignment: Qt.AlignVCenter
                    padding: 0
                    Accessible.name: "Also permanently delete learning data"
                    ToolTip.visible: hovered
                    ToolTip.text: checked ? "Learning data will be deleted" : "Learning data will be kept"
                    background: Rectangle {
                        radius: 4
                        color: uninstallDeleteData.checked
                            ? (uninstallDeleteData.down ? "#53604B" : uninstallDeleteData.hovered ? "#75836B" : colors.sage)
                            : (uninstallDeleteData.down ? "#E9DED2" : uninstallDeleteData.hovered ? "#F3EEE6" : colors.paper)
                        border.color: uninstallDeleteData.checked ? colors.sage : (uninstallDeleteData.hovered ? "#C8B6A3" : colors.faint)
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: 135 } }
                        Behavior on border.color { ColorAnimation { duration: 135 } }
                    }
                    contentItem: Item {
                        implicitWidth: 18
                        implicitHeight: 18
                        Rectangle {
                            visible: uninstallDeleteData.checked
                            width: 4.5; height: 1.8; radius: 1
                            color: colors.paper
                            x: 3.2; y: 8.8; rotation: 45
                        }
                        Rectangle {
                            visible: uninstallDeleteData.checked
                            width: 7.5; height: 1.8; radius: 1
                            color: colors.paper
                            x: 6.5; y: 7.3; rotation: -48
                        }
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    text: "Also permanently delete my goals, tasks, session history and reward balance."
                    color: colors.ink
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: uninstallDeleteData.checked = !uninstallDeleteData.checked }
                }
            }
            Text { text: "Type UNINSTALL to confirm."; color: "#884C42"; font.pixelSize: 11; font.weight: Font.DemiBold }
            TextField {
                id: uninstallConfirmField
                Layout.fillWidth: true; Layout.preferredHeight: 39
                placeholderText: "UNINSTALL"; placeholderTextColor: "#76685D"; selectByMouse: true
                color: colors.ink; font.pixelSize: 12; leftPadding: 11; rightPadding: 11
                background: Rectangle {
                    color: "#FFFCF7"
                    border.color: parent.activeFocus ? "#884C42" : colors.line
                    radius: 7
                }
            }
        }
    }

    Popup {
        id: focusCompletionToast
        parent: Overlay.overlay
        x: parent ? (parent.width - width) / 2 : 0
        y: 20
        width: 360
        height: 70
        z: 1000
        modal: false
        focus: false
        closePolicy: Popup.NoAutoClose
        padding: 12
        background: Rectangle {
            color: colors.paper
            border.color: "#D5DFCE"
            radius: 11
        }
        contentItem: RowLayout {
            spacing: 11
            Rectangle {
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 17
                color: "#E7EEE3"
                Text {
                    anchors.centerIn: parent
                    text: "✓"
                    color: colors.sage
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                }
            }
            ColumnLayout {
                spacing: 3
                Text {
                    text: "Focus block complete"
                    color: colors.ink
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                Text {
                    text: app.lastMessage
                    color: colors.muted
                    font.pixelSize: 10
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 170 }
                NumberAnimation { property: "scale"; from: 0.97; to: 1; duration: 170 }
            }
        }
        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 140 }
                NumberAnimation { property: "scale"; from: 1; to: 0.985; duration: 140 }
            }
        }
        onOpened: completionToastTimer.restart()
        Timer {
            id: completionToastTimer
            interval: 2800
            onTriggered: focusCompletionToast.close()
        }
    }

    Connections {
        target: app
        function onTimerChanged() {
            if (window.previousTimerState === "focus" && app.timerState === "break") {
                focusCompletionToast.open()
            }
            window.previousTimerState = app.timerState
            if (app.timerState === "idle") {
                if (focusDialog.visible) focusDialog.close()
                window.sessionDialogDismissed = false
            } else if (!window.sessionDialogDismissed && !focusDialog.visible) {
                focusDialog.open()
            }
        }
        function onShowRequested() {
            window.show()
            if (app.timerState !== "idle") {
                window.sessionDialogDismissed = false
                focusDialog.open()
            }
        }
    }

    onClosing: function(close) {
        close.accepted = false
        if (app.timerState !== "idle" && app.trayAvailable) {
            window.hide()
            app.notifyHiddenToTray()
        } else {
            app.requestQuit()
        }
    }

    Shortcut { sequence: "Ctrl+1"; onActivated: window.navigateToPage(0) }
    Shortcut { sequence: "Ctrl+2"; onActivated: window.navigateToPage(1) }
    Shortcut { sequence: "Ctrl+3"; onActivated: window.navigateToPage(2) }
    Shortcut { sequence: "Ctrl+4"; onActivated: window.navigateToPage(3) }
    Shortcut { sequence: "Ctrl+5"; onActivated: window.navigateToPage(4) }
    Shortcut { sequence: "Escape"; onActivated: { if (focusDialog.visible) { window.sessionDialogDismissed = true; focusDialog.close() } } }
}
