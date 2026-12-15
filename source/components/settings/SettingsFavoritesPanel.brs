Sub init()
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

    if channelId <> "" and title <> ""
        m.channels.push({ id: channelId, cid: cid, title: title })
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
    favoriteCheckedState = []

    for each channel in m.channels
        channelId = channel.id
        title = channel.title

        isFavorite = false
        if m.favorites.Count() > 0 and m.favorites[channelId] <> invalid
            isFavorite = true
        end if

        favoriteCheckedState.push(isFavorite)
        m.checkIdToCid.push(channelId)

        channelNode = createObject("roSGNode", "ContentNode")
        channelNode.TITLE = title
        content.appendChild(channelNode)
    next

    m.channelList.content = content
    m.channelList.checkedState = favoriteCheckedState
End Sub

Sub onChannelSelected(event as Object)
    selectedIndex = event.getData()
    if selectedIndex = invalid or selectedIndex < 0 then return
    if selectedIndex >= m.checkIdToCid.count() or selectedIndex >= m.channelList.checkedState.count() then return

    channelId = m.checkIdToCid[selectedIndex]
    isChecked = (m.channelList.checkedState[selectedIndex] = true)

    saveResult = ProfileManager_saveActiveFavorite(channelId, isChecked)
    if not saveResult.success and saveResult.limitReached = true
        revertedState = []
        for each state in m.channelList.checkedState
            revertedState.push(state)
        next
        revertedState[selectedIndex] = false
        m.channelList.checkedState = revertedState
        updateFavoritesCounterAndWarning()
        return
    end if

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
            m.favoritesCountLabel.color = "#FF3333"
        else if count >= 25
            m.favoritesCountLabel.color = "#FBC02D"
        else
            m.favoritesCountLabel.color = "#A0A5AE"
        end if
    end if

    if count >= maxFavs
        showFavoritesStatusColor("Favorites limit reached (" + count.ToStr() + " / " + maxFavs.ToStr() + "). Remove one to add another.", "#FF3333")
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
        showFavoritesStatusColor(message, "#A0A5AE")
    else
        showFavoritesStatusColor(message, "#FF3333")
    end if
End Sub

Sub hideFavoritesStatus()
    m.favoritesStatusLabel.text = ""
    m.favoritesStatusLabel.visible = false
End Sub
