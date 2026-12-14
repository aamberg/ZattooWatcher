Sub init()
    ' Logged-out Login panel
    m.loginPanel = m.top.findNode("loginPanel")

    ' Logged-in Sidebar & Content nodes
    m.sidebarGroup = m.top.findNode("SidebarGroup")
    m.sidebarAvatarPoster = m.top.findNode("sidebarAvatarPoster")
    m.sidebarProfileNameLabel = m.top.findNode("sidebarProfileNameLabel")
    m.sidebarMenu = m.top.findNode("sidebarMenu")
    m.contentAreaGroup = m.top.findNode("ContentAreaGroup")

    m.profilePanel = m.top.findNode("profilePanel")
    m.favoritesPanel = m.top.findNode("favoritesPanel")

    m.accountPanel = m.top.findNode("AccountPanel")
    m.accountProfilesSection = m.top.findNode("accountProfilesSection")
    m.accountProfilesListGroup = m.top.findNode("accountProfilesListGroup")
    m.createProfileButtonBorder = m.top.findNode("createProfileButtonBorder")
    m.createProfileButtonBg = m.top.findNode("createProfileButtonBg")
    m.createProfileButtonText = m.top.findNode("createProfileButtonText")
    m.accountProfileStatusLabel = m.top.findNode("accountProfileStatusLabel")
    m.accountEmailLabel = m.top.findNode("accountEmailLabel")
    m.logoutButtonBorder = m.top.findNode("logoutButtonBorder")
    m.logoutButtonBg = m.top.findNode("logoutButtonBg")
    m.logoutButtonText = m.top.findNode("logoutButtonText")

    m.dialogPane = m.top.findNode("dialogPane")

    m.accountFocusIndex = 0
    m.accountFocusTargets = []
    m.pendingDeleteProfileId = ""
    m.dialogReturnFocusZone = ""
    m.dialogReturnAccountIndex = 0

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

    updateSettingsMode()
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

Function isLoggedInMode() as Boolean
    return (m.global.loggedIn = true or m.global.useMocks = true)
End Function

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
    next

    m.sidebarMenu.content = content
    m.sidebarMenu.jumpToItem = 0
End Sub

Sub onActiveProfileChanged()
    updateSidebarProfileHeader()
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
    m.profilePanel.visible = (sectionId = "profile")
    m.favoritesPanel.visible = (sectionId = "favorites")
    m.accountPanel.visible = (sectionId = "account")

    if sectionId = "profile"
        m.profilePanel.callFunc("refreshProfile")
        m.profilePanel.callFunc("unfocusPanel")
    else if sectionId = "favorites"
        m.favoritesPanel.callFunc("loadFavorites")
    else if sectionId = "account"
        storedEmail = getStoredAuthEmail()
        if storedEmail <> ""
            m.accountEmailLabel.text = storedEmail
        else if m.global.useMocks = true
            m.accountEmailLabel.text = "Mock Mode"
        else
            m.accountEmailLabel.text = "Zattoo Account"
        end if
        refreshAccountPanelUI()
        updateAccountFocusUI(false)
    end if
End Sub

Sub enterActiveSection()
    if not isLoggedInMode() then return

    if m.activeSectionId = "favorites"
        m.activeFocusZone = "content"
        m.favoritesPanel.callFunc("focusPanel")
    else if m.activeSectionId = "profile"
        m.activeFocusZone = "content"
        m.profilePanel.callFunc("focusPanel")
    else if m.activeSectionId = "account"
        m.activeFocusZone = "content"
        if m.accountFocusIndex >= m.accountFocusTargets.Count()
            m.accountFocusIndex = m.accountFocusTargets.Count() - 1
        end if
        if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
        m.accountPanel.setFocus(true)
        updateAccountFocusUI(true)
    end if
End Sub

Sub returnToSidebar()
    if not isLoggedInMode() then return
    m.favoritesPanel.callFunc("unfocusPanel")
    m.profilePanel.callFunc("unfocusPanel")
    updateAccountFocusUI(false)
    m.activeFocusZone = "sidebar"
    m.sidebarMenu.setFocus(true)
End Sub

