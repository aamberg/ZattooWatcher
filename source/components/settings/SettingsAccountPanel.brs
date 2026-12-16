Sub init()
    m.accountCard = m.top.findNode("accountCard")
    m.accountProfilesSection = m.top.findNode("accountProfilesSection")
    m.accountProfilesListGroup = m.top.findNode("accountProfilesListGroup")
    m.createProfileButtonBg = m.top.findNode("createProfileButtonBg")
    m.createProfileButtonText = m.top.findNode("createProfileButtonText")
    m.accountProfileStatusLabel = m.top.findNode("accountProfileStatusLabel")
    m.screenSaverBorder = m.top.findNode("screenSaverBorder")
    m.screenSaverBg = m.top.findNode("screenSaverBg")
    m.screenSaverValueLabel = m.top.findNode("screenSaverValueLabel")
    m.screenSaverChevronLabel = m.top.findNode("screenSaverChevronLabel")
    m.accountEmailLabel = m.top.findNode("accountEmailLabel")
    m.logoutButtonBg = m.top.findNode("logoutButtonBg")
    m.logoutButtonText = m.top.findNode("logoutButtonText")
    m.dialogPane = m.top.findNode("dialogPane")

    m.accountFocusIndex = 0
    m.accountFocusTargets = []
    m.pendingDeleteProfileId = ""
    m.activeInputMode = ""
    m.dialogReturnAccountIndex = 0
    m.currentScreenSaverTimeout = 60

    refreshAccount()
    updateAccountFocusUI(false)
End Sub

Sub refreshAccount()
    storedEmail = getStoredAuthEmail()
    if storedEmail <> ""
        m.accountEmailLabel.text = storedEmail
    else if m.global.useMocks = true
        m.accountEmailLabel.text = "Mock Mode"
    else
        m.accountEmailLabel.text = "Zattoo Account"
    end if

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

            rowBg = createObject("roSGNode", "Poster")
            rowBg.width = 640
            rowBg.height = 60
            rowBg.uri = "pkg:/images/m3/m3_row_16.9.png"
            rowBg.blendColor = "#1D2026"
            rowGroup.appendChild(rowBg)

            avatarPoster = createObject("roSGNode", "Poster")
            avatarPoster.width = 44
            avatarPoster.height = 44
            avatarPoster.loadDisplayMode = "scaleToFit"
            avatarPoster.translation = [12, 8]
            avatarPoster.uri = ProfileManager_getAvatarUri(profile.avatarId)
            rowGroup.appendChild(avatarPoster)

            nameLabel = createObject("roSGNode", "Label")
            nameLabel.text = profile.name
            nameLabel.font = M3_CreateFont(22, true)
            nameLabel.color = "#E2E2E9"
            nameLabel.width = 450
            nameLabel.height = 60
            nameLabel.vertAlign = "center"
            nameLabel.ellipsizeOnBoundary = true
            nameLabel.translation = [70, 0]
            rowGroup.appendChild(nameLabel)

            if profile.isMainProfile = true
                mainPillBg = createObject("roSGNode", "Poster")
                mainPillBg.width = 84
                mainPillBg.height = 34
                mainPillBg.uri = "pkg:/images/m3/m3_row_16.9.png"
                mainPillBg.blendColor = "#284777"
                mainPillBg.translation = [540, 13]
                rowGroup.appendChild(mainPillBg)

                mainBadge = createObject("roSGNode", "Label")
                mainBadge.text = "Main"
                mainBadge.font = M3_CreateFont(18, true)
                mainBadge.color = "#D3E3FD"
                mainBadge.width = 84
                mainBadge.height = 34
                mainBadge.horizAlign = "center"
                mainBadge.vertAlign = "center"
                mainBadge.translation = [540, 13]
                rowGroup.appendChild(mainBadge)
            else
                delGroup = createObject("roSGNode", "Group")
                delGroup.translation = [582, 8]

                delBg = createObject("roSGNode", "Poster")
                delBg.width = 44
                delBg.height = 44
                delBg.uri = "pkg:/images/m3/m3_circle.png"
                delBg.blendColor = "#3B2326"
                delGroup.appendChild(delBg)

                delIcon = createObject("roSGNode", "Poster")
                delIcon.uri = "pkg:/images/icon_delete.png"
                delIcon.width = 22
                delIcon.height = 22
                delIcon.blendColor = "#F2B8B5"
                delIcon.loadDisplayMode = "scaleToFit"
                delIcon.translation = [11, 11]
                delGroup.appendChild(delIcon)

                rowGroup.appendChild(delGroup)
                m.accountFocusTargets.push({
                    type: "delete",
                    profileId: profile.id,
                    profileName: profile.name,
                    bg: delBg,
                    icon: delIcon
                })
            end if

            m.accountProfilesListGroup.appendChild(rowGroup)
        next

        m.accountFocusTargets.push({
            type: "create",
            atLimit: (allProfiles.Count() >= ProfileManager_getMaxProfiles())
        })
    end if

    refreshScreenSaverLabel()
    m.accountFocusTargets.push({ type: "screensaver" })
    m.accountFocusTargets.push({ type: "logout" })

    if m.accountFocusIndex >= m.accountFocusTargets.Count()
        m.accountFocusIndex = m.accountFocusTargets.Count() - 1
    end if
    if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
End Sub

Sub focusPanel()
    if m.accountFocusIndex >= m.accountFocusTargets.Count()
        m.accountFocusIndex = m.accountFocusTargets.Count() - 1
    end if
    if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
    m.accountCard.setFocus(true)
    updateAccountFocusUI(true)
End Sub

Sub unfocusPanel()
    m.accountCard.setFocus(false)
    updateAccountFocusUI(false)
End Sub

