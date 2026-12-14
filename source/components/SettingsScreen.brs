Sub init()
    m.authTask = invalid
    m.channelListTask = invalid
    m.pendingLoginEmail = ""
    m.pendingLoginPassword = ""

    ' Logged-out Login form nodes
    m.loginContainer = m.top.findNode("LoginContainer")
    m.emailFieldGroup = m.top.findNode("emailFieldGroup")
    m.passwordFieldGroup = m.top.findNode("passwordFieldGroup")
    m.loginButton = m.top.findNode("loginButton")
    m.statusLabel = m.top.findNode("statusLabel")

    m.emailText = m.top.findNode("emailText")
    m.passwordText = m.top.findNode("passwordText")
    m.emailBorder = m.top.findNode("emailBorder")
    m.passwordBorder = m.top.findNode("passwordBorder")
    m.buttonBg = m.top.findNode("buttonBg")
    m.buttonText = m.top.findNode("buttonText")

    ' Logged-in Sidebar & Content nodes
    m.sidebarGroup = m.top.findNode("SidebarGroup")
    m.sidebarAvatarPoster = m.top.findNode("sidebarAvatarPoster")
    m.sidebarProfileNameLabel = m.top.findNode("sidebarProfileNameLabel")
    m.sidebarMenu = m.top.findNode("sidebarMenu")
    m.contentAreaGroup = m.top.findNode("ContentAreaGroup")

    m.profilePanel = m.top.findNode("ProfilePanel")
    m.profileAvatarPoster = m.top.findNode("profileAvatarPoster")
    m.profileEditBadgeBorder = m.top.findNode("profileEditBadgeBorder")
    m.profileEditBadgeBg = m.top.findNode("profileEditBadgeBg")
    m.profileNameBorder = m.top.findNode("profileNameBorder")
    m.profileNameText = m.top.findNode("profileNameText")
    m.profilePinStatusLabel = m.top.findNode("profilePinStatusLabel")
    m.profileSetPinBorder = m.top.findNode("profileSetPinBorder")
    m.profileSetPinBg = m.top.findNode("profileSetPinBg")
    m.profileSetPinText = m.top.findNode("profileSetPinText")
    m.profileRemovePinButton = m.top.findNode("profileRemovePinButton")
    m.profileRemovePinBorder = m.top.findNode("profileRemovePinBorder")
    m.profileRemovePinBg = m.top.findNode("profileRemovePinBg")
    m.profileRemovePinText = m.top.findNode("profileRemovePinText")
    m.profileStatusLabel = m.top.findNode("profileStatusLabel")
    m.avatarPickerOverlay = m.top.findNode("AvatarPickerOverlay")
    m.avatarGridContainer = m.top.findNode("avatarGridContainer")

    m.favoritesPanel = m.top.findNode("FavoritesPanel")
    m.favoritesCountLabel = m.top.findNode("favoritesCountLabel")
    m.favoritesStatusLabel = m.top.findNode("favoritesStatusLabel")
    m.channelList = m.top.findNode("channelList")
    m.channelListContent = m.top.findNode("channelListContent")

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

    m.emailValue = ""
    m.passwordValue = ""
    m.loginFocusIndex = 0
    m.profileFocusIndex = 0
    m.accountFocusIndex = 0
    m.accountFocusTargets = []
    m.pendingDeleteProfileId = ""
    m.pendingPin = ""
    m.dialogReturnFocusZone = ""
    m.dialogReturnProfileIndex = 0
    m.dialogReturnAccountIndex = 0
    m.isAvatarPickerOpen = false
    m.avatarOptions = ProfileManager_getAvatarOptions()
    m.avatarPickerIndex = 0
    m.avatarCellBorders = []
    m.avatarCellBgs = []

    m.sidebarItems = []
    m.activeSectionId = "profile"
    m.activeFocusZone = "login"

    m.channels = []
    m.checkIdToCid = []
    m.favorites = {}

    m.top.focusable = true
    m.top.observeField("focusedChild", "onFocusChanged")
    m.global.observeField("loggedIn", "onAuthStateChanged")
    m.global.observeField("activeProfile", "onActiveProfileChanged")
    m.sidebarMenu.observeField("itemFocused", "onSidebarItemFocused")
    m.sidebarMenu.observeField("itemSelected", "onSidebarItemSelected")
    m.channelList.observeField("itemSelected", "onChannelSelected")

    loadAuthData()
    buildAvatarPickerGrid()
    updateLoginFocusUI()
    updateSettingsMode()
