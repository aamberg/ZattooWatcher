sub init()
    m.previewVideo = m.top.findNode("previewVideo")
    m.previewPoster = m.top.findNode("previewPoster")

    m.detailChannelLabel = m.top.findNode("detailChannelLabel")
    m.liveBadgeGroup = m.top.findNode("liveBadgeGroup")
    m.detailTitleLabel = m.top.findNode("detailTitleLabel")
    m.detailSubtitleLabel = m.top.findNode("detailSubtitleLabel")
    m.detailTimeLabel = m.top.findNode("detailTimeLabel")
    m.detailMetaLabel = m.top.findNode("detailMetaLabel")

    m.headerChannelLabel = m.top.findNode("headerChannelLabel")
    m.timeHeaderContainer = m.top.findNode("timeHeaderContainer")
    m.channelRowsContainer = m.top.findNode("channelRowsContainer")
    m.programRowsContainer = m.top.findNode("programRowsContainer")
    m.nowLine = m.top.findNode("nowLine")
    m.statusLabel = m.top.findNode("statusLabel")

    m.debounceTimer = m.top.findNode("debounceTimer")
    m.nowTimer = m.top.findNode("nowTimer")
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if key = "back"
        m.top.navigationRequest = "pop"
        return true
    end if

    return false
end function
