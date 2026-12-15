sub init()
    m.statusLabel = m.top.findNode("statusLabel")
    m.emptyLabel = m.top.findNode("emptyLabel")
    m.recordingsGrid = m.top.findNode("recordingsGrid")

    m.recordings = []
    m.isDeleteFocused = false
    m.lastFocusedIndex = 0
    m.pendingDeleteIndex = -1
    m.loadTask = invalid
    m.actionTask = invalid
    m.activeDialog = invalid

    m.recordingsGrid.observeField("itemFocused", "onGridItemFocused")
    m.top.observeField("focusedChild", "onFocusChanged")

    loadRecordings()
end sub

sub onFocusChanged()
    if m.top.hasFocus()
        if m.activeDialog = invalid and m.recordings.Count() > 0
            m.recordingsGrid.setFocus(true)
        end if
    end if
end sub

sub loadRecordings()
    if m.global.loggedIn <> true and m.global.useMocks <> true
        m.emptyLabel.text = "Please log in via Settings to view your recordings."
        m.emptyLabel.visible = true
        m.recordingsGrid.visible = false
        m.statusLabel.text = "Not logged in"
        return
    end if

    stopLoadTask()
    m.emptyLabel.text = "Loading recordings..."
    m.emptyLabel.visible = true
    m.recordingsGrid.visible = false
    m.statusLabel.text = "Loading..."

    m.loadTask = createObject("roSGNode", "RecordingsContentTask")
    m.loadTask.useMock = (m.global.useMocks = true)
    m.loadTask.observeField("state", "onLoadTaskStateChanged")
    m.loadTask.control = "RUN"
End sub

sub onLoadTaskStateChanged()
    if m.loadTask = invalid or m.loadTask.state <> "stop" then return

    recordings = m.loadTask.recordings
    errMsg = m.loadTask.error
    stopLoadTask()

    if errMsg <> invalid and errMsg <> ""
        m.recordings = []
        m.recordingsGrid.visible = false
        m.emptyLabel.text = "Unable to load recordings: " + errMsg
        m.emptyLabel.visible = true
        m.statusLabel.text = ""
        return
    end if

    if type(recordings) = "roArray"
        m.recordings = recordings
    else
        m.recordings = []
    end if

    renderRecordingsList(0)
end sub

sub renderRecordingsList(targetIndex as Integer)
    m.isDeleteFocused = false

    if m.recordings.Count() = 0
        m.recordingsGrid.content = invalid
        m.recordingsGrid.visible = false
        m.emptyLabel.text = "No recordings found."
        m.emptyLabel.visible = true
        m.statusLabel.text = "0 recordings"
        return
    end if

    content = createObject("roSGNode", "ContentNode")
    for each rec in m.recordings
        node = content.createChild("ContentNode")
        node.title = rec.title
        node.hdPosterUrl = rec.imageUrl
        node.addField("subtitleText", "string", false)
        node.subtitleText = rec.episodeTitle
        node.addField("metaText", "string", false)
        node.metaText = buildMetaText(rec)
        node.addField("isScheduled", "boolean", false)
        node.isScheduled = (rec.isScheduled = true)
        node.addField("deleteFocused", "boolean", false)
        node.deleteFocused = false
    next

    if targetIndex < 0 then targetIndex = 0
    if targetIndex >= m.recordings.Count() then targetIndex = m.recordings.Count() - 1
    m.lastFocusedIndex = targetIndex

    m.emptyLabel.visible = false
    m.recordingsGrid.content = content
    m.recordingsGrid.visible = true
    m.recordingsGrid.jumpToItem = targetIndex
    m.recordingsGrid.setFocus(true)
    m.statusLabel.text = m.recordings.Count().ToStr() + " recordings"
end sub

function buildMetaText(rec as Object) as String
    parts = []
    if rec.durationMinutes <> invalid and rec.durationMinutes > 0
        parts.push("Duration: " + formatDuration(rec.durationMinutes))
    end if
    if rec.startTs <> invalid and rec.startTs > 0
        parts.push("Recorded at: " + formatLocalDate(rec.startTs))
    end if
    if rec.expirationTs <> invalid and rec.expirationTs > 0
        parts.push("Available till: " + formatLocalDate(rec.expirationTs))
    end if

    text = ""
    for each part in parts
        if text <> "" then text = text + "   •   "
        text = text + part
    next
    return text
end function

function formatDuration(totalMinutes as Integer) as String
    if totalMinutes < 60
        return totalMinutes.ToStr() + " min"
    end if
    hours = Int(totalMinutes / 60)
    mins = totalMinutes mod 60
    if mins = 0
        return hours.ToStr() + "h"
    end if
    return hours.ToStr() + "h " + mins.ToStr() + "m"
end function

function formatLocalDate(unixTs as Integer) as String
    dt = CreateObject("roDateTime")
    dt.FromSeconds(unixTs)
    dt.ToLocalTime()

    d = dt.GetDayOfMonth().ToStr()
    mo = dt.GetMonth().ToStr()
    y = dt.GetYear().ToStr()
    if d.Len() < 2 then d = "0" + d
    if mo.Len() < 2 then mo = "0" + mo
    return d + "." + mo + "." + y
end function

sub onGridItemFocused()
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
    newIndex = m.recordingsGrid.itemFocused
    if newIndex = invalid or newIndex < 0 then return

    if newIndex <> m.lastFocusedIndex
        setNodeDeleteFocus(m.lastFocusedIndex, false)
        m.isDeleteFocused = false
        m.lastFocusedIndex = newIndex
    end if
