sub init()
    m.topSectionGroup = m.top.findNode("topSectionGroup")
    m.previewGroup = m.top.findNode("previewGroup")
    m.previewVideo = m.top.findNode("previewVideo")
    m.previewPoster = m.top.findNode("previewPoster")
    m.previewCornerMask = m.top.findNode("previewCornerMask")
    m.previewExpandAnim = m.top.findNode("previewExpandAnim")

    m.detailChannelLabel = m.top.findNode("detailChannelLabel")
    m.liveBadgeGroup = m.top.findNode("liveBadgeGroup")
    m.detailTitleLabel = m.top.findNode("detailTitleLabel")
    m.detailSubtitleLabel = m.top.findNode("detailSubtitleLabel")
    m.detailTimeChip = m.top.findNode("detailTimeChip")
    m.detailTimeLabel = m.top.findNode("detailTimeLabel")
    m.detailMetaChip = m.top.findNode("detailMetaChip")
    m.detailMetaLabel = m.top.findNode("detailMetaLabel")

    m.headerChannelLabel = m.top.findNode("headerChannelLabel")
    m.timeHeaderContainer = m.top.findNode("timeHeaderContainer")
    m.channelRowsContainer = m.top.findNode("channelRowsContainer")
    m.programRowsContainer = m.top.findNode("programRowsContainer")
    m.nowLine = m.top.findNode("nowLine")
    m.nowHeaderMarker = m.top.findNode("nowHeaderMarker")
    m.statusLabel = m.top.findNode("statusLabel")

    m.debounceTimer = m.top.findNode("debounceTimer")
    m.nowTimer = m.top.findNode("nowTimer")

    m.visibleRowCount = 6
    m.rowHeight = 96
    m.timelineWidth = 1476.0

    m.channels = []
    m.epgStartTs = 0
    m.epgEndTs = 0
    m.windowStartTs = 0
    m.windowEndTs = 0
    m.pixelsPerSecond = 0.0
    m.topRowIndex = 0
    m.focusedChannelIndex = 0
    m.focusedProgramIndex = 0
    m.targetTimeTs = 0

    m.activePreviewChannelCid = ""
    m.pendingPreviewChannelCid = ""
    m.pendingPreviewChannelTitle = ""
    m.isTransitioningToFullscreen = false
    m.hadFocus = false
    m.transitionChannelCid = ""
    m.resolveTask = invalid
    m.appendTask = invalid
    m.recordingsTask = invalid
    m.scheduleTask = invalid
    m.activeDialog = invalid
    m.pendingScheduleProgramId = ""
    m.pendingScheduleProgramTitle = ""
    m.recordedProgramIds = {}
    m.isAppendingEpg = false
    m.loadedChunks = {}
    m.epgChunkSeconds = 3 * 3600
    m.maxEpgHorizonSeconds = 48 * 3600
    m.defaultStatusText = "OK on live to watch  •  OK on future to record  •  Back to return"

    m.top.observeField("visibleHours", "onVisibleHoursChanged")
    m.top.observeField("focusedChild", "onFocusChanged")
    m.debounceTimer.observeField("fire", "onPreviewDebounceFire")
    m.previewVideo.observeField("state", "onPreviewVideoStateChanged")
    m.previewExpandAnim.observeField("state", "onPreviewExpandAnimStateChanged")
    m.nowTimer.observeField("fire", "updateNowLine")
    m.nowTimer.control = "start"

    startEpgLoad()
end sub

sub startEpgLoad()
    if m.global.loggedIn <> true and m.global.useMocks <> true
        m.detailTitleLabel.text = "Not Logged In"
        m.detailSubtitleLabel.text = "Please log in via Settings to view the Program Guide."
        m.statusLabel.text = "Not logged in  •  Press Back to return"
        return
    end if

    stopAppendTask()
    startRecordingsLoad()
    m.statusLabel.text = "Loading program guide..."
    m.epgTask = createObject("roSGNode", "EpgContentTask")
    m.epgTask.useMock = m.global.useMocks
    m.epgTask.observeField("epgData", "onEpgDataLoaded")
    m.epgTask.control = "RUN"
end sub

sub onEpgDataLoaded()
    if m.epgTask = invalid then return

    data = m.epgTask.epgData
    if data = invalid or data.success <> true
        errMsg = "Failed to load program guide"
        if data <> invalid and data.error <> invalid and data.error <> ""
            errMsg = data.error
        end if
        m.detailTitleLabel.text = "Program Guide Unavailable"
        m.statusLabel.text = errMsg
        return
    end if

    m.channels = data.channels
    m.epgStartTs = data.epgStartTs
    m.epgEndTs = data.epgEndTs
    m.loadedChunks = {}
    if m.epgEndTs > m.epgStartTs
        m.loadedChunks[formatChunkKey(m.epgStartTs, m.epgEndTs)] = true
    end if

    if m.channels = invalid or m.channels.Count() = 0
        m.detailTitleLabel.text = "No channels available"
        m.statusLabel.text = "Log in or add favorite channels in Settings."
        return
    end if

    nowTs = getCurrentTimestamp()
    m.windowStartTs = m.epgStartTs
    m.topRowIndex = 0
    m.focusedChannelIndex = 0
    m.targetTimeTs = nowTs
    m.focusedProgramIndex = findProgramIndexAtTime(m.channels[0], nowTs)
    m.statusLabel.text = m.defaultStatusText

    renderAll()
    updateDetailsPanel()
    updatePreview()
