Sub init()
    m.count = 0
    m.Video = m.top.findNode("Video")
    m.RowList = m.top.findNode("RowList")
    m.BottomBar = m.top.findNode("BottomBar")
    m.ShowBar = m.top.findNode("ShowBar")
    m.HideBar = m.top.findNode("HideBar")
    m.Hint = m.top.findNode("Hint")
    m.Timer = m.top.findNode("Timer")
    m.ErrorBanner = m.top.findNode("ErrorBanner")
    m.ErrorLabel = m.top.findNode("ErrorLabel")
    m.ErrorTimer = m.top.findNode("ErrorTimer")
    
    m.Hint.font.size = "20"
    showHint()
    
    m.LoadTask = createObject("roSGNode", "RowListContentTask")
    m.LoadTask.observeField("content", "rowListContentChanged")
    m.LoadTask.control = "RUN"

    m.ResolveTask = invalid
    m.pendingPlayItem = invalid

    m.RowList.setFocus(true)
    m.RowList.rowLabelFont.size = "24"
    
    m.Timer.observeField("fire", "hideHint")
    m.ErrorTimer.observeField("fire", "hideError")
    m.Video.observeField("state", "onVideoStateChanged")
    
    m.RowList.observeField("rowItemSelected", "ChannelChange")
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
           if key="up" or key = "down"
                   if m.global.Options = 0
                        m.global.Options = 1
                        optionsMenu()
                   else
                        m.global.Options = 0
                        optionsMenu()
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
                playChannelItem(targetItem)
                m.count = 1
            end if
        end if
    else
        showError("No channels available. Please check your login in Settings.")
    end if
End Sub

Sub playChannelItem(item as Object)
    if item = invalid then return

    hideError()

    if item.Url <> invalid and item.Url <> ""
        m.Video.content = item
        m.Video.control = "play"
        return
    end if

    if item.id = invalid or item.id = ""
        print "> VideoScreen: cannot resolve stream, missing channel id"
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
        print "> VideoScreen: stream resolution failed - "; errDetail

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
        print "> VideoScreen: video playback error"
        showError("Playback failed for this channel. Please try another channel.")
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

