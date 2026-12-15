sub init()
    m.profileGrid = m.top.findNode("profileGrid")
    m.statusLabel = m.top.findNode("statusLabel")

    m.profiles = []
    m.pendingProfile = invalid
    m.hasAutoPrompted = false

    m.top.focusable = true
    m.top.observeField("focusedChild", "onFocusChanged")
    m.profileGrid.observeField("itemFocused", "onProfileItemFocused")
    m.profileGrid.observeField("itemSelected", "onProfileSelected")

    loadProfiles()
    m.profileGrid.setFocus(true)
end sub

sub loadProfiles()
    m.profiles = ProfileManager_getAllProfiles()
    activeProfile = ProfileManager_getActiveProfile()
    activeIndex = 0

    content = createObject("roSGNode", "ContentNode")
    for i = 0 to m.profiles.Count() - 1
        profile = m.profiles[i]
        node = content.createChild("ContentNode")
        node.title = profile.name
        node.hdPosterUrl = ProfileManager_getAvatarUri(profile.avatarId)
        node.addField("hasPin", "boolean", false)
        node.hasPin = (profile.pin <> invalid and profile.pin <> "")

        if activeProfile <> invalid and profile.id = activeProfile.id
            activeIndex = i
        end if
    next

    m.profileGrid.content = content
    if m.profiles.Count() > 0
        m.profileGrid.jumpToItem = activeIndex
    end if
end sub

sub onFocusChanged()
    if m.top.hasFocus()
        scene = m.top.getScene()
        if scene <> invalid and scene.dialog <> invalid then return
        m.profileGrid.setFocus(true)
    end if
end sub

sub onAutoPromptPinChanged()
    if m.top.autoPromptPin = true and not m.hasAutoPrompted
        m.hasAutoPrompted = true
        if m.profiles.Count() = 1
            onlyProfile = m.profiles[0]
            if onlyProfile.pin <> invalid and onlyProfile.pin <> ""
                promptPinForProfile(onlyProfile)
            end if
        end if
    end if
end sub

sub onProfileSelected()
    selectedIndex = m.profileGrid.itemSelected
    if selectedIndex = invalid or selectedIndex < 0 or selectedIndex >= m.profiles.Count() then return

    m.statusLabel.visible = false
    chosenProfile = m.profiles[selectedIndex]

    if chosenProfile.pin <> invalid and chosenProfile.pin <> ""
        promptPinForProfile(chosenProfile)
    else
        activateAndProceed(chosenProfile)
    end if
end sub

sub promptPinForProfile(profile as Object)
    m.pendingProfile = profile
    pinDialog = createObject("roSGNode", "StandardPinPadDialog")
    pinDialog.title = "Enter PIN for " + profile.name
    pinDialog.buttons = ["OK", "Cancel"]

    scene = m.top.getScene()
    if scene <> invalid
        pinDialog.observeField("buttonSelected", "onPinDialogButtonSelected")
        pinDialog.observeField("wasClosed", "onPinDialogClosed")
        scene.dialog = pinDialog
    end if
end sub

sub onPinDialogButtonSelected(event as Object)
    dialog = event.getRoSGNode()
    buttonIndex = dialog.buttonSelected

    dialog.unobserveField("buttonSelected")
    dialog.unobserveField("wasClosed")

    scene = m.top.getScene()
    if scene <> invalid and scene.dialog <> invalid and scene.dialog.isSameNode(dialog)
        dialog.close = true
        scene.dialog = invalid
    end if

    targetProfile = m.pendingProfile
    m.pendingProfile = invalid

    if buttonIndex = 0 and targetProfile <> invalid
        enteredPin = dialog.pin.Trim()
        if enteredPin = targetProfile.pin
            activateAndProceed(targetProfile)
            return
        else
            m.statusLabel.text = "Wrong PIN for " + targetProfile.name + ". Please try again."
            m.statusLabel.visible = true
        end if
    end if

    m.profileGrid.setFocus(true)
end sub

sub onPinDialogClosed(event as Object)
    dialog = event.getRoSGNode()
    if dialog <> invalid
        dialog.unobserveField("buttonSelected")
        dialog.unobserveField("wasClosed")
    end if
    m.pendingProfile = invalid
    m.profileGrid.setFocus(true)
end sub

sub activateAndProceed(profile as Object)
    ProfileManager_setActiveProfile(profile.id)
    m.top.navigationRequest = "WelcomeScreen"
end sub

sub onProfileItemFocused()
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if
    if key = "back"
        m.top.navigationRequest = "pop"
        return true
    end if
    return false
end function