end sub

sub onVisibleHoursChanged()
    if m.channels = invalid or m.channels.Count() = 0 then return
    renderAll()
    updateDetailsPanel()
    updatePreview()
end sub

sub renderAll()
    updateWindowMetrics()
    renderTimeHeader()
    renderVisibleRows()
    updateNowLine()
end sub

function getWindowSpanSeconds() as Integer
    hours = m.top.visibleHours
    if hours = invalid or hours <= 0.0 then hours = 3.0
    return Int(hours * 3600.0)
end function

sub updateWindowMetrics()
    hours = m.top.visibleHours
    if hours = invalid or hours <= 0.0 then hours = 3.0

    spanSeconds = getWindowSpanSeconds()
    m.windowEndTs = m.windowStartTs + spanSeconds
    m.pixelsPerSecond = m.timelineWidth / (hours * 3600.0)
end sub

sub renderTimeHeader()
    clearChildren(m.timeHeaderContainer)
    m.headerChannelLabel.text = formatHeaderDate(m.windowStartTs)

    markerTs = m.windowStartTs
    while markerTs < m.windowEndTs
        xPos = Int((markerTs - m.windowStartTs) * m.pixelsPerSecond)

        tick = createObject("roSGNode", "Rectangle")
        tick.width = 2
        tick.height = 16
        tick.color = "#353942"
        tick.translation = [xPos, 38]
        m.timeHeaderContainer.appendChild(tick)

        label = createObject("roSGNode", "Label")
        label.text = formatLocalTime(markerTs)
        label.font = M3_CreateFont(20, true)
        label.color = "#C4C6D0"
        label.width = 120
        label.height = 54
        label.vertAlign = "center"
        label.translation = [xPos + 8, 0]
        m.timeHeaderContainer.appendChild(label)

        markerTs = markerTs + 1800
    end while
end sub

sub renderVisibleRows()
    clearChildren(m.channelRowsContainer)
    clearChildren(m.programRowsContainer)

    if m.channels = invalid or m.channels.Count() = 0 then return

    for rowOffset = 0 to m.visibleRowCount - 1
        channelIdx = m.topRowIndex + rowOffset
        if channelIdx >= m.channels.Count() then exit for

        channel = m.channels[channelIdx]
        yPos = rowOffset * m.rowHeight
        isFocusedRow = (channelIdx = m.focusedChannelIndex)

        renderChannelCell(channel, yPos, isFocusedRow)
        renderProgramRow(channel, yPos, isFocusedRow)
    end for
end sub

sub renderChannelCell(channel as Object, yPos as Integer, isFocusedRow as Boolean)
    cellGroup = createObject("roSGNode", "Group")
    cellGroup.translation = [0, yPos]

    bg = createObject("roSGNode", "Poster")
    bg.width = 336
    bg.height = 86
    bg.uri = "pkg:/images/m3/m3_row_16.9.png"
    bg.translation = [0, 5]
    if isFocusedRow
        bg.blendColor = "#252932"
    else
        bg.blendColor = "#191C22"
    end if
    cellGroup.appendChild(bg)

    if isFocusedRow
        outline = createObject("roSGNode", "Poster")
        outline.width = 336
        outline.height = 86
        outline.uri = "pkg:/images/m3/m3_row_16_outline.9.png"
        outline.blendColor = "#A8C7FA"
        outline.translation = [0, 5]
        cellGroup.appendChild(outline)
    end if

    if channel.logoUrl <> invalid and channel.logoUrl <> ""
        logo = createObject("roSGNode", "Poster")
        logo.width = 68
        logo.height = 48
        logo.loadDisplayMode = "scaleToFit"
        logo.uri = channel.logoUrl
        logo.translation = [16, 24]
        cellGroup.appendChild(logo)
    end if

    titleLabel = createObject("roSGNode", "Label")
    titleLabel.text = channel.title
    titleLabel.font = M3_CreateFont(20, isFocusedRow)
    if isFocusedRow
        titleLabel.color = "#E2E2E9"
    else
        titleLabel.color = "#C4C6D0"
    end if
    titleLabel.width = 224
    titleLabel.height = 86
    titleLabel.vertAlign = "center"
    titleLabel.ellipsizeOnBoundary = true
    titleLabel.translation = [96, 5]
    cellGroup.appendChild(titleLabel)

    m.channelRowsContainer.appendChild(cellGroup)
end sub

