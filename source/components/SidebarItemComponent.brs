sub init()
    m.theme = M3_GetTheme()
    m.fontRegular = M3_CreateFont(24, false)
    m.fontBold = M3_CreateFont(24, true)

    m.itemHighlight = m.top.findNode("itemHighlight")
    m.itemIcon = m.top.findNode("itemIcon")
    m.itemLabel = m.top.findNode("itemLabel")
    m.observedContent = invalid

    m.top.observeField("itemContent", "onItemContentChange")
end sub

sub onItemContentChange()
    if m.observedContent <> invalid
        m.observedContent.unobserveField("isSelected")
        m.observedContent = invalid
    end if

    content = m.top.itemContent
    if content <> invalid
        m.itemLabel.text = content.title
        m.itemIcon.uri = content.hdPosterUrl
        if content.hasField("isSelected")
            content.observeField("isSelected", "onFocusStateChanged")
            m.observedContent = content
        end if
    end if
    updateVisualState()
end sub

sub onFocusStateChanged()
    updateVisualState()
end sub

sub updateVisualState()
    content = m.top.itemContent
    isFocused = (m.top.focusPercent > 0.5 and m.top.gridHasFocus = true)
    isSelected = (content <> invalid and content.hasField("isSelected") and content.isSelected = true)

    if isFocused
        m.itemHighlight.blendColor = m.theme.primary
        m.itemHighlight.opacity = 1.0
        m.itemIcon.blendColor = m.theme.onPrimary
        m.itemLabel.color = m.theme.onPrimary
        m.itemLabel.font = m.fontBold
    else if isSelected
        m.itemHighlight.blendColor = m.theme.primaryContainer
        m.itemHighlight.opacity = 1.0
        m.itemIcon.blendColor = m.theme.onPrimaryContainer
        m.itemLabel.color = m.theme.onPrimaryContainer
        m.itemLabel.font = m.fontBold
    else
        m.itemHighlight.opacity = 0.0
        m.itemIcon.blendColor = m.theme.onSurfaceVariant
        m.itemLabel.color = m.theme.onSurfaceVariant
        m.itemLabel.font = m.fontRegular
    end if
end sub
