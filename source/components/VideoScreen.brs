Sub init()
    m.count = 0
    m.Video = m.top.findNode("Video")
    m.RowList = m.top.findNode("RowList")
    m.BottomBar = m.top.findNode("BottomBar")
    m.dockChannelLabel = m.top.findNode("dockChannelLabel")
    m.ShowBar = m.top.findNode("ShowBar")
    m.HideBar = m.top.findNode("HideBar")
    m.Hint = m.top.findNode("Hint")
    m.Timer = m.top.findNode("Timer")
    m.ErrorBanner = m.top.findNode("ErrorBanner")
    m.ErrorLabel = m.top.findNode("ErrorLabel")
    m.ErrorTimer = m.top.findNode("ErrorTimer")
    
    m.LoadTask = invalid
    m.ResolveTask = invalid
    m.ResolveRecordingTask = invalid
    m.pendingPlayItem = invalid
    m.pendingRecording = invalid
    m.isRecordingMode = false
    m.hasHandoffPlayback = false

    m.Timer.observeField("fire", "hideHint")
    m.ErrorTimer.observeField("fire", "hideError")
    m.Video.observeField("state", "onVideoStateChanged")
    m.RowList.observeField("rowItemSelected", "ChannelChange")

    selectedRec = m.global.selectedRecording
    if selectedRec <> invalid and selectedRec.id <> invalid and selectedRec.id <> ""
        m.isRecordingMode = true
        m.global.selectedRecording = invalid
        m.BottomBar.visible = false
        m.Hint.visible = false
        m.Video.loop = false
        m.Video.setFocus(true)
        playRecording(selectedRec)
    else
        handoffVideo = invalid
        if m.global.hasField("epgHandoffVideo")
            handoffVideo = m.global.epgHandoffVideo
            m.global.epgHandoffVideo = invalid
        end if

        if handoffVideo <> invalid
            adoptHandoffVideo(handoffVideo)
            m.hasHandoffPlayback = true
            m.global.Options = 1
            m.Video.setFocus(true)
        end if

        showHint()
        m.LoadTask = createObject("roSGNode", "RowListContentTask")
        m.LoadTask.observeField("content", "rowListContentChanged")
        m.LoadTask.control = "RUN"
        if not m.hasHandoffPlayback
            m.RowList.setFocus(true)
        end if
        m.RowList.rowLabelFont = M3_CreateFont(22, true)
    end if
End Sub

Sub adoptHandoffVideo(handoffVideo as Object)
    if handoffVideo = invalid then return

    if m.Video <> invalid
        m.Video.unobserveField("state")
        m.Video.control = "stop"
        m.top.removeChild(m.Video)
    end if

    handoffVideo.id = "Video"
    handoffVideo.translation = [0, 0]
    handoffVideo.width = 1920
    handoffVideo.height = 1080
    handoffVideo.enableUI = true
    handoffVideo.loop = true
    handoffVideo.visible = true

    m.top.insertChild(handoffVideo, 0)
    m.Video = handoffVideo
    m.Video.observeField("state", "onVideoStateChanged")
End Sub

Sub  hideHint()
    m.Hint.visible = false
End Sub

Sub showHint()
    m.Hint.visible = true
    m.Timer.control = "start"
End Sub

Sub optionsMenu()
    if m.global.Options = 0
        m.ShowBar.control = "start"
        m.RowList.setFocus(true)
        hideHint()
    else
        m.HideBar.control = "start"
        m.Video.setFocus(true)
        showHint()
    End if
End Sub

function onKeyEvent(key as String, press as Boolean) as Boolean 
    handled = false
    if press
        if key = "back"
            cleanupPlayback()
            handled = false
        else if key = "up" or key = "down"
            if not m.isRecordingMode
                if m.global.Options = 0
                    m.global.Options = 1
                    optionsMenu()
                else
                    m.global.Options = 0
                    optionsMenu()
                end if
            end if
            handled = true
        end if
    end if
    return handled
end function

Function ChannelChange()
    if m.RowList.content = invalid or m.RowList.rowItemFocused = invalid then return invalid
    row = m.RowList.content.getChild(m.RowList.rowItemFocused[0])
    if row = invalid then return invalid
    selectedItem = row.getChild(m.RowList.rowItemFocused[1])
    if selectedItem <> invalid
        playChannelItem(selectedItem)
    end if
End Function

Sub rowListContentChanged()
    m.RowList.content = m.LoadTask.content
    if m.RowList.content <> invalid and m.RowList.content.getChildCount() > 0
        firstRow = m.RowList.content.getChild(0)
        if firstRow <> invalid
            if firstRow.getChildCount() = 0
                showError("No channels available. Please check your login in Settings.")
                return
            end if
            if firstRow.getChildCount() = 1
                m.BottomBar.visible = false
                m.Video.setFocus(true)
            end if
            if m.count = 0 and firstRow.getChildCount() > 0
                targetIndex = 0
                requestedCid = m.global.selectedChannelId
                if requestedCid <> invalid and requestedCid <> ""
                    for i = 0 to firstRow.getChildCount() - 1
                        candidate = firstRow.getChild(i)
                        if candidate <> invalid and candidate.id = requestedCid
                            targetIndex = i
                            exit for
                        end if
                    next
                    m.global.selectedChannelId = ""
                    m.RowList.jumpToRowItem = [0, targetIndex]
                end if

                targetItem = firstRow.getChild(targetIndex)
                if m.hasHandoffPlayback
                    if targetItem <> invalid and targetItem.Title <> invalid and m.dockChannelLabel <> invalid
                        m.dockChannelLabel.text = targetItem.Title
                    end if
                    if targetItem <> invalid and m.Video <> invalid and m.Video.content <> invalid and m.Video.content.url <> invalid and m.Video.content.url <> ""
                        targetItem.Url = m.Video.content.url
                    end if
                else
                    playChannelItem(targetItem)
                end if
                m.count = 1
            end if
        end if
    else
        showError("No channels available. Please check your login in Settings.")
    end if