End Sub

Function isLoggedInMode() as Boolean
    return (m.global.loggedIn = true or m.global.useMocks = true)
End Function

Sub updateSettingsMode()
    if isLoggedInMode()
        m.loginContainer.visible = false
        m.sidebarGroup.visible = true
        m.contentAreaGroup.visible = true
        setupSidebar()
        showSection("profile")
        m.activeFocusZone = "sidebar"
        m.sidebarMenu.setFocus(true)
    else
        m.sidebarGroup.visible = false
        m.contentAreaGroup.visible = false
        m.loginContainer.visible = true
        m.channels = []
        m.activeFocusZone = "login"
        m.loginFocusIndex = 0
        updateLoginFocusUI()
        m.loginContainer.setFocus(true)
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
        refreshProfilePanelUI()
        updateProfileFocusUI(false)
    else if sectionId = "favorites"
        loadChannelsAndFavorites()
    else if sectionId = "account"
        if m.emailValue <> ""
            m.accountEmailLabel.text = m.emailValue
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
        m.channelList.setFocus(true)
    else if m.activeSectionId = "profile"
        m.activeFocusZone = "content"
        m.profilePanel.setFocus(true)
        updateProfileFocusUI(true)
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
    m.channelList.setFocus(false)
    updateProfileFocusUI(false)
    updateAccountFocusUI(false)
    m.activeFocusZone = "sidebar"
    m.sidebarMenu.setFocus(true)
End Sub

Sub refreshProfilePanelUI()
    activeProfile = ProfileManager_syncGlobalActiveProfile(m.global)
    m.profileAvatarPoster.uri = ProfileManager_getAvatarUri(activeProfile.avatarId)
    m.profileNameText.text = activeProfile.name

    hasPin = (activeProfile.pin <> invalid and activeProfile.pin <> "")
    if hasPin
        m.profilePinStatusLabel.text = "PIN: Protected (4-digit PIN set)"
        m.profileSetPinText.text = "Change PIN"
        m.profileRemovePinButton.visible = true
    else
        m.profilePinStatusLabel.text = "PIN: Not set"
        m.profileSetPinText.text = "Set PIN"
        m.profileRemovePinButton.visible = false
    end if

    maxIndex = maxProfileFocusIndex()
    if m.profileFocusIndex > maxIndex
        m.profileFocusIndex = maxIndex
    end if
End Sub

Function maxProfileFocusIndex() as Integer
    if m.profileRemovePinButton.visible = true
        return 3
    end if
    return 2
End Function

Sub updateProfileFocusUI(isFocused as Boolean)
    m.profileEditBadgeBorder.color = "#3A3F47"
    m.profileEditBadgeBg.color = "#22252A"
    m.profileNameBorder.color = "#3A3F47"
    m.profileSetPinBorder.color = "#3A3F47"
    m.profileSetPinBg.color = "#FFFFFF"
    m.profileSetPinText.color = "#2B2B2B"
    m.profileRemovePinBorder.color = "#3A3F47"
    m.profileRemovePinBg.color = "#22252A"
    m.profileRemovePinText.color = "#FFFFFF"

    if not isFocused then return

    maxIndex = maxProfileFocusIndex()
    if m.profileFocusIndex > maxIndex
        m.profileFocusIndex = maxIndex
    end if

    if m.profileFocusIndex = 0
        m.profileEditBadgeBorder.color = "#FFFFFF"
        m.profileEditBadgeBg.color = "#3399FF"
    else if m.profileFocusIndex = 1
        m.profileNameBorder.color = "#3399FF"
    else if m.profileFocusIndex = 2
        m.profileSetPinBorder.color = "#FFFFFF"
        m.profileSetPinBg.color = "#3399FF"
        m.profileSetPinText.color = "#FFFFFF"
    else if m.profileFocusIndex = 3
        m.profileRemovePinBorder.color = "#FFFFFF"
        m.profileRemovePinBg.color = "#E53935"
        m.profileRemovePinText.color = "#FFFFFF"
    end if
End Sub

