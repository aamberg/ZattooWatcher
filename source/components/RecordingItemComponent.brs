sub init()
    m.cardFocusBorder = m.top.findNode("cardFocusBorder")
    m.cardBg = m.top.findNode("cardBg")
    m.posterImage = m.top.findNode("posterImage")
    m.posterCornerMask = m.top.findNode("posterCornerMask")
    m.titleLabel = m.top.findNode("titleLabel")
    m.scheduledBadge = m.top.findNode("scheduledBadge")
    m.subtitleLabel = m.top.findNode("subtitleLabel")
    m.metaLabel = m.top.findNode("metaLabel")
    m.deleteBg = m.top.findNode("deleteBg")
    m.deleteIcon = m.top.findNode("deleteIcon")

    m.observedContent = invalid
end sub

sub onItemContentChange()
    if m.observedContent <> invalid
        m.observedContent.unobserveField("deleteFocused")
        m.observedContent = invalid
    end if

    content = m.top.itemContent
    if content = invalid then return

    m.observedContent = content
    content.observeField("deleteFocused", "updateFocusVisuals")

    m.posterImage.uri = content.hdPosterUrl
    m.titleLabel.text = content.title

    if content.subtitleText <> invalid and content.subtitleText <> ""
        m.subtitleLabel.text = content.subtitleText
    else
        m.subtitleLabel.text = "No episode title"
    end if

    if content.metaText <> invalid
        m.metaLabel.text = content.metaText
    else
        m.metaLabel.text = ""
    end if

    m.scheduledBadge.visible = (content.isScheduled = true)
    updateFocusVisuals()
end sub

sub onFocusPercentChanged()
    updateFocusVisuals()
end sub

sub updateFocusVisuals()
    isRowFocused = (m.top.focusPercent > 0.5)
    isDeleteFocused = false
    if m.observedContent <> invalid and m.observedContent.deleteFocused = true
        isDeleteFocused = true
    end if

    if isRowFocused and not isDeleteFocused
        m.cardFocusBorder.visible = true
        m.cardBg.blendColor = "#252932"
        m.posterCornerMask.blendColor = "#252932"
    else
        m.cardFocusBorder.visible = false
        m.cardBg.blendColor = "#191C22"
        m.posterCornerMask.blendColor = "#191C22"
    end if

    if isRowFocused and isDeleteFocused
        m.deleteBg.blendColor = "#F2B8B5"
        m.deleteIcon.blendColor = "#601410"
    else
        m.deleteBg.blendColor = "#3B2326"
        m.deleteIcon.blendColor = "#F2B8B5"
    end if
end sub