sub renderProgramRow(channel as Object, yPos as Integer, isFocusedRow as Boolean)
    rowGroup = createObject("roSGNode", "Group")
    rowGroup.translation = [0, yPos]

    programs = channel.programs
    if type(programs) = "roArray"
        for progIdx = 0 to programs.Count() - 1
            prog = programs[progIdx]
            if prog.e <= m.windowStartTs or prog.s >= m.windowEndTs then continue for

            visStart = prog.s
            if visStart < m.windowStartTs then visStart = m.windowStartTs
            visEnd = prog.e
            if visEnd > m.windowEndTs then visEnd = m.windowEndTs

            rawX = Int((visStart - m.windowStartTs) * m.pixelsPerSecond)
            rawEnd = Int((visEnd - m.windowStartTs) * m.pixelsPerSecond)
            cellX = rawX + 2
            cellW = (rawEnd - rawX) - 4
            if cellW < 4 then cellW = 4

            isFocusedCell = (isFocusedRow and progIdx = m.focusedProgramIndex)

            if isFocusedCell
                fillPoster = createObject("roSGNode", "Poster")
                fillPoster.width = cellW
                fillPoster.height = 86
                fillPoster.uri = "pkg:/images/m3/m3_row_16.9.png"
                fillPoster.blendColor = "#A8C7FA"
                fillPoster.translation = [cellX, 5]
                rowGroup.appendChild(fillPoster)
            else
                bgPoster = createObject("roSGNode", "Poster")
                bgPoster.width = cellW
                bgPoster.height = 86
                bgPoster.uri = "pkg:/images/m3/m3_row_16.9.png"
                bgPoster.blendColor = "#1D2026"
                bgPoster.translation = [cellX, 5]
                rowGroup.appendChild(bgPoster)

                if cellW >= 32
                    borderPoster = createObject("roSGNode", "Poster")
                    borderPoster.width = cellW
                    borderPoster.height = 86
                    borderPoster.uri = "pkg:/images/m3/m3_row_16_outline.9.png"
                    borderPoster.blendColor = "#2B303A"
                    borderPoster.translation = [cellX, 5]
                    rowGroup.appendChild(borderPoster)
                end if
            end if

            progIdStr = programIdToString(prog.id)
            isRecorded = (progIdStr <> "" and m.recordedProgramIds[progIdStr] = true)

            if cellW > 24
                progLabel = createObject("roSGNode", "Label")
                if prog.t <> invalid
                    progLabel.text = prog.t
                else
                    progLabel.text = ""
                end if
                if isFocusedCell
                    progLabel.font = M3_CreateFont(20, true)
                    progLabel.color = "#062E6F"
                else
                    progLabel.font = M3_CreateFont(20, false)
                    progLabel.color = "#E2E2E9"
                end if
                labelWidth = cellW - 24
                if isRecorded and cellW > 40
                    labelWidth = cellW - 44
                end if
                progLabel.width = labelWidth
                progLabel.height = 86
                progLabel.vertAlign = "center"
                progLabel.ellipsizeOnBoundary = true
                progLabel.translation = [cellX + 12, 5]
                rowGroup.appendChild(progLabel)
            end if

            if isRecorded and cellW > 20
                recDot = createObject("roSGNode", "Poster")
                recDot.width = 12
                recDot.height = 12
                recDot.uri = "pkg:/images/m3/m3_circle.png"
                recDot.blendColor = "#E53935"
                recDot.translation = [cellX + cellW - 22, 16]
                rowGroup.appendChild(recDot)
            end if
        end for
    end if

    m.programRowsContainer.appendChild(rowGroup)
end sub

sub updateDetailsPanel()
    if m.channels = invalid or m.channels.Count() = 0 then return
    if m.focusedChannelIndex < 0 or m.focusedChannelIndex >= m.channels.Count() then return

    channel = m.channels[m.focusedChannelIndex]
    m.detailChannelLabel.text = channel.title

    programs = channel.programs
    if type(programs) <> "roArray" or programs.Count() = 0 or m.focusedProgramIndex < 0 or m.focusedProgramIndex >= programs.Count()
        m.liveBadgeGroup.visible = false
        m.detailTitleLabel.text = "No program information"
        m.detailSubtitleLabel.text = ""
        m.detailTimeLabel.text = ""
        m.detailTimeChip.visible = false
        m.detailMetaLabel.text = ""
        m.detailMetaChip.visible = false
        return
    end if

    prog = programs[m.focusedProgramIndex]
    nowTs = getCurrentTimestamp()
    m.liveBadgeGroup.visible = (prog.s <= nowTs and nowTs < prog.e)

    if prog.t <> invalid
        m.detailTitleLabel.text = prog.t
    else
        m.detailTitleLabel.text = ""
    end if

    if prog.et <> invalid and prog.et <> ""
        m.detailSubtitleLabel.text = prog.et
    else
        m.detailSubtitleLabel.text = ""
    end if

    m.detailTimeLabel.text = formatLocalTime(prog.s) + " – " + formatLocalTime(prog.e)
    m.detailTimeChip.visible = true

    metaText = formatProgramMeta(prog)
    m.detailMetaLabel.text = metaText
    m.detailMetaChip.visible = (metaText <> "")
end sub

function formatProgramMeta(prog as Object) as String
    metaParts = []

    if type(prog.g) = "roArray" and prog.g.Count() > 0
        genresText = ""
        for each genre in prog.g
            if genre <> invalid and genre <> ""
                if genresText <> "" then genresText = genresText + " · "
                genresText = genresText + genre
            end if
        next
        if genresText <> "" then metaParts.push(genresText)
    end if

    if prog.yp_r <> invalid and prog.yp_r <> ""
        metaParts.push(prog.yp_r)
    end if

    result = ""
    for each part in metaParts
        if result <> "" then result = result + "  •  "
        result = result + part
    next
    return result
end function

