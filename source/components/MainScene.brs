sub init()
    M3_ApplyDialogPalette(m.top)
    m.screenContainer = m.top.findNode("screenContainer")
    m.screenSaverOverlay = m.top.findNode("screenSaverOverlay")
    m.inactivityTimer = m.top.findNode("inactivityTimer")
    m.screenStack = []
    m.isScreenSaverActive = false
    m.screenSaverPreviousFocus = invalid

    m.inactivityTimer.observeField("fire", "onInactivityTimerFired")
    m.screenSaverOverlay.observeField("wakeRequested", "onScreenSaverWakeRequested")
    m.global.observeField("screenSaverTimeout", "onScreenSaverTimeoutChanged")
    m.global.observeField("userActivityTick", "onUserActivity")

    profiles = ProfileManager_getAllProfiles()
    if profiles.Count() > 1
        showScreen("SelectProfileScreen")
    else if profiles.Count() = 1 and profiles[0].pin <> invalid and profiles[0].pin <> ""
        selectScreen = showScreen("SelectProfileScreen")
        if selectScreen <> invalid
            selectScreen.autoPromptPin = true
        end if
    else
        showScreen("WelcomeScreen")
    end if

    resetInactivityTimer()
end sub

function showScreen(screenName as String) as Object
    if m.screenStack.count() > 0
        currentScreen = m.screenStack.peek()
        m.screenContainer.removeChild(currentScreen)
        currentScreen.setFocus(false)
    end if

    newScreen = createObject("roSGNode", screenName)
    
    newScreen.observeField("navigationRequest", "onChildNavigationRequested")

    m.screenContainer.appendChild(newScreen)
    newScreen.setFocus(true)
    m.screenStack.push(newScreen)
    resetInactivityTimer()
    return newScreen
end function

function resetToScreen(screenName as String) as Object
    while m.screenStack.count() > 0
        screen = m.screenStack.pop()
        screen.unobserveField("navigationRequest")
        screen.setFocus(false)
        m.screenContainer.removeChild(screen)
    end while

    return showScreen(screenName)
end function

sub onChildNavigationRequested(event as Object)
    targetScreen = event.getData()
    sourceScreen = event.getRoSGNode()
    if targetScreen = "pop"
        popScreen()
    else if targetScreen = "switchProfile"
        resetToScreen("SelectProfileScreen")
    else if targetScreen = "WelcomeScreen" and sourceScreen <> invalid and sourceScreen.subtype() = "SelectProfileScreen"
        resetToScreen("WelcomeScreen")
    else if targetScreen <> ""
        showScreen(targetScreen)
    end if
end sub

sub popScreen()
    if m.screenStack.count() > 1
        oldScreen = m.screenStack.pop()
        oldScreen.unobserveField("navigationRequest")
        oldScreen.setFocus(false)
        m.screenContainer.removeChild(oldScreen)
        
        previousScreen = m.screenStack.peek()
        m.screenContainer.appendChild(previousScreen) 
        previousScreen.setFocus(true)
    end if
    resetInactivityTimer()
end sub

function isScreenSaverAllowedForCurrentScreen() as Boolean
    if m.screenStack.count() = 0 then return true
    activeScreen = m.screenStack.peek()
    if activeScreen <> invalid and activeScreen.subtype() = "VideoScreen"
        return false
    end if
    return true
end function

function getConfiguredScreenSaverTimeout() as Integer
    if m.global <> invalid and m.global.hasField("screenSaverTimeout")
        return m.global.screenSaverTimeout
    end if
    return SettingsManager_getScreenSaverTimeout()
end function

sub resetInactivityTimer()
    if m.inactivityTimer = invalid then return
    m.inactivityTimer.control = "stop"
    if m.isScreenSaverActive then return
    if not isScreenSaverAllowedForCurrentScreen() then return

    timeoutSec = getConfiguredScreenSaverTimeout()
    if timeoutSec <= 0 then return

    m.inactivityTimer.duration = timeoutSec
    m.inactivityTimer.control = "start"
end sub

sub onScreenSaverTimeoutChanged()
    resetInactivityTimer()
end sub

sub onUserActivity()
    resetInactivityTimer()
end sub

function findDeepestFocusedNode() as Object
    curr = m.top
    while curr <> invalid and curr.focusedChild <> invalid and not curr.isSameNode(curr.focusedChild)
        curr = curr.focusedChild
    end while
    if curr <> invalid and not curr.isSameNode(m.top)
        return curr
    end if
    return invalid
end function

sub onInactivityTimerFired()
    if m.isScreenSaverActive then return
    if not isScreenSaverAllowedForCurrentScreen() then return
    if getConfiguredScreenSaverTimeout() <= 0 then return

    m.isScreenSaverActive = true
    m.screenSaverPreviousFocus = findDeepestFocusedNode()

    if m.screenStack.count() > 0
        activeScreen = m.screenStack.peek()
        if activeScreen <> invalid and activeScreen.subtype() = "EpgScreen"
            activeScreen.callFunc("pausePreviewForScreenSaver")
        end if
    end if

    m.screenSaverOverlay.callFunc("activate")
end sub

sub onScreenSaverWakeRequested()
    if not m.isScreenSaverActive then return

    m.isScreenSaverActive = false
    m.screenSaverOverlay.callFunc("deactivate")

    restored = false
    if m.screenSaverPreviousFocus <> invalid and m.screenSaverPreviousFocus.getScene() <> invalid
        m.screenSaverPreviousFocus.setFocus(true)
        restored = true
    end if
    m.screenSaverPreviousFocus = invalid

    if m.screenStack.count() > 0
        activeScreen = m.screenStack.peek()
        if not restored and activeScreen <> invalid
            activeScreen.setFocus(true)
        end if
        if activeScreen <> invalid and activeScreen.subtype() = "EpgScreen"
            activeScreen.callFunc("resumePreviewFromScreenSaver")
        end if
    end if

    resetInactivityTimer()
end sub

' Global remote control back button handling
function onKeyEvent(key as String, press as Boolean) as Boolean
    if m.isScreenSaverActive then return true

    handled = false
    if press
        resetInactivityTimer()
        if key = "back"
            if m.screenStack.count() > 1
                popScreen()
                handled = true
            else
                ' If on the root screen, allow Roku to exit the app
                handled = false 
            end if
        end if
    end if
    return handled
end function