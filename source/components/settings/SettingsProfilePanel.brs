Sub init()
    m.profileCard = m.top.findNode("profileCard")
    m.profileAvatarPoster = m.top.findNode("profileAvatarPoster")
    m.profileEditBadgeBorder = m.top.findNode("profileEditBadgeBorder")
    m.profileEditBadgeBg = m.top.findNode("profileEditBadgeBg")
    m.profileEditIcon = m.top.findNode("profileEditIcon")
    m.profileNameBorder = m.top.findNode("profileNameBorder")
    m.profileNameText = m.top.findNode("profileNameText")
    m.profilePinStatusDot = m.top.findNode("profilePinStatusDot")
    m.profilePinStatusLabel = m.top.findNode("profilePinStatusLabel")
    m.profileSetPinBg = m.top.findNode("profileSetPinBg")
    m.profileSetPinText = m.top.findNode("profileSetPinText")
    m.profileRemovePinButton = m.top.findNode("profileRemovePinButton")
    m.profileRemovePinBg = m.top.findNode("profileRemovePinBg")
    m.profileRemovePinText = m.top.findNode("profileRemovePinText")
    m.profileStatusLabel = m.top.findNode("profileStatusLabel")
    m.avatarPickerOverlay = m.top.findNode("AvatarPickerOverlay")
    m.avatarGridContainer = m.top.findNode("avatarGridContainer")
    m.dialogPane = m.top.findNode("dialogPane")

    m.profileFocusIndex = 0
    m.dialogReturnProfileIndex = 0
    m.pendingPin = ""
    m.activeInputMode = ""
    m.isAvatarPickerOpen = false
    m.avatarOptions = ProfileManager_getAvatarOptions()
    m.avatarPickerIndex = 0
    m.avatarCellBorders = []
    m.avatarCellBgs = []

    buildAvatarPickerGrid()
    refreshProfile()
    updateProfileFocusUI(false)
End Sub

Sub refreshProfile()
    activeProfile = ProfileManager_syncGlobalActiveProfile(m.global)
    m.profileAvatarPoster.uri = ProfileManager_getAvatarUri(activeProfile.avatarId)
    m.profileNameText.text = activeProfile.name

    hasPin = (activeProfile.pin <> invalid and activeProfile.pin <> "")
    if hasPin
        m.profilePinStatusDot.blendColor = "#6DD58C"
        m.profilePinStatusLabel.text = "PIN: Protected (4-digit PIN set)"
        m.profileSetPinText.text = "Change PIN"
        m.profileRemovePinButton.visible = true
    else
        m.profilePinStatusDot.blendColor = "#8E9099"
        m.profilePinStatusLabel.text = "PIN: Not set"
        m.profileSetPinText.text = "Set PIN"
        m.profileRemovePinButton.visible = false
    end if

    maxIndex = maxProfileFocusIndex()
    if m.profileFocusIndex > maxIndex
        m.profileFocusIndex = maxIndex
    end if
End Sub

Sub focusPanel()
    if m.isAvatarPickerOpen
        m.avatarPickerOverlay.setFocus(true)
        updateAvatarPickerFocusUI()
        return
    end if
    m.profileCard.setFocus(true)
    updateProfileFocusUI(true)
End Sub

Sub unfocusPanel()
    m.profileCard.setFocus(false)
    updateProfileFocusUI(false)
End Sub

Function maxProfileFocusIndex() as Integer
    if m.profileRemovePinButton.visible = true
        return 3
    end if
    return 2
End Function

Sub updateProfileFocusUI(isFocused as Boolean)
    m.profileEditBadgeBorder.blendColor = "#353942"
    m.profileEditBadgeBg.blendColor = "#252932"
    m.profileEditIcon.blendColor = "#E2E2E9"
    m.profileNameBorder.blendColor = "#353942"
    m.profileSetPinBg.blendColor = "#252932"
    m.profileSetPinText.color = "#E2E2E9"
    m.profileRemovePinBg.blendColor = "#3B2326"
    m.profileRemovePinText.color = "#F2B8B5"

    if not isFocused then return

    maxIndex = maxProfileFocusIndex()
    if m.profileFocusIndex > maxIndex
        m.profileFocusIndex = maxIndex
    end if

    if m.profileFocusIndex = 0
        m.profileEditBadgeBorder.blendColor = "#A8C7FA"
        m.profileEditBadgeBg.blendColor = "#A8C7FA"
        m.profileEditIcon.blendColor = "#062E6F"
    else if m.profileFocusIndex = 1
        m.profileNameBorder.blendColor = "#A8C7FA"
    else if m.profileFocusIndex = 2
        m.profileSetPinBg.blendColor = "#A8C7FA"
        m.profileSetPinText.color = "#062E6F"
    else if m.profileFocusIndex = 3
        m.profileRemovePinBg.blendColor = "#F2B8B5"
        m.profileRemovePinText.color = "#601410"
    end if