sub updatePreview()
    if m.channels = invalid or m.channels.Count() = 0 then return
    if m.focusedChannelIndex < 0 or m.focusedChannelIndex >= m.channels.Count() then return

    channel = m.channels[m.focusedChannelIndex]
    programs = channel.programs

    prog = invalid
    isLive = false
    if type(programs) = "roArray" and m.focusedProgramIndex >= 0 and m.focusedProgramIndex < programs.Count()
        prog = programs[m.focusedProgramIndex]
        nowTs = getCurrentTimestamp()
        isLive = (prog.s <= nowTs and nowTs < prog.e)
    end if

    if isLive
        if m.activePreviewChannelCid = channel.cid and m.previewVideo.visible = true
            m.debounceTimer.control = "stop"
            m.pendingPreviewChannelCid = ""
            return
        end if

        stopPreviewPlayback()
        m.previewPoster.uri = channel.logoUrl
        m.previewPoster.visible = true

        m.pendingPreviewChannelCid = channel.cid
        m.pendingPreviewChannelTitle = channel.title
        m.debounceTimer.control = "stop"
        m.debounceTimer.control = "start"
    else
        m.debounceTimer.control = "stop"
        m.pendingPreviewChannelCid = ""
        stopPreviewPlayback()

        posterUri = channel.logoUrl
        if prog <> invalid and prog.i_url <> invalid and prog.i_url <> ""
            posterUri = prog.i_url
        end if
        m.previewPoster.uri = posterUri
        m.previewPoster.visible = true
    end if
end sub

sub onPreviewDebounceFire()
    if m.pendingPreviewChannelCid = "" then return

    stopResolveTask()

    m.resolveTask = createObject("roSGNode", "ResolveStreamTask")
    m.resolveTask.channelId = m.pendingPreviewChannelCid
    m.resolveTask.observeField("state", "onPreviewResolveTaskStateChanged")
    m.resolveTask.control = "RUN"
end sub

sub onPreviewResolveTaskStateChanged()
    if m.resolveTask = invalid or m.resolveTask.state <> "stop" then return
    if m.resolveTask.channelId <> m.pendingPreviewChannelCid then return

    if m.resolveTask.streamUrl <> invalid and m.resolveTask.streamUrl <> ""
        content = createObject("roSGNode", "ContentNode")
        content.url = m.resolveTask.streamUrl
        content.streamFormat = "hls"
        content.title = m.pendingPreviewChannelTitle

        m.activePreviewChannelCid = m.pendingPreviewChannelCid
        m.previewVideo.content = content
        m.previewVideo.visible = true
        m.previewVideo.control = "play"
    end if
end sub

sub onPreviewVideoStateChanged()
    if m.previewVideo.state = "playing"
        m.previewPoster.visible = false
    else if m.previewVideo.state = "error"
        m.previewVideo.control = "stop"
        m.previewVideo.visible = false
        m.activePreviewChannelCid = ""
        if not m.isTransitioningToFullscreen
            m.previewPoster.visible = true
        end if
    end if
end sub

sub stopResolveTask()
    if m.resolveTask <> invalid
        m.resolveTask.unobserveField("state")
        m.resolveTask.control = "STOP"
        m.resolveTask = invalid
    end if
end sub

sub stopPreviewPlayback()
    stopResolveTask()
    m.previewVideo.control = "stop"
    m.previewVideo.visible = false
    m.activePreviewChannelCid = ""
end sub

sub pausePreviewForScreenSaver()
    if m.debounceTimer <> invalid then m.debounceTimer.control = "stop"
    m.pendingPreviewChannelCid = ""
    stopPreviewPlayback()
    if m.previewPoster <> invalid then m.previewPoster.visible = true
end sub

sub resumePreviewFromScreenSaver()
    updatePreview()
end sub

sub stopAppendTask()
    if m.appendTask <> invalid
        m.appendTask.unobserveField("epgData")
        m.appendTask.control = "STOP"
        m.appendTask = invalid
    end if
    m.isAppendingEpg = false
end sub

function formatChunkKey(startTs as Integer, endTs as Integer) as String
    return startTs.ToStr() + "_" + endTs.ToStr()
end function

sub maybeLoadMoreEpg()
    if m.isAppendingEpg then return
    if m.channels = invalid or m.channels.Count() = 0 then return
    if m.epgEndTs <= m.epgStartTs then return

    maxEndTs = m.epgStartTs + m.maxEpgHorizonSeconds
    if m.epgEndTs >= maxEndTs then return

    channel = m.channels[m.focusedChannelIndex]
    programs = channel.programs
    nearProgramEnd = false
    if type(programs) = "roArray" and m.focusedProgramIndex >= 0 and m.focusedProgramIndex < programs.Count()
        if programs[m.focusedProgramIndex].e >= m.epgEndTs - 3600
            nearProgramEnd = true
        end if
    end if

    nearWindowEnd = (m.windowEndTs >= m.epgEndTs - 1800)
    if nearProgramEnd or nearWindowEnd
        startAppendEpgLoad(maxEndTs)
    end if
end sub

sub startAppendEpgLoad(maxEndTs as Integer)
    nextStartTs = m.epgEndTs
    nextEndTs = nextStartTs + m.epgChunkSeconds
    if nextEndTs > maxEndTs then nextEndTs = maxEndTs
    if nextStartTs >= nextEndTs then return

    chunkKey = formatChunkKey(nextStartTs, nextEndTs)
    if m.loadedChunks[chunkKey] = true then return

    m.isAppendingEpg = true
    m.statusLabel.text = "Loading more program guide..."

    m.appendTask = createObject("roSGNode", "EpgContentTask")
    m.appendTask.useMock = m.global.useMocks
    m.appendTask.startTs = nextStartTs
    m.appendTask.endTs = nextEndTs
    m.appendTask.chunkOnly = true
    m.appendTask.observeField("epgData", "onEpgChunkLoaded")
    m.appendTask.control = "RUN"