Sub showProfileStatus(message as String, isSuccess as Boolean)
    m.profileStatusLabel.text = message
    m.profileStatusLabel.visible = true
    if isSuccess
        m.profileStatusLabel.color = "#00AA00"
    else
        m.profileStatusLabel.color = "#FF3333"
    end if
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
        if m.isAvatarPickerOpen
            m.avatarPickerOverlay.setFocus(true)
            return
        end if
        if isLoggedInMode()
            if m.activeFocusZone = "sidebar"
                m.sidebarMenu.setFocus(true)
            else if m.activeFocusZone = "content"
                if m.activeSectionId = "favorites"
                    m.channelList.setFocus(true)
                else if m.activeSectionId = "profile"
                    m.profilePanel.setFocus(true)
                else if m.activeSectionId = "account"
                    m.accountPanel.setFocus(true)
                end if
            end if
        else
            m.loginContainer.setFocus(true)
            updateLoginFocusUI()
        end if
    end if
End Sub

'=============================================================================
' Login Form Focus & Dialogs
'=============================================================================

Sub updateLoginFocusUI()
    m.emailBorder.color = "#3A3F47"
    m.passwordBorder.color = "#3A3F47"
    m.buttonBg.color = "#FFFFFF"
    m.buttonText.color = "#2B2B2B"

    if m.loginFocusIndex = 0
        m.emailBorder.color = "#3399FF"
    else if m.loginFocusIndex = 1
        m.passwordBorder.color = "#3399FF"
    else if m.loginFocusIndex = 2
        m.buttonBg.color = "#3399FF"
        m.buttonText.color = "#FFFFFF"
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if m.dialogPane.getChildCount() > 0
        if key = "back"
            closeActiveDialogAndRestoreFocus()
            return true
        end if
        return false
    end if

    if m.isAvatarPickerOpen
        return handleAvatarPickerKey(key)
    end if

    if not isLoggedInMode()
        if key = "down"
            if m.loginFocusIndex < 2
                m.loginFocusIndex = m.loginFocusIndex + 1
                updateLoginFocusUI()
                return true
            end if
        else if key = "up"
            if m.loginFocusIndex > 0
                m.loginFocusIndex = m.loginFocusIndex - 1
                updateLoginFocusUI()
                return true
            end if
        else if key = "OK"
            if m.loginFocusIndex = 0
                openTextInputDialog("Email eingeben", m.emailValue, "email")
                return true
            else if m.loginFocusIndex = 1
                openTextInputDialog("Passwort eingeben", m.passwordValue, "password")
                return true
            else if m.loginFocusIndex = 2
                triggerLoginFlow()
                return true
            end if
        else if key = "back"
            stopActiveTasks()
            m.top.navigationRequest = "pop"
            return true
        end if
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

    if m.activeFocusZone = "content" or m.channelList.hasFocus()
        if m.activeSectionId = "profile"
            if key = "down"
                if m.profileFocusIndex < maxProfileFocusIndex()
                    m.profileFocusIndex = m.profileFocusIndex + 1
                    updateProfileFocusUI(true)
                end if
                return true
            else if key = "up"
                if m.profileFocusIndex > 0
                    m.profileFocusIndex = m.profileFocusIndex - 1
                    updateProfileFocusUI(true)
                end if
                return true
            else if key = "OK"
                handleProfileActionPressed()
                return true
            else if key = "left" or key = "back"
                returnToSidebar()
                return true
            end if
        else if m.activeSectionId = "account"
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

Sub handleProfileActionPressed()
    activeProfile = ProfileManager_getActiveProfile()
    if m.profileFocusIndex = 0
        openAvatarPicker()
    else if m.profileFocusIndex = 1
        openTextInputDialog("Profile Name", activeProfile.name, "profile_name")
    else if m.profileFocusIndex = 2
        openPinPadDialog("Enter 4-Digit PIN", "pin_entry")
    else if m.profileFocusIndex = 3 and m.profileRemovePinButton.visible = true
        openRemovePinConfirmDialog()
    end if
End Sub

Sub buildAvatarPickerGrid()
    m.avatarCellBorders = []
    m.avatarCellBgs = []

    colCount = 4
    cellSize = 180
    spacing = 25
    stepSize = cellSize + spacing

    for i = 0 to m.avatarOptions.Count() - 1
        option = m.avatarOptions[i]
        col = i mod colCount
        row = Int(i / colCount)

        cell = createObject("roSGNode", "Group")
        cell.translation = [col * stepSize, row * stepSize]

        border = createObject("roSGNode", "Rectangle")
        border.width = cellSize
        border.height = cellSize
        border.color = "#3A3F47"
        cell.appendChild(border)

        bg = createObject("roSGNode", "Rectangle")
        bg.width = cellSize - 8
        bg.height = cellSize - 8
        bg.color = "#22252A"
        bg.translation = [4, 4]
        cell.appendChild(bg)

        poster = createObject("roSGNode", "Poster")
        poster.width = cellSize - 28
        poster.height = cellSize - 28
        poster.loadDisplayMode = "scaleToFit"
        poster.uri = option.uri
        poster.translation = [14, 14]
        cell.appendChild(poster)

        m.avatarGridContainer.appendChild(cell)
        m.avatarCellBorders.push(border)
        m.avatarCellBgs.push(bg)
    next
