Sub init()
    m.theme = M3_GetTheme()
    m.LoginStatusCircle = m.top.findNode("LoginStatusCircle")
    m.LoginStatusLabel = m.top.findNode("LoginStatusLabel")
    m.sidebarAvatarPoster = m.top.findNode("sidebarAvatarPoster")
    m.sidebarProfileNameLabel = m.top.findNode("sidebarProfileNameLabel")
    m.sidebarMenu = m.top.findNode("sidebarMenu")
    m.greetingLabel = m.top.findNode("greetingLabel")
    m.timeLabel = m.top.findNode("timeLabel")
    m.dateLabel = m.top.findNode("dateLabel")
    m.ClockTimer = m.top.findNode("ClockTimer")

    m.ClockTimer.observeField("fire", "updateClock")
    m.ClockTimer.control = "start"

    m.sidebarItems = []
    m.hasSwitchProfileItem = false
    m.authTask = invalid
    m.activeProfileName = "Profile"

    setupSidebar()

    m.sidebarMenu.setFocus(true)
    m.sidebarMenu.observeField("itemFocused", "onMenuItemFocused")
    m.sidebarMenu.observeField("itemSelected", "onMenuItemSelected")
    m.top.observeField("focusedChild", "onFocusChanged")
    m.global.observeField("activeProfile", "onActiveProfileChanged")

    updateSidebarProfileHeader()
    updateClock()
    login()
    updateLoginStatus()
End Sub

sub onActiveProfileChanged()
    updateSidebarProfileHeader()
    refreshSidebarIfNeeded()
    updateClock()
end sub

sub refreshSidebarIfNeeded()
    hasMultipleProfiles = (ProfileManager_getAllProfiles().Count() > 1)
    if hasMultipleProfiles <> m.hasSwitchProfileItem
        setupSidebar()
    end if
end sub

sub updateSidebarProfileHeader()
    activeProfile = m.global.activeProfile
    if activeProfile = invalid
        activeProfile = ProfileManager_syncGlobalActiveProfile(m.global)
    end if
    if activeProfile <> invalid
        avatarId = "avatar_1"
        if activeProfile.avatarId <> invalid and activeProfile.avatarId <> ""
            avatarId = activeProfile.avatarId
        end if
        if m.sidebarAvatarPoster <> invalid
            m.sidebarAvatarPoster.uri = ProfileManager_getAvatarUri(avatarId)
        end if

        profileName = "Profile"
        if activeProfile.name <> invalid and activeProfile.name <> ""
            profileName = activeProfile.name
        end if
        m.activeProfileName = profileName
        if m.sidebarProfileNameLabel <> invalid
            m.sidebarProfileNameLabel.text = profileName
        end if
    end if
end sub

sub onFocusChanged()
    if m.top.hasFocus()
        refreshSidebarIfNeeded()
        m.sidebarMenu.setFocus(true)
        updateSidebarProfileHeader()
        updateClock()
        updateLoginStatus()
    end if
end sub

sub login()
    stopAuthTask()
    m.authTask = createObject("roSGNode", "AuthTask")
    m.authTask.mode = "auto"
    m.authTask.observeField("result", "onAuthTaskFinished")
    m.authTask.control = "RUN"
end sub

sub onAuthTaskFinished()
    res = invalid
    if m.authTask <> invalid
        res = m.authTask.result
    end if
    stopAuthTask()

    m.global.loggedIn = (res <> invalid and res.success = true)
    updateLoginStatus()
end sub

sub stopAuthTask()
    if m.authTask <> invalid
        m.authTask.unobserveField("result")
        m.authTask.control = "STOP"
        m.authTask = invalid
    end if
end sub

sub setupSidebar()
    m.sidebarItems = [
        { title: "LIVE-TV", icon: "pkg:/images/icon_livetv.png", target: "VideoScreen" },
        { title: "EPG", icon: "pkg:/images/icon_epg.png", target: "EpgScreen" },
        { title: "RECORDED TV", icon: "pkg:/images/icon_recordings.png", target: "RecordingsScreen" },
        { title: "SETTINGS", icon: "pkg:/images/icon_settings.png", target: "SettingsScreen" }
    ]

    m.hasSwitchProfileItem = (ProfileManager_getAllProfiles().Count() > 1)
    if m.hasSwitchProfileItem
        m.sidebarItems.push({ title: "SWITCH PROFILE", icon: "pkg:/images/icon_switch_profile.png", target: "switchProfile" })
    end if

    content = createObject("roSGNode", "ContentNode")
    for each item in m.sidebarItems
        node = content.createChild("ContentNode")
        node.title = item.title
        node.hdPosterUrl = item.icon
    next

    m.sidebarMenu.content = content
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    handled = false
    if press
        notifyUserActivity()
        if key = "back"
            handled = true
        end if
    end if
    return handled
end function

sub onMenuItemFocused()
    notifyUserActivity()
end sub

sub notifyUserActivity()
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
end sub

sub onMenuItemSelected()
    selectedIndex = m.sidebarMenu.itemSelected
    if selectedIndex = invalid or selectedIndex < 0 or selectedIndex >= m.sidebarItems.Count() then return

    target = m.sidebarItems[selectedIndex].target
    if target <> ""
        if target = "switchProfile"
            stopAuthTask()
        end if
        m.top.navigationRequest = target
    end if
end sub

Function updateClock() As Void
    currentTime = CreateObject("roDateTime")
    currentTime.ToLocalTime()
    hourNum = currentTime.getHours()
    hours = hourNum.ToStr()
    minutes = currentTime.getMinutes().ToStr()

    if hours.Len() < 2 then hours = "0" + hours
    if minutes.Len() < 2 then minutes = "0" + minutes

    m.timeLabel.text = hours + ":" + minutes
    m.dateLabel.text = UCase(currentTime.AsDateString("long-date"))

    if m.greetingLabel <> invalid
        if hourNum >= 5 and hourNum < 12
            greeting = "Good morning"
        else if hourNum >= 12 and hourNum < 18
            greeting = "Good afternoon"
        else
            greeting = "Good evening"
        end if
        m.greetingLabel.text = greeting + ", " + m.activeProfileName
    end if
End Function

Function updateLoginStatus() As Void
    if m.global.loggedIn = true
        m.LoginStatusCircle.blendColor = m.theme.success
        m.LoginStatusLabel.text = "Logged in"
    else
        m.LoginStatusCircle.blendColor = m.theme.error
        m.LoginStatusLabel.text = "Not logged in"
    end if
End Function
