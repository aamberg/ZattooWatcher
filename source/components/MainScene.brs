sub init()
    m.screenContainer = m.top.findNode("screenContainer")
    m.screenStack = []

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
        oldScreen.setFocus(false)
        m.screenContainer.removeChild(oldScreen)
        
        previousScreen = m.screenStack.peek()
        m.screenContainer.appendChild(previousScreen) 
        previousScreen.setFocus(true)
        print "> Screen popped. Current stack size: "; m.screenStack.count()
    end if
end sub

' Global remote control back button handling
function onKeyEvent(key as String, press as Boolean) as Boolean
    handled = false
    if press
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