End Sub

Sub openAvatarPicker()
    activeProfile = ProfileManager_getActiveProfile()
    m.avatarPickerIndex = 0
    for i = 0 to m.avatarOptions.Count() - 1
        if m.avatarOptions[i].id = activeProfile.avatarId
            m.avatarPickerIndex = i
            exit for
        end if
    next

    m.isAvatarPickerOpen = true
    m.avatarPickerOverlay.visible = true
    updateAvatarPickerFocusUI()
    m.avatarPickerOverlay.setFocus(true)
End Sub

Sub closeAvatarPicker()
    m.isAvatarPickerOpen = false
    m.avatarPickerOverlay.visible = false
    m.activeFocusZone = "content"
    m.profileFocusIndex = 0
    m.profilePanel.setFocus(true)
    updateProfileFocusUI(true)
End Sub

Sub updateAvatarPickerFocusUI()
    for i = 0 to m.avatarCellBorders.Count() - 1
        if i = m.avatarPickerIndex
            m.avatarCellBorders[i].color = "#FFFFFF"
            m.avatarCellBgs[i].color = "#3399FF"
        else
            m.avatarCellBorders[i].color = "#3A3F47"
            m.avatarCellBgs[i].color = "#22252A"
        end if
    next
End Sub

Function handleAvatarPickerKey(key as String) as Boolean
    colCount = 4
    total = m.avatarOptions.Count()

    if key = "left"
        if (m.avatarPickerIndex mod colCount) > 0
            m.avatarPickerIndex = m.avatarPickerIndex - 1
            updateAvatarPickerFocusUI()
        end if
        return true
    else if key = "right"
        if (m.avatarPickerIndex mod colCount) < (colCount - 1) and (m.avatarPickerIndex + 1) < total
            m.avatarPickerIndex = m.avatarPickerIndex + 1
            updateAvatarPickerFocusUI()
        end if
        return true
    else if key = "up"
        if m.avatarPickerIndex >= colCount
            m.avatarPickerIndex = m.avatarPickerIndex - colCount
            updateAvatarPickerFocusUI()
        end if
        return true
    else if key = "down"
        if (m.avatarPickerIndex + colCount) < total
            m.avatarPickerIndex = m.avatarPickerIndex + colCount
            updateAvatarPickerFocusUI()
        end if
        return true
    else if key = "OK"
        if m.avatarPickerIndex >= 0 and m.avatarPickerIndex < total
            chosen = m.avatarOptions[m.avatarPickerIndex]
            ProfileManager_updateActiveProfile({ avatarId: chosen.id })
            refreshProfilePanelUI()
            showProfileStatus("Avatar updated.", true)
        end if
        closeAvatarPicker()
        return true
    else if key = "back"
        closeAvatarPicker()
        return true
    end if

    return true
End Function

Sub openTextInputDialog(title as String, currentText as String, mode as String)
    kbDialog = createObject("roSGNode", "StandardKeyboardDialog")
    kbDialog.title = title
    kbDialog.text = currentText
    kbDialog.buttons = ["OK", "Cancel"]
    showSceneDialog(kbDialog, mode)
End Sub

Sub openPinPadDialog(title as String, mode as String)
    pinDialog = createObject("roSGNode", "StandardPinPadDialog")
    pinDialog.title = title
    pinDialog.buttons = ["OK", "Cancel"]
    showSceneDialog(pinDialog, mode)
End Sub

Sub openRemovePinConfirmDialog()
    confirmDialog = createObject("roSGNode", "StandardMessageDialog")
    confirmDialog.title = "Remove PIN"
    confirmDialog.message = ["Are you sure you want to remove the profile PIN?"]
    confirmDialog.buttons = ["Remove", "Cancel"]
    showSceneDialog(confirmDialog, "remove_pin")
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
    m.dialogReturnProfileIndex = m.profileFocusIndex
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
    m.pendingPin = ""
    m.pendingDeleteProfileId = ""
    restoreFocusAfterDialog()
