Sub init()
    m.favoritesCountPillBg = m.top.findNode("favoritesCountPillBg")
    m.favoritesCountLabel = m.top.findNode("favoritesCountLabel")
    m.favoritesStatusLabel = m.top.findNode("favoritesStatusLabel")
    m.channelList = m.top.findNode("channelList")

    m.channelListTask = invalid
    m.channels = []
    m.checkIdToCid = []
    m.favorites = {}

    m.channelList.observeField("itemFocused", "onChannelFocused")
    m.channelList.observeField("itemSelected", "onChannelSelected")
End Sub

Sub focusPanel()
    m.channelList.setFocus(true)
End Sub

Sub unfocusPanel()
    m.channelList.setFocus(false)
End Sub

Sub clearCache()
    stopTasks()
    m.channels = []
    m.checkIdToCid = []
    m.channelList.content = invalid
End Sub

Sub stopTasks()
    if m.channelListTask <> invalid
        m.channelListTask.unobserveField("result")
        m.channelListTask.control = "STOP"
        m.channelListTask = invalid
    end if
End Sub

Sub onChannelFocused()
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if

    if key = "left" or key = "back"
        m.top.requestBackToSidebar = true
        return true
    end if

    return false
End Function

Sub loadFavorites()
    m.favorites = ProfileManager_loadActiveFavorites()
    updateFavoritesCounterAndWarning()

    if m.channels <> invalid and m.channels.count() > 0
        buildChannelListUI()
        updateFavoritesCounterAndWarning()
        return
    end if

    if m.channelListTask <> invalid
        return
    end if

    showFavoritesStatus("Loading channels...", true)

    m.channelListTask = createObject("roSGNode", "ChannelListTask")
    m.channelListTask.useMock = (m.global.useMocks = true)
    m.channelListTask.observeField("result", "onChannelListLoaded")
    m.channelListTask.control = "RUN"
End Sub

Sub onChannelListLoaded()
    result = invalid
    if m.channelListTask <> invalid
        result = m.channelListTask.result
    end if
    stopTasks()

    if result <> invalid and result.success = true
        parseChannelGroups(result.channels)
        buildChannelListUI()
        hideFavoritesStatus()
        updateFavoritesCounterAndWarning()
    else
        showFavoritesStatus("Failed to load channels. Please try again.", false)
    end if
End Sub

Sub parseChannelGroups(channelGroups as Object)
    m.channels = []

    if type(channelGroups) = "roArray"
        for each group in channelGroups
            if type(group) = "roAssociativeArray" and type(group.channels) = "roArray"
                for each channel in group.channels
                    addChannelToMasterList(channel)
                end for
            else if type(group) = "roAssociativeArray"
                addChannelToMasterList(group)
            end if
        next
    else if type(channelGroups) = "roAssociativeArray" and type(channelGroups.channels) = "roArray"
        for each channel in channelGroups.channels
            addChannelToMasterList(channel)
        end for
    end if
End Sub

Sub addChannelToMasterList(channel as Object)
    channelId = channel.id.Trim()
    cid = channel.cid.Trim()
    title = channel.title.Trim()

    logoUrl = ""
    if type(channel.qualities) = "roArray" and channel.qualities.Count() > 0
        q = channel.qualities[0]
        if q <> invalid and q.logo_white_84 <> invalid and q.logo_white_84 <> ""
            logoUrl = "https://images.zattic.com" + q.logo_white_84
        end if
    end if

    if channelId <> "" and title <> ""
        m.channels.push({ id: channelId, cid: cid, title: title, logoUrl: logoUrl })
    end if
End Sub

Sub buildChannelListUI()
    m.channelList.content = invalid
    m.checkIdToCid.clear()

    if m.channels.count() = 0
        showFavoritesStatus("No channels available.", false)
        return
    end if

    content = createObject("roSGNode", "ContentNode")

    for each channel in m.channels
        channelId = channel.id
        title = channel.title

        isFavorite = false
        if m.favorites.Count() > 0 and m.favorites[channelId] <> invalid
            isFavorite = true
        end if

        m.checkIdToCid.push(channelId)

        channelNode = createObject("roSGNode", "ContentNode")
        channelNode.TITLE = title
        channelNode.hdPosterUrl = channel.logoUrl
        channelNode.addFields({ isFavorite: isFavorite })
        content.appendChild(channelNode)
    next

    m.channelList.content = content
End Sub

Sub onChannelSelected(event as Object)
    selectedIndex = event.getData()
    if selectedIndex = invalid or selectedIndex < 0 then return
    if m.channelList.content = invalid or selectedIndex >= m.checkIdToCid.count() then return

    channelNode = m.channelList.content.getChild(selectedIndex)
    if channelNode = invalid then return

    channelId = m.checkIdToCid[selectedIndex]
    isChecked = not (channelNode.isFavorite = true)

    saveResult = ProfileManager_saveActiveFavorite(channelId, isChecked)
    if not saveResult.success and saveResult.limitReached = true
        updateFavoritesCounterAndWarning()
        return
    end if

    channelNode.isFavorite = isChecked
    if isChecked
        m.favorites[channelId] = true
    else
        m.favorites.Delete(channelId)
    end if

    updateFavoritesCounterAndWarning()
End Sub

Sub updateFavoritesCounterAndWarning()
    maxFavs = ProfileManager_getMaxFavorites()
    count = m.favorites.Count()

    if m.favoritesCountLabel <> invalid
        m.favoritesCountLabel.text = count.ToStr() + " / " + maxFavs.ToStr()
        if count >= maxFavs
            m.favoritesCountPillBg.blendColor = "#3B2326"
            m.favoritesCountLabel.color = "#F2B8B5"
        else if count >= 25
            m.favoritesCountPillBg.blendColor = "#3B3116"
            m.favoritesCountLabel.color = "#FBC02D"
        else
            m.favoritesCountPillBg.blendColor = "#284777"
            m.favoritesCountLabel.color = "#D3E3FD"
        end if
    end if

    if count >= maxFavs
        showFavoritesStatusColor("Favorites limit reached (" + count.ToStr() + " / " + maxFavs.ToStr() + "). Remove one to add another.", "#F2B8B5")
    else if count >= 25
        showFavoritesStatusColor("Almost full: " + count.ToStr() + " / " + maxFavs.ToStr() + " favorites used.", "#FBC02D")
    else
        hideFavoritesStatus()
    end if
End Sub

Sub showFavoritesStatusColor(message as String, color as String)
    m.favoritesStatusLabel.text = message
    m.favoritesStatusLabel.color = color
    m.favoritesStatusLabel.visible = true
End Sub

Sub showFavoritesStatus(message as String, isLoading as Boolean)
    if isLoading
        showFavoritesStatusColor(message, "#C4C6D0")
    else
        showFavoritesStatusColor(message, "#F2B8B5")
    end if
End Sub

Sub hideFavoritesStatus()
    m.favoritesStatusLabel.text = ""
    m.favoritesStatusLabel.visible = false
End Sub
