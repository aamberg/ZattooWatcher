Sub init()
    m.count = 0
    m.Video = m.top.findNode("Video")
    m.RowList = m.top.findNode("RowList")
    m.BottomBar = m.top.findNode("BottomBar")
    m.ShowBar = m.top.findNode("ShowBar")
    m.HideBar = m.top.findNode("HideBar")
    m.Hint = m.top.findNode("Hint")
    m.Timer = m.top.findNode("Timer")
    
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
    
    m.RowList.observeField("rowItemSelected", "ChannelChange")
End Sub

Sub change()
    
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
            if firstRow.getChildCount() = 1
                m.BottomBar.visible = false
                m.Video.setFocus(true)
            end if
            if m.count = 0 and firstRow.getChildCount() > 0
                firstItem = firstRow.getChild(0)
                playChannelItem(firstItem)
                m.count = 1
            end if
        end if
    end if
End Sub

Sub playChannelItem(item as Object)
    if item = invalid then return

    if item.Url <> invalid and item.Url <> ""
        m.Video.content = item
        m.Video.control = "play"
        return
    end if

    if item.id = invalid or item.id = ""
        print "> HomeScreen: cannot resolve stream, missing channel id"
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
        print "> HomeScreen: stream resolution failed - "; m.ResolveTask.error
    end if
End Sub

