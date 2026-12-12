sub init()
    m.itemBorder = m.top.findNode("itemBorder")
    m.itemBg = m.top.findNode("itemBg")
    m.avatarPoster = m.top.findNode("avatarPoster")
    m.lockBadgeGroup = m.top.findNode("lockBadgeGroup")
    m.nameLabel = m.top.findNode("nameLabel")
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
end sub

sub onFocusPercentChanged()
    if m.top.focusPercent > 0.5
        m.itemBorder.color = "#3399FF"
        m.itemBg.color = "#2C3542"
    else
        m.itemBorder.color = "#3A3F47"
        m.itemBg.color = "#1F2227"
    end if
end sub