end sub

sub onEpgChunkLoaded()
    if m.appendTask = invalid then return

    data = m.appendTask.epgData
    stopAppendTask()

    if data = invalid or data.success <> true or type(data.epgChannels) <> "roAssociativeArray"
        m.statusLabel.text = m.defaultStatusText
        return
    end if

    if data.epgStartTs <> invalid and data.epgEndTs <> invalid and data.epgEndTs > data.epgStartTs
        m.loadedChunks[formatChunkKey(data.epgStartTs, data.epgEndTs)] = true
    end if

    focusedProgStart = -1
    if m.channels <> invalid and m.focusedChannelIndex >= 0 and m.focusedChannelIndex < m.channels.Count()
        focusedPrograms = m.channels[m.focusedChannelIndex].programs
        if type(focusedPrograms) = "roArray" and m.focusedProgramIndex >= 0 and m.focusedProgramIndex < focusedPrograms.Count()
            focusedProgStart = focusedPrograms[m.focusedProgramIndex].s
        end if
    end if

    for each channel in m.channels
        mergeChannelPrograms(channel, data.epgChannels)
    next

    if data.epgEndTs <> invalid and data.epgEndTs > m.epgEndTs
        m.epgEndTs = data.epgEndTs
    end if

    if focusedProgStart >= 0 and m.channels <> invalid and m.focusedChannelIndex >= 0 and m.focusedChannelIndex < m.channels.Count()
        m.focusedProgramIndex = findProgramIndexAtTime(m.channels[m.focusedChannelIndex], focusedProgStart)
    end if

    m.statusLabel.text = m.defaultStatusText
    renderAll()
    updateDetailsPanel()
end sub

sub mergeChannelPrograms(channel as Object, epgMap as Object)
    if channel = invalid or epgMap = invalid then return

    rawPrograms = epgMap[channel.cid]
    if rawPrograms = invalid and channel.id <> channel.cid
        rawPrograms = epgMap[channel.id]
    end if
    if type(rawPrograms) <> "roArray" or rawPrograms.Count() = 0 then return

    if type(channel.programs) <> "roArray"
        channel.programs = []
    end if

    seenStarts = {}
    for each existing in channel.programs
        if existing <> invalid and existing.s <> invalid
            seenStarts[existing.s.ToStr()] = true
        end if
    next

    added = false
    for each prog in rawPrograms
        if type(prog) = "roAssociativeArray" and prog.s <> invalid and prog.e <> invalid
            startKey = prog.s.ToStr()
            if seenStarts[startKey] <> true
                seenStarts[startKey] = true
                channel.programs.push(prog)
                added = true
            end if
        end if
    next

    if added and channel.programs.Count() > 1
        channel.programs.SortBy("s")
    end if
end sub

sub stopAllPreviewAndTimers()
    if m.previewExpandAnim <> invalid then m.previewExpandAnim.control = "stop"
    m.isTransitioningToFullscreen = false
    m.transitionChannelCid = ""
    m.debounceTimer.control = "stop"
    m.nowTimer.control = "stop"
    m.pendingPreviewChannelCid = ""
    if m.epgTask <> invalid
        m.epgTask.unobserveField("epgData")
        m.epgTask.control = "STOP"
        m.epgTask = invalid
    end if
    stopRecordingsTask()
    stopScheduleTask()
    closeActiveDialog()
    stopAppendTask()
    stopPreviewPlayback()
end sub

sub startRecordingsLoad()
    stopRecordingsTask()
    m.recordingsTask = createObject("roSGNode", "RecordingsContentTask")
    m.recordingsTask.useMock = (m.global.useMocks = true)
    m.recordingsTask.observeField("state", "onRecordingsTaskStateChanged")
    m.recordingsTask.control = "RUN"
end sub

sub onRecordingsTaskStateChanged()
    if m.recordingsTask = invalid or m.recordingsTask.state <> "stop" then return

    recordings = m.recordingsTask.recordings
    stopRecordingsTask()

    if type(recordings) <> "roArray" then return

    updatedMap = {}
    for each rec in recordings
        if type(rec) = "roAssociativeArray" and rec.programId <> invalid and rec.programId <> ""
            updatedMap[rec.programId] = true
        end if
    next
    m.recordedProgramIds = updatedMap

    if m.channels <> invalid and m.channels.Count() > 0
        renderVisibleRows()
    end if
end sub

sub stopRecordingsTask()
    if m.recordingsTask <> invalid
        m.recordingsTask.unobserveField("state")
        m.recordingsTask.control = "STOP"
        m.recordingsTask = invalid
    end if
end sub

function programIdToString(val as Dynamic) as String
    if val = invalid then return ""
    t = type(val)
    if t = "String" or t = "roString"
        return val.Trim()
    else if t = "Integer" or t = "roInt" or t = "roInteger" or t = "LongInteger" or t = "roLongInteger"
        return val.ToStr().Trim()
    else if t = "Float" or t = "roFloat" or t = "Double" or t = "roDouble"
        return StrI(Int(val)).Trim()
    end if
    return ""