End Sub

Sub playChannelItem(item as Object)
    if item = invalid then return

    if m.dockChannelLabel <> invalid and item.Title <> invalid
        m.dockChannelLabel.text = item.Title
    end if

    hideError()

    if item.Url <> invalid and item.Url <> ""
        m.Video.content = item
        m.Video.control = "play"
        return
    end if

    if item.id = invalid or item.id = ""
        showError("Channel cannot be played: missing channel ID.")
        return
    end if

    m.pendingPlayItem = item
    if m.ResolveTask <> invalid
        m.ResolveTask.unobserveField("state")
        m.ResolveTask.control = "STOP"
    end if

    m.ResolveTask = createObject("roSGNode", "ResolveStreamTask")
    m.ResolveTask.channelId = item.id
    m.ResolveTask.observeField("state", "onResolveTaskStateChanged")
    m.ResolveTask.control = "RUN"
End Sub

Sub onResolveTaskStateChanged()
    if m.ResolveTask = invalid then return
    if m.ResolveTask.state <> "stop" then return

    if m.ResolveTask.streamUrl <> invalid and m.ResolveTask.streamUrl <> "" and m.pendingPlayItem <> invalid
        m.pendingPlayItem.Url = m.ResolveTask.streamUrl
        m.Video.content = m.pendingPlayItem
        m.Video.control = "play"
    else
        errDetail = m.ResolveTask.error
        if errDetail = invalid or errDetail = ""
            errDetail = "No playable stream URL returned."
        end if

        channelTitle = "this channel"
        if m.pendingPlayItem <> invalid and m.pendingPlayItem.Title <> invalid and m.pendingPlayItem.Title <> ""
            channelTitle = m.pendingPlayItem.Title
        end if
        showError("Unable to play " + channelTitle + ": " + errDetail)
        m.RowList.setFocus(true)
    end if
End Sub

Sub onVideoStateChanged()
    if m.Video.state = "error"
        if m.isRecordingMode
            showError("Playback failed for this recording.")
        else
            showError("Playback failed for this channel. Please try another channel.")
        end if
    else if m.isRecordingMode and m.Video.state = "finished"
        cleanupPlayback()
        m.top.navigationRequest = "pop"
    end if
End Sub

Sub playRecording(rec as Object)
    if rec = invalid or rec.id = invalid or rec.id = ""
        showError("Recording cannot be played: missing recording ID.")
        return
    end if

    hideError()
    m.pendingRecording = rec

    if m.ResolveRecordingTask <> invalid
        m.ResolveRecordingTask.unobserveField("state")
        m.ResolveRecordingTask.control = "STOP"
    end if

    m.ResolveRecordingTask = createObject("roSGNode", "ResolveRecordingStreamTask")
    m.ResolveRecordingTask.recordingId = rec.id
    m.ResolveRecordingTask.useMock = (m.global.useMocks = true)
    m.ResolveRecordingTask.observeField("state", "onResolveRecordingTaskStateChanged")
    m.ResolveRecordingTask.control = "RUN"
End Sub

Sub onResolveRecordingTaskStateChanged()
    if m.ResolveRecordingTask = invalid then return
    if m.ResolveRecordingTask.state <> "stop" then return

    if m.ResolveRecordingTask.streamUrl <> invalid and m.ResolveRecordingTask.streamUrl <> "" and m.pendingRecording <> invalid
        content = createObject("roSGNode", "ContentNode")
        content.url = m.ResolveRecordingTask.streamUrl
        content.streamFormat = "hls"

        recTitle = ""
        if m.pendingRecording.title <> invalid then recTitle = m.pendingRecording.title
        if m.pendingRecording.episodeTitle <> invalid and m.pendingRecording.episodeTitle <> ""
            if recTitle <> ""
                recTitle = recTitle + " — " + m.pendingRecording.episodeTitle
            else
                recTitle = m.pendingRecording.episodeTitle
            end if
        end if
        content.title = recTitle

        m.Video.content = content
        m.Video.control = "play"
        m.Video.setFocus(true)
    else
        errDetail = m.ResolveRecordingTask.error
        if errDetail = invalid or errDetail = ""
            errDetail = "No playable stream URL returned."
        end if
        showError("Unable to play recording: " + errDetail)
    end if
End Sub

Sub cleanupPlayback()
    m.Timer.control = "stop"
    m.ErrorTimer.control = "stop"
    m.Video.control = "stop"
    if m.LoadTask <> invalid
        m.LoadTask.unobserveField("content")
        m.LoadTask.control = "STOP"
        m.LoadTask = invalid
    end if
    if m.ResolveTask <> invalid
        m.ResolveTask.unobserveField("state")
        m.ResolveTask.control = "STOP"
        m.ResolveTask = invalid
    end if
    if m.ResolveRecordingTask <> invalid
        m.ResolveRecordingTask.unobserveField("state")
        m.ResolveRecordingTask.control = "STOP"
        m.ResolveRecordingTask = invalid
    end if
End Sub

Sub showError(message as String)
    m.ErrorLabel.text = message
    m.ErrorBanner.visible = true
    m.ErrorTimer.control = "stop"
    m.ErrorTimer.control = "start"
End Sub

Sub hideError()
    m.ErrorBanner.visible = false
    m.ErrorLabel.text = ""
    m.ErrorTimer.control = "stop"
End Sub