End Sub

Sub closeActiveDialogAndRestoreFocus()
    while m.dialogPane.getChildCount() > 0
        dlg = m.dialogPane.getChild(0)
        dlg.unobserveField("buttonSelected")
        m.dialogPane.removeChild(dlg)
    end while

    m.pendingPin = ""
    restoreFocusAfterDialog()
End Sub

Sub restoreFocusAfterDialog()
    if isLoggedInMode()
        if m.activeSectionId = "profile"
            m.activeFocusZone = "content"
            if m.dialogReturnProfileIndex <= maxProfileFocusIndex()
                m.profileFocusIndex = m.dialogReturnProfileIndex
            else
                m.profileFocusIndex = maxProfileFocusIndex()
            end if
            m.profilePanel.setFocus(true)
            updateProfileFocusUI(true)
        else if m.activeSectionId = "account"
            m.activeFocusZone = "content"
            if m.dialogReturnAccountIndex < m.accountFocusTargets.Count()
                m.accountFocusIndex = m.dialogReturnAccountIndex
            else
                m.accountFocusIndex = m.accountFocusTargets.Count() - 1
            end if
            if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
            m.accountPanel.setFocus(true)
            updateAccountFocusUI(true)
        else if m.activeSectionId = "favorites"
            m.activeFocusZone = "content"
            m.channelList.setFocus(true)
        else
            m.activeFocusZone = "sidebar"
            m.sidebarMenu.setFocus(true)
        end if
    else
        m.loginContainer.setFocus(true)
        updateLoginFocusUI()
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
        if mode = "email"
            inputText = dialog.text
            m.emailValue = inputText
            if inputText <> ""
                m.emailText.text = inputText
                m.emailText.color = "#FFFFFF"
            else
                m.emailText.text = "email@example.com"
                m.emailText.color = "#70757E"
            end if
            m.loginFocusIndex = 1
        else if mode = "password"
            inputText = dialog.text
            m.passwordValue = inputText
            if inputText <> ""
                masked = ""
                for i = 1 to inputText.len()
                    masked = masked + "•"
                end for
                m.passwordText.text = masked
                m.passwordText.color = "#FFFFFF"
            else
                m.passwordText.text = "••••••••"
                m.passwordText.color = "#70757E"
            end if
            m.loginFocusIndex = 2
        else if mode = "profile_name"
            trimmedName = dialog.text.Trim()
            if trimmedName <> ""
                ProfileManager_updateActiveProfile({ name: trimmedName })
                refreshProfilePanelUI()
                showProfileStatus("Profile name updated.", true)
            else
                showProfileStatus("Profile name cannot be empty.", false)
            end if
        else if mode = "pin_entry"
            enteredPin = dialog.pin.Trim()
            if enteredPin.Len() <> 4
                showProfileStatus("Please enter a 4-digit PIN.", false)
            else
                m.pendingPin = enteredPin
                openPinPadDialog("Confirm 4-Digit PIN", "pin_confirm")
                return
            end if
        else if mode = "pin_confirm"
            confirmPin = dialog.pin.Trim()
            if confirmPin = m.pendingPin and m.pendingPin.Len() = 4
                ProfileManager_updateActiveProfile({ pin: m.pendingPin })
                m.pendingPin = ""
                refreshProfilePanelUI()
                showProfileStatus("PIN saved.", true)
            else
                m.pendingPin = ""
                showProfileStatus("PINs did not match. Please try again.", false)
            end if
        else if mode = "remove_pin"
            ProfileManager_updateActiveProfile({ pin: "" })
            refreshProfilePanelUI()
            showProfileStatus("PIN removed.", true)
        else if mode = "create_profile"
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
        m.pendingPin = ""
        m.pendingDeleteProfileId = ""
    end if

    restoreFocusAfterDialog()
End Sub

Function loadAuthData() as Void
    registry = CreateObject("roRegistrySection", "Auth")
    if registry.Exists("email")
        m.emailValue = registry.Read("email")
        m.emailText.text = m.emailValue
        m.emailText.color = "#FFFFFF"
    end if
End Function

Function onAuthStateChanged() as Void
    updateSettingsMode()
End Function

'=============================================================================
' Favorites Feature - Channel List & Selection
'=============================================================================

Function loadChannelsAndFavorites() as Void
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
End Function