Function getStoredAuthEmail() as String
    registry = CreateObject("roRegistrySection", "Auth")
    if registry.Exists("email")
        return registry.Read("email")
    end if
    return ""
End Function

Sub showAccountProfileStatus(message as String, isSuccess as Boolean)
    m.accountProfileStatusLabel.text = message
    m.accountProfileStatusLabel.visible = true
    if isSuccess
        m.accountProfileStatusLabel.color = "#6DD58C"
    else
        m.accountProfileStatusLabel.color = "#F2B8B5"
    end if
End Sub

Sub updateAccountFocusUI(isFocused as Boolean)
    atLimit = (ProfileManager_getAllProfiles().Count() >= ProfileManager_getMaxProfiles())

    if atLimit
        m.createProfileButtonBg.blendColor = "#1D2026"
        m.createProfileButtonText.color = "#8E9099"
    else
        m.createProfileButtonBg.blendColor = "#252932"
        m.createProfileButtonText.color = "#E2E2E9"
    end if

    m.screenSaverBorder.blendColor = "#353942"
    m.screenSaverBg.blendColor = "#1D2026"
    m.screenSaverValueLabel.color = "#E2E2E9"
    m.screenSaverChevronLabel.color = "#C4C6D0"

    m.logoutButtonBg.blendColor = "#3B2326"
    m.logoutButtonText.color = "#F2B8B5"

    for each target in m.accountFocusTargets
        if target.type = "delete"
            target.bg.blendColor = "#3B2326"
            target.icon.blendColor = "#F2B8B5"
        end if
    next

    if not isFocused or m.accountFocusTargets.Count() = 0 then return

    if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
    if m.accountFocusIndex >= m.accountFocusTargets.Count()
        m.accountFocusIndex = m.accountFocusTargets.Count() - 1
    end if

    activeTarget = m.accountFocusTargets[m.accountFocusIndex]
    if activeTarget.type = "delete"
        activeTarget.bg.blendColor = "#F2B8B5"
        activeTarget.icon.blendColor = "#601410"
    else if activeTarget.type = "create"
        if atLimit
            m.createProfileButtonBg.blendColor = "#353942"
            m.createProfileButtonText.color = "#E2E2E9"
        else
            m.createProfileButtonBg.blendColor = "#A8C7FA"
            m.createProfileButtonText.color = "#062E6F"
        end if
    else if activeTarget.type = "screensaver"
        m.screenSaverBorder.blendColor = "#A8C7FA"
        m.screenSaverBg.blendColor = "#A8C7FA"
        m.screenSaverValueLabel.color = "#062E6F"
        m.screenSaverChevronLabel.color = "#062E6F"
    else if activeTarget.type = "logout"
        m.logoutButtonBg.blendColor = "#F2B8B5"
        m.logoutButtonText.color = "#601410"
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if

    if m.dialogPane.getChildCount() > 0
        if key = "back"
            closeFallbackDialog()
            return true
        end if
        return false
    end if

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
    else if key = "right"
        if m.accountFocusIndex >= 0 and m.accountFocusIndex < m.accountFocusTargets.Count()
            if m.accountFocusTargets[m.accountFocusIndex].type = "screensaver"
                cycleScreenSaverTimeout()
                return true
            end if
        end if
    else if LCase(key) = "ok"
        handleAccountActionPressed()
        return true
    else if key = "left" or key = "back"
        updateAccountFocusUI(false)
        m.top.requestBackToSidebar = true
        return true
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
    else if target.type = "screensaver"
        cycleScreenSaverTimeout()
    else if target.type = "logout"
        m.top.logoutRequested = true
    end if
End Sub

Sub refreshScreenSaverLabel()
    m.currentScreenSaverTimeout = SettingsManager_getScreenSaverTimeout()
    m.screenSaverValueLabel.text = SettingsManager_getScreenSaverTimeoutLabel(m.currentScreenSaverTimeout)
End Sub

Sub cycleScreenSaverTimeout()
    options = SettingsManager_getScreenSaverTimeoutOptions()
    nextIndex = 0
    for i = 0 to options.Count() - 1
        if options[i] = m.currentScreenSaverTimeout
            nextIndex = (i + 1) mod options.Count()
            exit for
        end if
    next
    
    nextTimeout = SettingsManager_setScreenSaverTimeout(options[nextIndex], m.global)

    m.currentScreenSaverTimeout = nextTimeout
    m.screenSaverValueLabel.text = SettingsManager_getScreenSaverTimeoutLabel(nextTimeout)
End Sub

'=============================================================================
' Profile Management Dialogs
'=============================================================================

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

Sub closeFallbackDialog()
    while m.dialogPane.getChildCount() > 0
        dlg = m.dialogPane.getChild(0)
        dlg.unobserveField("buttonSelected")
        m.dialogPane.removeChild(dlg)
    end while
    m.pendingDeleteProfileId = ""
    restoreFocusAfterDialog()
End Sub

Sub restoreFocusAfterDialog()
    if m.dialogReturnAccountIndex < m.accountFocusTargets.Count()
        m.accountFocusIndex = m.dialogReturnAccountIndex
    else
        m.accountFocusIndex = m.accountFocusTargets.Count() - 1
    end if
    if m.accountFocusIndex < 0 then m.accountFocusIndex = 0
    m.accountCard.setFocus(true)
    updateAccountFocusUI(true)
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
                refreshAccount()
                showAccountProfileStatus("Profile """ + res.profile.name + """ created.", true)
            else
                showAccountProfileStatus(res.error, false)
            end if
        else if mode = "delete_profile"
            res = ProfileManager_deleteProfile(m.pendingDeleteProfileId)
            m.pendingDeleteProfileId = ""
            if res.success
                refreshAccount()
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