Sub refreshAccountPanelUI()
    while m.accountProfilesListGroup.getChildCount() > 0
        m.accountProfilesListGroup.removeChildIndex(0)
    end while

    m.accountFocusTargets = []
    allProfiles = ProfileManager_getAllProfiles()
    isMain = ProfileManager_isActiveProfileMain()
    m.accountProfilesSection.visible = isMain

    if isMain
        for i = 0 to allProfiles.Count() - 1
            profile = allProfiles[i]
            rowGroup = createObject("roSGNode", "Group")
            rowGroup.translation = [0, i * 68]

            rowBg = createObject("roSGNode", "Rectangle")
            rowBg.width = 640
            rowBg.height = 60
            rowBg.color = "#1F2227"
            rowGroup.appendChild(rowBg)

            avatarPoster = createObject("roSGNode", "Poster")
            avatarPoster.width = 44
            avatarPoster.height = 44
            avatarPoster.loadDisplayMode = "scaleToFit"
            avatarPoster.translation = [10, 8]
            avatarPoster.uri = ProfileManager_getAvatarUri(profile.avatarId)
            rowGroup.appendChild(avatarPoster)

            nameLabel = createObject("roSGNode", "Label")
            nameLabel.text = profile.name
            nameLabel.font = "font:SmallBoldSystemFont"
            nameLabel.color = "#FFFFFF"
            nameLabel.width = 480
            nameLabel.height = 60
            nameLabel.vertAlign = "center"
            nameLabel.translation = [68, 0]
            rowGroup.appendChild(nameLabel)

            if profile.isMainProfile = true
                mainBadge = createObject("roSGNode", "Label")
                mainBadge.text = "Main"
                mainBadge.font = "font:SmallSystemFont"
                mainBadge.color = "#A0A5AE"
                mainBadge.width = 80
                mainBadge.height = 60
                mainBadge.horizAlign = "right"
                mainBadge.vertAlign = "center"
                mainBadge.translation = [544, 0]
                rowGroup.appendChild(mainBadge)
            else
                delGroup = createObject("roSGNode", "Group")
                delGroup.translation = [584, 8]

                delBorder = createObject("roSGNode", "Rectangle")
                delBorder.width = 48
                delBorder.height = 44
                delBorder.color = "#3A3F47"
                delGroup.appendChild(delBorder)

                delBg = createObject("roSGNode", "Rectangle")
                delBg.width = 44
                delBg.height = 40
                delBg.color = "#22252A"
                delBg.translation = [2, 2]
                delGroup.appendChild(delBg)

                delIcon = createObject("roSGNode", "Poster")
                delIcon.uri = "pkg:/images/icon_delete.png"
                delIcon.width = 24
                delIcon.height = 24
                delIcon.loadDisplayMode = "scaleToFit"
                delIcon.translation = [12, 10]
                delGroup.appendChild(delIcon)

                rowGroup.appendChild(delGroup)
                m.accountFocusTargets.push({
                    type: "delete",
                    profileId: profile.id,
                    profileName: profile.name,
                    border: delBorder,
                    bg: delBg
                })
            end if

            m.accountProfilesListGroup.appendChild(rowGroup)
        next

        m.accountFocusTargets.push({
            type: "create",
            atLimit: (allProfiles.Count() >= ProfileManager_getMaxProfiles())
        })
    end if

    m.accountFocusTargets.push({ type: "logout" })

    if m.accountFocusIndex >= m.accountFocusTargets.Count()
        m.accountFocusIndex = m.accountFocusTargets.Count() - 1
    end if
    if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
End Sub

Sub showAccountProfileStatus(message as String, isSuccess as Boolean)
    m.accountProfileStatusLabel.text = message
    m.accountProfileStatusLabel.visible = true
    if isSuccess
        m.accountProfileStatusLabel.color = "#00AA00"
    else
        m.accountProfileStatusLabel.color = "#FF3333"
    end if
End Sub

Sub updateAccountFocusUI(isFocused as Boolean)
    atLimit = (ProfileManager_getAllProfiles().Count() >= ProfileManager_getMaxProfiles())

    m.createProfileButtonBorder.color = "#3A3F47"
    if atLimit
        m.createProfileButtonBg.color = "#3A3F47"
        m.createProfileButtonText.color = "#A0A5AE"
    else
        m.createProfileButtonBg.color = "#FFFFFF"
        m.createProfileButtonText.color = "#2B2B2B"
    end if

    m.logoutButtonBorder.color = "#3A3F47"
    m.logoutButtonBg.color = "#FFFFFF"
    m.logoutButtonText.color = "#2B2B2B"

    for each target in m.accountFocusTargets
        if target.type = "delete"
            target.border.color = "#3A3F47"
            target.bg.color = "#22252A"
        end if
    next

    if not isFocused or m.accountFocusTargets.Count() = 0 then return

    if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
    if m.accountFocusIndex >= m.accountFocusTargets.Count()
        m.accountFocusIndex = m.accountFocusTargets.Count() - 1
    end if

    activeTarget = m.accountFocusTargets[m.accountFocusIndex]
    if activeTarget.type = "delete"
        activeTarget.border.color = "#FFFFFF"
        activeTarget.bg.color = "#E53935"
    else if activeTarget.type = "create"
        m.createProfileButtonBorder.color = "#FFFFFF"
        if atLimit
            m.createProfileButtonBg.color = "#555B65"
            m.createProfileButtonText.color = "#FFFFFF"
        else
            m.createProfileButtonBg.color = "#3399FF"
            m.createProfileButtonText.color = "#FFFFFF"
        end if
    else if activeTarget.type = "logout"
        m.logoutButtonBorder.color = "#FFFFFF"
        m.logoutButtonBg.color = "#3399FF"
        m.logoutButtonText.color = "#FFFFFF"
    end if
