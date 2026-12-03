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
    if selectedItem <> invalid and selectedItem.Url <> invalid and selectedItem.Url <> ""
        m.Video.content = selectedItem
        m.Video.control = "play"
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
                if firstItem.Url <> invalid and firstItem.Url <> ""
                    m.Video.content = firstItem
                    m.Video.control = "play"
                end if
                m.count = 1
            end if
        end if
    end if
End Sub

