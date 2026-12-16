Sub init()
    m.rowBg = m.top.findNode("rowBg")
    m.channelLogo = m.top.findNode("channelLogo")
    m.channelTitle = m.top.findNode("channelTitle")
    m.toggleTrack = m.top.findNode("toggleTrack")
    m.toggleThumb = m.top.findNode("toggleThumb")
    m.observedNode = invalid
End Sub

Sub onContentChanged()
    if m.observedNode <> invalid
        m.observedNode.unobserveField("isFavorite")
        m.observedNode = invalid
    end if

    content = m.top.itemContent
    if content = invalid then return

    m.channelTitle.text = content.title
    if content.hdPosterUrl <> invalid and content.hdPosterUrl <> ""
        m.channelLogo.uri = content.hdPosterUrl
        m.channelLogo.visible = true
    else
        m.channelLogo.uri = ""
        m.channelLogo.visible = false
    end if

    if content.hasField("isFavorite")
        content.observeField("isFavorite", "updateAppearance")
        m.observedNode = content
    end if

    updateAppearance()
End Sub

Sub onFocusChanged()
    updateAppearance()
End Sub

Sub updateAppearance()
    content = m.top.itemContent
    isFavorite = false
    if content <> invalid and content.hasField("isFavorite")
        isFavorite = (content.isFavorite = true)
    end if

    isFocused = (m.top.gridHasFocus = true and m.top.focusPercent > 0.5)

    if isFocused
        m.rowBg.blendColor = "#A8C7FA"
        m.channelTitle.color = "#062E6F"
        if isFavorite
            m.toggleTrack.blendColor = "#062E6F"
            m.toggleThumb.blendColor = "#A8C7FA"
            m.toggleThumb.translation = [33, 5]
        else
            m.toggleTrack.blendColor = "#4A6594"
            m.toggleThumb.blendColor = "#E2E2E9"
            m.toggleThumb.translation = [5, 5]
        end if
    else
        m.rowBg.blendColor = "#1D2026"
        m.channelTitle.color = "#E2E2E9"
        if isFavorite
            m.toggleTrack.blendColor = "#A8C7FA"
            m.toggleThumb.blendColor = "#062E6F"
            m.toggleThumb.translation = [33, 5]
        else
            m.toggleTrack.blendColor = "#353942"
            m.toggleThumb.blendColor = "#8E9099"
            m.toggleThumb.translation = [5, 5]
        end if
    end if
End Sub