End Sub

Sub onFocusChanged()
    if m.top.hasFocus()
        scene = m.top.getScene()
        if scene <> invalid and scene.dialog <> invalid then return
        if m.dialogPane.getChildCount() > 0 then return
        if isLoggedInMode()
            if m.activeFocusZone = "sidebar"
                m.sidebarMenu.setFocus(true)
            else if m.activeFocusZone = "content"
                if m.activeSectionId = "favorites"
                    m.favoritesPanel.callFunc("focusPanel")
                else if m.activeSectionId = "profile"
                    m.profilePanel.callFunc("focusPanel")
                else if m.activeSectionId = "account"
                    m.accountPanel.setFocus(true)
                end if
            end if
        else
            m.loginPanel.callFunc("focusPanel")
        end if
    end if
End Sub

'=============================================================================
' Login Form Focus & Dialogs
'=============================================================================

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if m.dialogPane.getChildCount() > 0
        if key = "back"
            closeActiveDialogAndRestoreFocus()
            return true
        end if
        return false
    end if

    if not isLoggedInMode()
        return false
    end if

    ' Logged-in mode D-pad routing
    if m.sidebarMenu.hasFocus() or m.activeFocusZone = "sidebar"
        if key = "right"
            enterActiveSection()
            return true
        else if key = "back"
            stopActiveTasks()
            m.top.navigationRequest = "pop"
            return true
        end if
        return false
    end if

    if m.activeFocusZone = "content"
        if m.activeSectionId = "account"
            if key = "down"
                if m.accountFocusIndex < m.accountFocusTargets.Count() - 1
                    m.accountFocusIndex = m.accountFocusIndex + 1
                    updateAccountFocusUI(true)
                end if
                return true
            else if key = "up"
                if m.accountFocusIndex > 0
                    m.accountFocusIndex = m.accountFocusIndex - 1
                    updateAccountFocusUI(true)
                end if
                return true
            else if key = "OK"
                handleAccountActionPressed()
                return true
            else if key = "left" or key = "back"
                returnToSidebar()
                return true
            end if
        else if key = "left" or key = "back"
            returnToSidebar()
            return true
        end if
    end if

    return false
End Function

Sub handleAccountActionPressed()
    if m.accountFocusIndex < 0 or m.accountFocusIndex >= m.accountFocusTargets.Count() then return

    target = m.accountFocusTargets[m.accountFocusIndex]
    if target.type = "delete"
        openDeleteProfileConfirmDialog(target.profileId, target.profileName)
    else if target.type = "create"
        if ProfileManager_getAllProfiles().Count() >= ProfileManager_getMaxProfiles()
            showAccountProfileStatus("Maximum of 5 profiles reached.", false)
        else
            openTextInputDialog("New Profile Name", "", "create_profile")
        end if
    else if target.type = "logout"
        onLogoutPressed()
    end if
End Sub

Sub openTextInputDialog(title as String, currentText as String, mode as String)
    kbDialog = createObject("roSGNode", "StandardKeyboardDialog")
    kbDialog.title = title
    kbDialog.text = currentText
    kbDialog.buttons = ["OK", "Cancel"]
    showSceneDialog(kbDialog, mode)
End Sub