Sub onChannelListLoaded()
    result = invalid
    if m.channelListTask <> invalid
        result = m.channelListTask.result
    end if
    stopChannelListTask()

    if result <> invalid and result.success = true
        parseChannelGroups(result.channels)
        buildChannelListUI()
        hideFavoritesStatus()
        updateFavoritesCounterAndWarning()
    else
        showFavoritesStatus("Failed to load channels. Please try again.", false)
    end if
End Sub

Sub stopChannelListTask()
    if m.channelListTask <> invalid
        m.channelListTask.unobserveField("result")
        m.channelListTask.control = "STOP"
        m.channelListTask = invalid
    end if
End Sub

Sub stopAuthTask()
    if m.authTask <> invalid
        m.authTask.unobserveField("result")
        m.authTask.control = "STOP"
        m.authTask = invalid
    end if
End Sub

Sub stopActiveTasks()
    stopAuthTask()
    stopChannelListTask()
End Sub

Function parseChannelGroups(channelGroups as Object) as Void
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
End Function

Function addChannelToMasterList(channel as Object) as Void
    channelId = channel.id.Trim()
    cid = channel.cid.Trim()
    title = channel.title.Trim()

    if channelId <> "" and title <> ""
        m.channels.push({ id: channelId, cid: cid, title: title })
    end if
End Function

Function buildChannelListUI() as Void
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
End Function

Function onChannelSelected(event as Object) as Void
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
End Function

Function updateFavoritesCounterAndWarning() as Void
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
End Function

Function showFavoritesStatusColor(message as String, color as String) as Void
    m.favoritesStatusLabel.text = message
    m.favoritesStatusLabel.color = color
    m.favoritesStatusLabel.visible = true
End Function

Function showFavoritesStatus(message as String, isLoading as Boolean) as Void
    if isLoading
        showFavoritesStatusColor(message, "#A0A5AE")
    else
        showFavoritesStatusColor(message, "#FF3333")
    end if
End Function

Function hideFavoritesStatus() as Void
    m.favoritesStatusLabel.text = ""
    m.favoritesStatusLabel.visible = false
End Function

'=============================================================================
' Login Flow
'=============================================================================

Function triggerLoginFlow() as Void
    if m.authTask <> invalid then return

    email = m.emailValue.Trim()
    password = m.passwordValue

    if email = "" or password = ""
        showStatus("Error: Please enter both email and password.", false)
        return
    end if

    m.pendingLoginEmail = email
    m.pendingLoginPassword = password
    showStatus("Logging in...", true)

    m.authTask = createObject("roSGNode", "AuthTask")
    m.authTask.mode = "login"
    m.authTask.email = email
    m.authTask.password = password
    m.authTask.observeField("result", "onLoginTaskFinished")
    m.authTask.control = "RUN"
End Function

Sub onLoginTaskFinished()
    result = invalid
    if m.authTask <> invalid
        result = m.authTask.result
    end if
    stopAuthTask()

    if result <> invalid and result.success = true
        saveAuthData(m.pendingLoginEmail, m.pendingLoginPassword)
        m.pendingLoginEmail = ""
        m.pendingLoginPassword = ""
        m.statusLabel.visible = false
        m.global.loggedIn = true
    else
        m.pendingLoginEmail = ""
        m.pendingLoginPassword = ""
        showStatus("Login failed. Please check your credentials.", false)
    end if
End Sub

Function onLogoutPressed() as Void
    stopActiveTasks()
    clearAuthData()
    HttpManager_clearSession()
    m.channels = []
    m.global.loggedIn = false
    showStatus("Logged out successfully.", true)
End Function

Function clearAuthData() as Void
    registry = CreateObject("roRegistrySection", "Auth")
    if registry.Exists("email")
        registry.Delete("email")
    end if
    if registry.Exists("password")
        registry.Delete("password")
    end if
    registry.Flush()

    m.emailValue = ""
    m.passwordValue = ""
    m.emailText.text = "email@example.com"
    m.emailText.color = "#70757E"
    m.passwordText.text = "••••••••"
    m.passwordText.color = "#70757E"
End Function

Function saveAuthData(email as String, password as String) as Void
    registry = CreateObject("roRegistrySection", "Auth")
    registry.Write("email", email)
    registry.Write("password", password)
    registry.Flush()
End Function

Function showStatus(message as String, success as Boolean) as Void
    m.statusLabel.text = message
    m.statusLabel.visible = true
    if success
        m.statusLabel.color = "#00AA00"
    else
        m.statusLabel.color = "#FF3333"
    end if
End Function