end function

sub updateNowLine()
    if m.windowEndTs <= m.windowStartTs or m.pixelsPerSecond <= 0.0
        m.nowLine.visible = false
        m.nowHeaderMarker.visible = false
        return
    end if

    nowTs = getCurrentTimestamp()
    if nowTs >= m.windowStartTs and nowTs <= m.windowEndTs
        nowX = Int((nowTs - m.windowStartTs) * m.pixelsPerSecond)
        m.nowLine.translation = [nowX, 0]
        m.nowLine.visible = true
        m.nowHeaderMarker.translation = [nowX, 0]
        m.nowHeaderMarker.visible = true
    else
        m.nowLine.visible = false
        m.nowHeaderMarker.visible = false
    end if
end sub

function findProgramIndexAtTime(channel as Object, targetTs as Integer) as Integer
    if channel = invalid or type(channel.programs) <> "roArray" or channel.programs.Count() = 0
        return 0
    end if

    for i = 0 to channel.programs.Count() - 1
        prog = channel.programs[i]
        if prog.s <= targetTs and targetTs < prog.e
            return i
        end if
    end for

    for i = 0 to channel.programs.Count() - 1
        prog = channel.programs[i]
        if prog.e > targetTs
            return i
        end if
    end for

    return channel.programs.Count() - 1
end function

sub moveVertical(delta as Integer)
    if m.channels = invalid or m.channels.Count() = 0 then return

    newChannelIndex = m.focusedChannelIndex + delta
    if newChannelIndex < 0 then newChannelIndex = 0
    if newChannelIndex >= m.channels.Count() then newChannelIndex = m.channels.Count() - 1
    if newChannelIndex = m.focusedChannelIndex then return

    m.focusedChannelIndex = newChannelIndex

    if m.focusedChannelIndex < m.topRowIndex
        m.topRowIndex = m.focusedChannelIndex
    else if m.focusedChannelIndex >= m.topRowIndex + m.visibleRowCount
        m.topRowIndex = m.focusedChannelIndex - m.visibleRowCount + 1
    end if

    m.focusedProgramIndex = findProgramIndexAtTime(m.channels[m.focusedChannelIndex], m.targetTimeTs)
    renderVisibleRows()
    updateDetailsPanel()
    updatePreview()
end sub

sub moveHorizontal(delta as Integer)
    if m.channels = invalid or m.channels.Count() = 0 then return

    channel = m.channels[m.focusedChannelIndex]
    programs = channel.programs
    if type(programs) <> "roArray" or programs.Count() = 0 then return

    newProgIndex = m.focusedProgramIndex + delta
    if newProgIndex < 0 then newProgIndex = 0
    if newProgIndex >= programs.Count() then newProgIndex = programs.Count() - 1
    if newProgIndex = m.focusedProgramIndex
        if delta > 0 then maybeLoadMoreEpg()
        return
    end if

    m.focusedProgramIndex = newProgIndex
    prog = programs[m.focusedProgramIndex]

    m.targetTimeTs = prog.s
    if m.targetTimeTs < m.epgStartTs then m.targetTimeTs = m.epgStartTs

    if panWindowToProgram(prog)
        renderAll()
    else
        renderVisibleRows()
    end if
    updateDetailsPanel()
    updatePreview()

    if delta > 0 then maybeLoadMoreEpg()
end sub

function panWindowToProgram(prog as Object) as Boolean
    spanSeconds = getWindowSpanSeconds()
    maxWindowStart = m.epgEndTs - spanSeconds
    if maxWindowStart < m.epgStartTs then maxWindowStart = m.epgStartTs

    oldWindowStart = m.windowStartTs

    if prog.e > (m.windowStartTs + spanSeconds) and prog.s > m.windowStartTs
        while m.windowStartTs < maxWindowStart and prog.e > (m.windowStartTs + spanSeconds) and prog.s > m.windowStartTs
            m.windowStartTs = m.windowStartTs + 1800
        end while
        if m.windowStartTs > maxWindowStart then m.windowStartTs = maxWindowStart
    else if prog.s < m.windowStartTs
        while m.windowStartTs > m.epgStartTs and prog.s < m.windowStartTs
            m.windowStartTs = m.windowStartTs - 1800
        end while
        if m.windowStartTs < m.epgStartTs then m.windowStartTs = m.epgStartTs
    end if

    return (m.windowStartTs <> oldWindowStart)
end function

function getCurrentTimestamp() as Integer
    dt = CreateObject("roDateTime")
    return dt.AsSeconds()
end function

function formatLocalTime(unixTs as Integer) as String
    dt = CreateObject("roDateTime")
    dt.FromSeconds(unixTs)
    dt.ToLocalTime()

    h = dt.GetHours().ToStr()
    mStr = dt.GetMinutes().ToStr()
    if h.Len() < 2 then h = "0" + h
    if mStr.Len() < 2 then mStr = "0" + mStr
    return h + ":" + mStr
end function

function formatLocalDate(unixTs as Integer) as String
    dt = CreateObject("roDateTime")
    dt.FromSeconds(unixTs)
    dt.ToLocalTime()

    d = dt.GetDayOfMonth().ToStr()
    mo = dt.GetMonth().ToStr()
    y = dt.GetYear().ToStr()
    if d.Len() < 2 then d = "0" + d
    if mo.Len() < 2 then mo = "0" + mo
    return d + "." + mo + "." + y