Sub openDeleteProfileConfirmDialog(profileId as String, profileName as String)
    m.pendingDeleteProfileId = profileId
    confirmDialog = createObject("roSGNode", "StandardMessageDialog")
    confirmDialog.title = "Delete Profile"
    confirmDialog.message = ["Delete profile """ + profileName + """ and its saved favorites?"]
    confirmDialog.buttons = ["Delete", "Cancel"]
    showSceneDialog(confirmDialog, "delete_profile")
End Sub

Sub showSceneDialog(dialog as Object, mode as String)
    m.activeInputMode = mode
    m.dialogReturnFocusZone = m.activeFocusZone
    m.dialogReturnAccountIndex = m.accountFocusIndex

    scene = m.top.getScene()
    if scene <> invalid
        dialog.observeField("buttonSelected", "onDialogButtonSelected")
        dialog.observeField("wasClosed", "onSceneDialogClosed")
        scene.dialog = dialog
    else
        m.dialogPane.appendChild(dialog)
        dialog.observeField("buttonSelected", "onDialogButtonSelected")
        dialog.setFocus(true)
    end if
End Sub

Sub onSceneDialogClosed(event as Object)
    dialog = event.getRoSGNode()
    if dialog <> invalid
        dialog.unobserveField("buttonSelected")
        dialog.unobserveField("wasClosed")
    end if
    m.pendingDeleteProfileId = ""
    restoreFocusAfterDialog()
End Sub

Sub closeActiveDialogAndRestoreFocus()
    while m.dialogPane.getChildCount() > 0
        dlg = m.dialogPane.getChild(0)
        dlg.unobserveField("buttonSelected")
        m.dialogPane.removeChild(dlg)
    end while

    m.pendingDeleteProfileId = ""
    restoreFocusAfterDialog()
End Sub

Sub restoreFocusAfterDialog()
    if isLoggedInMode()
        if m.activeSectionId = "account"
            m.activeFocusZone = "content"
            if m.dialogReturnAccountIndex < m.accountFocusTargets.Count()
                m.accountFocusIndex = m.dialogReturnAccountIndex
            else
                m.accountFocusIndex = m.accountFocusTargets.Count() - 1
            end if
            if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
            m.accountPanel.setFocus(true)
            updateAccountFocusUI(true)
        else if m.activeSectionId = "profile"
            m.activeFocusZone = "content"
            m.profilePanel.callFunc("focusPanel")
        else if m.activeSectionId = "favorites"
            m.activeFocusZone = "content"
            m.favoritesPanel.callFunc("focusPanel")
        else
            m.activeFocusZone = "sidebar"
            m.sidebarMenu.setFocus(true)
        end if
    else
        m.loginPanel.callFunc("focusPanel")
    end if
End Sub

Sub onDialogButtonSelected(event as Object)
    dialog = event.getRoSGNode()
    buttonIndex = dialog.buttonSelected
    mode = m.activeInputMode

    dialog.unobserveField("buttonSelected")
    dialog.unobserveField("wasClosed")

    scene = m.top.getScene()
    if scene <> invalid and scene.dialog <> invalid and scene.dialog.isSameNode(dialog)
        dialog.close = true
        scene.dialog = invalid
    else
        m.dialogPane.removeChild(dialog)
    end if

    if buttonIndex = 0
        if mode = "create_profile"
            res = ProfileManager_createProfile(dialog.text)
            if res.success
                refreshAccountPanelUI()
                showAccountProfileStatus("Profile """ + res.profile.name + """ created.", true)
            else
                showAccountProfileStatus(res.error, false)
            end if
        else if mode = "delete_profile"
            res = ProfileManager_deleteProfile(m.pendingDeleteProfileId)
            m.pendingDeleteProfileId = ""
            if res.success
                refreshAccountPanelUI()
                showAccountProfileStatus("Profile deleted.", true)
            else
                showAccountProfileStatus(res.error, false)
            end if
        end if
    else
        m.pendingDeleteProfileId = ""
    end if

    restoreFocusAfterDialog()
End Sub

Function getStoredAuthEmail() as String
    registry = CreateObject("roRegistrySection", "Auth")
    if registry.Exists("email")
        return registry.Read("email")
    end if
    return ""
End Function

Function onAuthStateChanged() as Void
    updateSettingsMode()
End Function

Sub stopActiveTasks()
    if m.loginPanel <> invalid
        m.loginPanel.callFunc("stopTasks")
    end if
    if m.favoritesPanel <> invalid
        m.favoritesPanel.callFunc("stopTasks")
    end if
End Sub

'=============================================================================
' Logout Flow
'=============================================================================

Function onLogoutPressed() as Void
    stopActiveTasks()
    m.loginPanel.callFunc("clearCredentials")
    HttpManager_clearSession()
    m.favoritesPanel.callFunc("clearCache")
    m.global.loggedIn = false
    m.loginPanel.callFunc("showStatusMessage", "Logged out successfully.", true)
End Function