End Sub

Sub showProfileStatus(message as String, isSuccess as Boolean)
    m.profileStatusLabel.text = message
    m.profileStatusLabel.visible = true
    if isSuccess
        m.profileStatusLabel.color = "#6DD58C"
    else
        m.profileStatusLabel.color = "#F2B8B5"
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

    if m.isAvatarPickerOpen
        return handleAvatarPickerKey(key)
    end if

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
        updateProfileFocusUI(false)
        m.top.requestBackToSidebar = true
        return true
    end if

    return false
End Function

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

'=============================================================================
' Avatar Picker Overlay
'=============================================================================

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

        bg = createObject("roSGNode", "Poster")
        bg.width = cellSize
        bg.height = cellSize
        bg.uri = "pkg:/images/m3/m3_row_16.9.png"
        bg.blendColor = "#1D2026"
        cell.appendChild(bg)

        border = createObject("roSGNode", "Poster")
        border.width = cellSize
        border.height = cellSize
        border.uri = "pkg:/images/m3/m3_row_16_outline.9.png"
        border.blendColor = "#353942"
        cell.appendChild(border)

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
    m.profileFocusIndex = 0
    m.profileCard.setFocus(true)
    updateProfileFocusUI(true)
End Sub

Sub updateAvatarPickerFocusUI()
    for i = 0 to m.avatarCellBorders.Count() - 1
        if i = m.avatarPickerIndex
            m.avatarCellBorders[i].blendColor = "#A8C7FA"
            m.avatarCellBgs[i].blendColor = "#284777"
        else
            m.avatarCellBorders[i].blendColor = "#353942"
            m.avatarCellBgs[i].blendColor = "#1D2026"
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
            refreshProfile()
            m.top.profileUpdated = true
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

'=============================================================================
' Profile Dialogs (Name & PIN)
'=============================================================================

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

Sub showSceneDialog(dialog as Object, mode as String)
    m.activeInputMode = mode
    m.dialogReturnProfileIndex = m.profileFocusIndex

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
    restoreFocusAfterDialog()
End Sub

Sub closeFallbackDialog()
    while m.dialogPane.getChildCount() > 0
        dlg = m.dialogPane.getChild(0)
        dlg.unobserveField("buttonSelected")
        m.dialogPane.removeChild(dlg)
    end while
    m.pendingPin = ""
    restoreFocusAfterDialog()
End Sub

Sub restoreFocusAfterDialog()
    maxIndex = maxProfileFocusIndex()
    if m.dialogReturnProfileIndex <= maxIndex
        m.profileFocusIndex = m.dialogReturnProfileIndex
    else
        m.profileFocusIndex = maxIndex
    end if
    m.profileCard.setFocus(true)
    updateProfileFocusUI(true)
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
        if mode = "profile_name"
            trimmedName = dialog.text.Trim()
            if trimmedName <> ""
                ProfileManager_updateActiveProfile({ name: trimmedName })
                refreshProfile()
                m.top.profileUpdated = true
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
                refreshProfile()
                m.top.profileUpdated = true
                showProfileStatus("PIN saved.", true)
            else
                m.pendingPin = ""
                showProfileStatus("PINs did not match. Please try again.", false)
            end if
        else if mode = "remove_pin"
            ProfileManager_updateActiveProfile({ pin: "" })
            refreshProfile()
            m.top.profileUpdated = true
            showProfileStatus("PIN removed.", true)
        end if
    else
        m.pendingPin = ""
    end if

    restoreFocusAfterDialog()
End Sub