end function

function formatHeaderDate(unixTs as Integer) as String
    dt = CreateObject("roDateTime")
    dt.FromSeconds(unixTs)
    dt.ToLocalTime()

    d = dt.GetDayOfMonth().ToStr()
    mo = dt.GetMonth().ToStr()
    if d.Len() < 2 then d = "0" + d
    if mo.Len() < 2 then mo = "0" + mo
    return "Channels  •  " + d + "." + mo + "."
end function

sub clearChildren(container as Object)
    if container = invalid then return
    while container.getChildCount() > 0
        container.removeChildIndex(0)
    end while
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.isTransitioningToFullscreen then return true
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if

    if key = "back"
        stopAllPreviewAndTimers()
        m.top.navigationRequest = "pop"
        return true
    else if key = "up"
        moveVertical(-1)
        return true
    else if key = "down"
        moveVertical(1)
        return true
    else if key = "left"
        moveHorizontal(-1)
        return true
    else if key = "right"
        moveHorizontal(1)
        return true
    else if key = "OK"
        handleOkPressed()
        return true
    end if

    return false
end function

sub onFocusChanged()
    isFocused = m.top.hasFocus()
    if not isFocused
        m.hadFocus = false
        return
    end if

    if m.hadFocus or m.isTransitioningToFullscreen
        return
    end if

    m.hadFocus = true
    restorePreviewLayout()
    if m.channels <> invalid and m.channels.Count() > 0
        m.nowTimer.control = "start"
        updateNowLine()
        updateDetailsPanel()
        updatePreview()
    end if
end sub

sub startFullscreenTransition(channel as Object)
    if m.isTransitioningToFullscreen then return
    m.isTransitioningToFullscreen = true
    m.transitionChannelCid = channel.cid
    m.global.selectedChannelId = channel.cid
    if m.global.hasField("epgHandoffVideo")
        m.global.epgHandoffVideo = invalid
    end if

    m.debounceTimer.control = "stop"
    m.nowTimer.control = "stop"
    closeActiveDialog()
    stopAppendTask()

    if m.previewPoster <> invalid
        m.previewPoster.visible = false
    end if
    if m.previewCornerMask <> invalid
        m.previewCornerMask.visible = false
    end if

    if m.activePreviewChannelCid <> channel.cid
        m.pendingPreviewChannelCid = channel.cid
        m.pendingPreviewChannelTitle = channel.title
        onPreviewDebounceFire()
    end if

    m.top.appendChild(m.previewGroup)
    m.previewGroup.translation = [96, 54]
    m.previewGroup.scale = [1.0, 1.0]
    m.previewExpandAnim.control = "stop"
    m.previewExpandAnim.control = "start"
end sub

sub onPreviewExpandAnimStateChanged()
    if not m.isTransitioningToFullscreen then return
    if m.previewExpandAnim = invalid or m.previewExpandAnim.state <> "stopped" then return

    stopResolveTask()

    handedOff = false
    if m.previewVideo <> invalid and m.previewVideo.content <> invalid and m.activePreviewChannelCid = m.transitionChannelCid
        vState = m.previewVideo.state
        if vState = "playing" or vState = "buffering"
            m.previewVideo.unobserveField("state")
            if m.previewVideo.getParent() <> invalid
                m.previewVideo.getParent().removeChild(m.previewVideo)
            end if
            if not m.global.hasField("epgHandoffVideo")
                m.global.addField("epgHandoffVideo", "node", false)
            end if
            m.global.epgHandoffVideo = m.previewVideo
            m.activePreviewChannelCid = ""
            handedOff = true
        end if
    end if

    if not handedOff
        stopPreviewPlayback()
        if m.global.hasField("epgHandoffVideo")
            m.global.epgHandoffVideo = invalid
        end if
    end if

    m.isTransitioningToFullscreen = false
    m.top.navigationRequest = "VideoScreen"
end sub

sub restorePreviewLayout()
    if m.previewExpandAnim <> invalid
        m.previewExpandAnim.control = "stop"
    end if
    m.isTransitioningToFullscreen = false
    m.transitionChannelCid = ""

    if m.previewGroup <> invalid
        m.previewGroup.translation = [96, 54]
        m.previewGroup.scale = [1.0, 1.0]
        m.previewGroup.clippingRect = [0, 0, 480, 270]
        if m.topSectionGroup <> invalid and (m.previewGroup.getParent() = invalid or not m.topSectionGroup.isSameNode(m.previewGroup.getParent()))
            m.topSectionGroup.insertChild(m.previewGroup, 0)
        end if

        if m.previewVideo = invalid or m.previewVideo.getParent() = invalid or not m.previewGroup.isSameNode(m.previewVideo.getParent())
            newVideo = createObject("roSGNode", "Video")
            newVideo.id = "previewVideo"
            newVideo.width = 480
            newVideo.height = 270
            newVideo.enableUI = false
            newVideo.visible = false
            newVideo.observeField("state", "onPreviewVideoStateChanged")
            m.previewGroup.insertChild(newVideo, 1)
            m.previewVideo = newVideo
        end if
    end if

    if m.previewPoster <> invalid
        m.previewPoster.visible = true
    end if
    if m.previewCornerMask <> invalid
        m.previewCornerMask.visible = true
    end if
