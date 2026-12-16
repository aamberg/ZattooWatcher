sub init()
    m.theme = M3_GetTheme()
    m.itemBg = m.top.findNode("itemBg")
    m.avatarPoster = m.top.findNode("avatarPoster")
    m.lockBadgeGroup = m.top.findNode("lockBadgeGroup")
    m.nameLabel = m.top.findNode("nameLabel")
    m.pinPillGroup = m.top.findNode("pinPillGroup")
    m.pinPillBg = m.top.findNode("pinPillBg")
    m.pinPillIcon = m.top.findNode("pinPillIcon")
    m.pinPillLabel = m.top.findNode("pinPillLabel")
    m.chevronLabel = m.top.findNode("chevronLabel")
end sub

sub onItemContentChange()
    content = m.top.itemContent
    if content = invalid then return

    if content.hdPosterUrl <> invalid
        m.avatarPoster.uri = content.hdPosterUrl
    end if
    if content.title <> invalid
        m.nameLabel.text = content.title
    end if

    hasPin = false
    if content.hasField("hasPin")
        hasPin = (content.hasPin = true)
    end if
    m.lockBadgeGroup.visible = hasPin
    m.pinPillGroup.visible = hasPin
    onFocusPercentChanged()
end sub

sub onFocusPercentChanged()
    if m.top.focusPercent > 0.5
        m.itemBg.blendColor = m.theme.primary
        m.nameLabel.color = m.theme.onPrimary
        m.chevronLabel.visible = true
        m.pinPillBg.blendColor = m.theme.primaryContainer
        m.pinPillIcon.blendColor = m.theme.onPrimaryContainer
        m.pinPillLabel.color = m.theme.onPrimaryContainer
    else
        m.itemBg.blendColor = m.theme.surfaceContainerHigh
        m.nameLabel.color = m.theme.onSurface
        m.chevronLabel.visible = false
        m.pinPillBg.blendColor = "#2F343F"
        m.pinPillIcon.blendColor = m.theme.onSurfaceVariant
        m.pinPillLabel.color = m.theme.onSurfaceVariant
    end if
end sub