end sub

sub setNodeDeleteFocus(index as Integer, focused as Boolean)
    if m.recordingsGrid.content = invalid then return
    if index < 0 or index >= m.recordingsGrid.content.getChildCount() then return
    node = m.recordingsGrid.content.getChild(index)
    if node <> invalid
        node.deleteFocused = focused
    end if
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if

    if key = "back"
        cleanupTasks()
        m.top.navigationRequest = "pop"
        return true
    end if

    if m.recordings.Count() = 0 then return false

    focusedIndex = m.recordingsGrid.itemFocused
    if focusedIndex = invalid or focusedIndex < 0 or focusedIndex >= m.recordings.Count()
        focusedIndex = m.lastFocusedIndex
    end if

    if key = "right"
        if not m.isDeleteFocused
            m.isDeleteFocused = true
            setNodeDeleteFocus(focusedIndex, true)
        end if
        return true
    else if key = "left"
        if m.isDeleteFocused
            m.isDeleteFocused = false
            setNodeDeleteFocus(focusedIndex, false)
        end if
        return true
    else if key = "OK"
        handleOkPressed(focusedIndex)
        return true
    end if

    return false
end function

sub handleOkPressed(focusedIndex as Integer)
    if focusedIndex < 0 or focusedIndex >= m.recordings.Count() then return
    rec = m.recordings[focusedIndex]
    if rec = invalid then return

    if m.isDeleteFocused
        promptDeleteRecording(focusedIndex, rec)
        return
    end if

    if rec.isScheduled = true
        m.statusLabel.text = "Scheduled for future — not yet playable"
        return
    end if

    cleanupTasks()
    m.global.selectedRecording = rec
    m.top.navigationRequest = "VideoScreen"
end sub

sub promptDeleteRecording(index as Integer, rec as Object)
    if m.actionTask <> invalid then return

    m.pendingDeleteIndex = index
    titleText = "this recording"
    if rec.title <> invalid and rec.title <> ""
        titleText = rec.title
        if rec.episodeTitle <> invalid and rec.episodeTitle <> ""
            titleText = titleText + " (" + rec.episodeTitle + ")"
        end if
    end if

    dialog = createObject("roSGNode", "Dialog")
    dialog.title = "Delete Recording"
    dialog.message = "Are you sure you want to delete """ + titleText + """?"
    dialog.buttons = ["Delete", "Cancel"]
    dialog.observeField("buttonSelected", "onDeleteDialogButtonSelected")
    dialog.observeField("wasClosed", "onDeleteDialogClosed")

    m.activeDialog = dialog
    scene = m.top.getScene()
    if scene <> invalid
        scene.dialog = dialog
    end if
end sub

sub onDeleteDialogButtonSelected(event as Object)
    buttonIdx = event.getData()
    closeActiveDialog()

    if buttonIdx = 0 and m.pendingDeleteIndex >= 0 and m.pendingDeleteIndex < m.recordings.Count()
        executeDelete(m.pendingDeleteIndex)
    else
        m.pendingDeleteIndex = -1
    end if
end sub

sub onDeleteDialogClosed()
    closeActiveDialog()
    m.pendingDeleteIndex = -1
end sub

sub closeActiveDialog()
    if m.activeDialog <> invalid
        m.activeDialog.unobserveField("buttonSelected")
        m.activeDialog.unobserveField("wasClosed")
        scene = m.top.getScene()
        if scene <> invalid and scene.dialog <> invalid and scene.dialog.isSameNode(m.activeDialog)
            scene.dialog = invalid
        end if
        m.activeDialog = invalid
    end if
    if m.recordings.Count() > 0
        m.recordingsGrid.setFocus(true)
    else
        m.top.setFocus(true)
    end if
end sub

sub executeDelete(index as Integer)
    rec = m.recordings[index]
    if rec = invalid or rec.id = invalid or rec.id = "" then return

    stopActionTask()
    m.statusLabel.text = "Deleting recording..."

    m.actionTask = createObject("roSGNode", "RecordingActionTask")
    m.actionTask.action = "delete"
    m.actionTask.recordingId = rec.id
    m.actionTask.observeField("state", "onDeleteActionStateChanged")
    m.actionTask.control = "RUN"
end sub

sub onDeleteActionStateChanged()
    if m.actionTask = invalid or m.actionTask.state <> "stop" then return

    success = (m.actionTask.success = true)
    errMsg = m.actionTask.error
    stopActionTask()

    deletedIndex = m.pendingDeleteIndex
    m.pendingDeleteIndex = -1

    if success
        if deletedIndex >= 0 and deletedIndex < m.recordings.Count()
            m.recordings.Delete(deletedIndex)
        end if
        renderRecordingsList(deletedIndex)
        m.statusLabel.text = "Recording deleted (" + m.recordings.Count().ToStr() + " total)"
    else
        if errMsg = invalid or errMsg = "" then errMsg = "Delete failed"
        m.statusLabel.text = errMsg
        if m.recordings.Count() > 0
            m.recordingsGrid.setFocus(true)
        end if
    end if
end sub

sub stopLoadTask()
    if m.loadTask <> invalid
        m.loadTask.unobserveField("state")
        m.loadTask.control = "STOP"
        m.loadTask = invalid
    end if
end sub

sub stopActionTask()
    if m.actionTask <> invalid
        m.actionTask.unobserveField("state")
        m.actionTask.control = "STOP"
        m.actionTask = invalid
    end if
end sub

sub cleanupTasks()
    stopLoadTask()
    stopActionTask()
end sub