end sub

sub handleOkPressed()
    if m.channels = invalid or m.channels.Count() = 0 then return
    if m.focusedChannelIndex < 0 or m.focusedChannelIndex >= m.channels.Count() then return

    channel = m.channels[m.focusedChannelIndex]
    programs = channel.programs
    if type(programs) <> "roArray" or m.focusedProgramIndex < 0 or m.focusedProgramIndex >= programs.Count()
        return
    end if

    prog = programs[m.focusedProgramIndex]
    nowTs = getCurrentTimestamp()
    if prog.s <= nowTs and nowTs < prog.e
        startFullscreenTransition(channel)
    else if prog.s > nowTs
        progIdStr = programIdToString(prog.id)
        if progIdStr = ""
            m.statusLabel.text = "Program ID unavailable for recording"
            return
        end if
        if m.recordedProgramIds[progIdStr] = true
            m.statusLabel.text = "Already scheduled for recording"
            return
        end if
        if prog.r_e <> true
            m.statusLabel.text = "This program cannot be recorded"
            return
        end if
        progTitle = ""
        if prog.t <> invalid then progTitle = prog.t
        promptScheduleRecording(progIdStr, progTitle, channel.title, prog.s, prog.e)
    end if
end sub

sub promptScheduleRecording(programId as String, progTitle as String, channelTitle as String, startTs as Integer, endTs as Integer)
    if m.scheduleTask <> invalid then return

    m.pendingScheduleProgramId = programId
    m.pendingScheduleProgramTitle = progTitle

    displayTitle = progTitle
    if displayTitle = "" then displayTitle = "this program"
    msg = "Schedule recording for """ + displayTitle + """"
    if channelTitle <> invalid and channelTitle <> ""
        msg = msg + " on " + channelTitle
    end if
    msg = msg + "?"

    messages = [msg]
    if startTs > 0
        startInfo = "Aufnahme: " + formatLocalDate(startTs) + ", " + formatLocalTime(startTs)
        if endTs > startTs
            startInfo = startInfo + " – " + formatLocalTime(endTs)
        end if
        messages.push(startInfo)
    end if

    dialog = createObject("roSGNode", "StandardMessageDialog")
    dialog.title = "Record Program"
    dialog.message = messages
    dialog.buttons = ["Record", "Cancel"]
    dialog.observeField("buttonSelected", "onRecordDialogButtonSelected")
    dialog.observeField("wasClosed", "onRecordDialogClosed")

    m.activeDialog = dialog
    scene = m.top.getScene()
    if scene <> invalid
        scene.dialog = dialog
    end if
end sub

sub onRecordDialogButtonSelected(event as Object)
    buttonIdx = event.getData()
    closeActiveDialog()

    if buttonIdx = 0 and m.pendingScheduleProgramId <> ""
        executeScheduleRecording(m.pendingScheduleProgramId)
    else
        m.pendingScheduleProgramId = ""
        m.pendingScheduleProgramTitle = ""
    end if
end sub

sub onRecordDialogClosed()
    closeActiveDialog()
    m.pendingScheduleProgramId = ""
    m.pendingScheduleProgramTitle = ""
end sub

sub closeActiveDialog()
    if m.activeDialog <> invalid
        m.activeDialog.unobserveField("buttonSelected")
        m.activeDialog.unobserveField("wasClosed")
        scene = m.top.getScene()
        if scene <> invalid and scene.dialog <> invalid and scene.dialog.isSameNode(m.activeDialog)
            scene.dialog = invalid
        end if
        m.activeDialog = invalid
    end if
    m.top.setFocus(true)
end sub

sub executeScheduleRecording(programId as String)
    stopScheduleTask()
    m.statusLabel.text = "Scheduling recording..."

    m.scheduleTask = createObject("roSGNode", "RecordingActionTask")
    m.scheduleTask.action = "schedule"
    m.scheduleTask.programId = programId
    m.scheduleTask.observeField("state", "onScheduleActionStateChanged")
    m.scheduleTask.control = "RUN"
end sub

sub onScheduleActionStateChanged()
    if m.scheduleTask = invalid or m.scheduleTask.state <> "stop" then return

    success = (m.scheduleTask.success = true)
    errMsg = m.scheduleTask.error
    stopScheduleTask()

    scheduledId = m.pendingScheduleProgramId
    scheduledTitle = m.pendingScheduleProgramTitle
    m.pendingScheduleProgramId = ""
    m.pendingScheduleProgramTitle = ""

    if success
        if scheduledId <> ""
            m.recordedProgramIds[scheduledId] = true
            renderVisibleRows()
        end if
        if scheduledTitle <> ""
            m.statusLabel.text = "Recording scheduled: " + scheduledTitle
        else
            m.statusLabel.text = "Recording scheduled"
        end if
    else
        if errMsg = invalid or errMsg = "" then errMsg = "Failed to schedule recording"
        m.statusLabel.text = errMsg
    end if
end sub

sub stopScheduleTask()
    if m.scheduleTask <> invalid
        m.scheduleTask.unobserveField("state")
        m.scheduleTask.control = "STOP"
        m.scheduleTask = invalid
    end if
end sub
