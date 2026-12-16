Sub init()
    m.loginPanel = m.top.findNode("loginPanel")
    m.sidebarGroup = m.top.findNode("SidebarGroup")
    m.sidebarAvatarPoster = m.top.findNode("sidebarAvatarPoster")
    m.sidebarProfileNameLabel = m.top.findNode("sidebarProfileNameLabel")
    m.sidebarMenu = m.top.findNode("sidebarMenu")
    m.contentAreaGroup = m.top.findNode("ContentAreaGroup")

    m.profilePanel = m.top.findNode("profilePanel")
    m.favoritesPanel = m.top.findNode("favoritesPanel")
    m.accountPanel = m.top.findNode("accountPanel")

    m.panels = {
        profile: m.profilePanel,
        favorites: m.favoritesPanel,
        account: m.accountPanel
    }

    m.sidebarItems = []
    m.activeSectionId = "profile"
    m.activeFocusZone = "login"

    m.top.focusable = true
    m.top.observeField("focusedChild", "onFocusChanged")
    m.global.observeField("loggedIn", "onAuthStateChanged")
    m.global.observeField("activeProfile", "onActiveProfileChanged")
    m.sidebarMenu.observeField("itemFocused", "onSidebarItemFocused")
    m.sidebarMenu.observeField("itemSelected", "onSidebarItemSelected")

    m.loginPanel.observeField("requestPop", "onLoginPanelRequestPop")
    m.profilePanel.observeField("requestBackToSidebar", "onPanelRequestBackToSidebar")
    m.profilePanel.observeField("profileUpdated", "onProfileUpdated")
    m.favoritesPanel.observeField("requestBackToSidebar", "onPanelRequestBackToSidebar")
    m.accountPanel.observeField("requestBackToSidebar", "onPanelRequestBackToSidebar")
    m.accountPanel.observeField("logoutRequested", "onLogoutRequested")

    updateSettingsMode()
End Sub

Function isLoggedInMode() as Boolean
    return (m.global.loggedIn = true or m.global.useMocks = true)
End Function

Sub onAuthStateChanged()
    updateSettingsMode()
End Sub

Sub onActiveProfileChanged()
    updateSidebarProfileHeader()
End Sub

Sub onProfileUpdated()
    updateSidebarProfileHeader()
End Sub

Sub onLoginPanelRequestPop()
    stopActiveTasks()
    m.top.navigationRequest = "pop"
End Sub

Sub onPanelRequestBackToSidebar()
    returnToSidebar()
End Sub

Sub onLogoutRequested()
    stopActiveTasks()
    m.loginPanel.callFunc("clearCredentials")
    HttpManager_clearSession()
    m.favoritesPanel.callFunc("clearCache")
    m.global.loggedIn = false
    m.loginPanel.callFunc("showStatusMessage", "Logged out successfully.", true)
End Sub

Sub updateSettingsMode()
    if isLoggedInMode()
        m.loginPanel.visible = false
        m.sidebarGroup.visible = true
        m.contentAreaGroup.visible = true
        setupSidebar()
        showSection("profile")
        m.activeFocusZone = "sidebar"
        m.sidebarMenu.setFocus(true)
    else
        m.sidebarGroup.visible = false
        m.contentAreaGroup.visible = false
        m.loginPanel.visible = true
        m.favoritesPanel.callFunc("clearCache")
        m.activeFocusZone = "login"
        m.loginPanel.callFunc("focusPanel")
    end if
End Sub

Sub setupSidebar()
    activeProfile = ProfileManager_syncGlobalActiveProfile(m.global)
    updateSidebarProfileHeader()

    m.sidebarItems = [
        { id: "profile", title: "Profile", icon: "pkg:/images/icon_profile.png" },
        { id: "favorites", title: "Favorites", icon: "pkg:/images/icon_favorites.png" }
    ]

    if activeProfile <> invalid and activeProfile.isMainProfile = true
        m.sidebarItems.push({ id: "account", title: "Account", icon: "pkg:/images/icon_account.png" })
    end if

    content = createObject("roSGNode", "ContentNode")
    for each item in m.sidebarItems
        node = content.createChild("ContentNode")
        node.title = item.title
        node.hdPosterUrl = item.icon
        node.addFields({ isSelected: (item.id = m.activeSectionId) })
    next

    m.sidebarMenu.content = content
    m.sidebarMenu.jumpToItem = 0
End Sub

Sub updateSidebarProfileHeader()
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
        if m.sidebarProfileNameLabel <> invalid
            m.sidebarProfileNameLabel.text = profileName
        end if
    end if
End Sub

Sub onSidebarItemFocused()
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
    idx = m.sidebarMenu.itemFocused
    if idx = invalid or idx < 0 or idx >= m.sidebarItems.Count() then return
    sectionId = m.sidebarItems[idx].id
    if sectionId <> m.activeSectionId
        showSection(sectionId)
    end if
End Sub

Sub onSidebarItemSelected()
    enterActiveSection()
End Sub

Sub showSection(sectionId as String)
    m.activeSectionId = sectionId
    if m.sidebarMenu.content <> invalid
        for i = 0 to m.sidebarItems.Count() - 1
            node = m.sidebarMenu.content.getChild(i)
            if node <> invalid
                node.isSelected = (m.sidebarItems[i].id = sectionId)
            end if
        next
    end if
    for each id in m.panels
        m.panels[id].visible = (id = sectionId)
    next

    if sectionId = "profile"
        m.profilePanel.callFunc("refreshProfile")
        m.profilePanel.callFunc("unfocusPanel")
    else if sectionId = "favorites"
        m.favoritesPanel.callFunc("loadFavorites")
    else if sectionId = "account"
        m.accountPanel.callFunc("refreshAccount")
        m.accountPanel.callFunc("unfocusPanel")
    end if
End Sub

Sub enterActiveSection()
    if not isLoggedInMode() then return
    activePanel = m.panels[m.activeSectionId]
    if activePanel <> invalid
        m.activeFocusZone = "content"
        activePanel.callFunc("focusPanel")
    end if
End Sub

Sub returnToSidebar()
    if not isLoggedInMode() then return
    for each id in m.panels
        m.panels[id].callFunc("unfocusPanel")
    next
    m.activeFocusZone = "sidebar"
    m.sidebarMenu.setFocus(true)
End Sub

Sub onFocusChanged()
    if m.top.hasFocus()
        scene = m.top.getScene()
        if scene <> invalid and scene.dialog <> invalid then return
        if isLoggedInMode()
            if m.activeFocusZone = "sidebar"
                m.sidebarMenu.setFocus(true)
            else if m.activeFocusZone = "content"
                activePanel = m.panels[m.activeSectionId]
                if activePanel <> invalid
                    activePanel.callFunc("focusPanel")
                end if
            end if
        else
            m.loginPanel.callFunc("focusPanel")
        end if
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
    if not isLoggedInMode() then return false

    if m.sidebarMenu.hasFocus() or m.activeFocusZone = "sidebar"
        if key = "right"
            enterActiveSection()
            return true
        else if key = "back"
            stopActiveTasks()
            m.top.navigationRequest = "pop"
            return true
        end if
    end if

    return false
End Function

Sub stopActiveTasks()
    if m.loginPanel <> invalid
        m.loginPanel.callFunc("stopTasks")
    end if
    if m.favoritesPanel <> invalid
        m.favoritesPanel.callFunc("stopTasks")
    end if
End Sub
