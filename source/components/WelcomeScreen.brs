Sub init()
    m.LoginStatusCircle = m.top.findNode("LoginStatusCircle")
    m.LoginStatusLabel = m.top.findNode("LoginStatusLabel")
    m.sidebarMenu = m.top.findNode("sidebarMenu")
    m.timeLabel = m.top.findNode("timeLabel")
    m.dateLabel = m.top.findNode("dateLabel")
    m.ClockTimer = m.top.findNode("ClockTimer")
    
    m.timeLabel.drawingStyles = {
        "default": {
            "fontSize":124
            "color": "#36322E"
        }
    }

    m.ClockTimer.observeField("fire", "updateClock")
    m.ClockTimer.control = "start"

    setupSidebar()
    
    m.sidebarMenu.setFocus(true)
    m.sidebarMenu.observeField("itemSelected", "onMenuItemSelected")
    m.top.observeField("focusedChild", "onFocusChanged")

    login()
    updateLoginStatus()
End Sub

sub onFocusChanged()
    if m.top.hasFocus()
        m.sidebarMenu.setFocus(true)
        updateLoginStatus()
    end if
end sub

sub login()
    httpManager = createObject("roSGNode", "HttpManager")
    result = httpManager.callFunc("performAuthLogin")
end sub

sub setupSidebar()
    content = createObject("roSGNode", "ContentNode")
    
    item1 = content.createChild("ContentNode")
    item1.title = "LIVE-TV"
    item1.hdPosterUrl = "pkg:/images/icon_livetv.jpg"

    item2 = content.createChild("ContentNode")
    item2.title = "EPG"
    item2.hdPosterUrl = "pkg:/images/icon_epg.jpg"

    item3 = content.createChild("ContentNode")
    item3.title = "SETTINGS"
    item3.hdPosterUrl = "pkg:/images/icon_settings.jpg"

    m.sidebarMenu.content = content
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    handled = false
    if press
        if key = "back"
            ' Handle back navigation logic here
            handled = true
        end if
    end if
    return handled
end function

sub onMenuItemSelected()
    selectedIndex = m.sidebarMenu.itemSelected
    
    print "Selected menu index: "; selectedIndex
    
    ' Handle navigation based on selection (0: LIVE-TV, 1: EPG, 2: SETTINGS)
    if selectedIndex = 0
        ' Navigate to Live TV scene
        m.top.navigationRequest = "HomeScreen"
    else if selectedIndex = 1
        ' Navigate to EPG scene
        'm.global.navigateToScene("EPGScene")
    else if selectedIndex = 2
        ' Navigate to Settings scene
        m.top.navigationRequest = "SettingsScreen"
    end if

end sub

Function updateClock() As Void
    currentTime = CreateObject("roDateTime")
    hours = currentTime.getHours().ToStr()
    minutes = currentTime.getMinutes().ToStr()

    ' Pad with leading zeros for 24h format HH:MM
    if hours.Len() < 2 then hours = "0" + hours
    if minutes.Len() < 2 then minutes = "0" + minutes

    m.timeLabel.text = hours + ":" + minutes
    'm.dateLabel.text = currentTime.GetDateString("short-month")
End Function

Function updateLoginStatus() As Void
    loggedIn = checkSessionValidity()
    
    m.global.loggedIn = loggedIn
    
    if loggedIn = true
        m.LoginStatusCircle.color = "#00FF00"
        m.LoginStatusLabel.text = "Logged in"
    else
        m.LoginStatusCircle.color = "#FF0000"
        m.LoginStatusLabel.text = "Not logged in"
    end if
End Function

' @TODO move later to a separate zattoo session manager component, this is just a temporary implementation for testing
Function checkSessionValidity() As Boolean
    print "> WelcomeScreen: checking session validity..."
    
    sessionRegistry = CreateObject("roRegistrySection", "Session")
    hasToken = false
    hasPowerGuideHash = false
    
    if sessionRegistry.Exists("deviceToken") then
        token = sessionRegistry.Read("deviceToken")
        hasToken = (token <> "" and token <> invalid)
    end if
    
    if sessionRegistry.Exists("powerGuideHash") then
        powerGuideHash = sessionRegistry.Read("powerGuideHash")
        hasPowerGuideHash = (powerGuideHash <> "" and powerGuideHash <> invalid)
    end if
    
    print "> WelcomeScreen: Session - token present: " + hasToken.ToStr() + ", powerGuideHash present: " + hasPowerGuideHash.ToStr()
    
    cookiesRegistry = CreateObject("roRegistrySection", "Cookies")
    cookieCount = 0
    cookieKeys = cookiesRegistry.GetKeyList()
    if cookieKeys <> invalid then
        cookieCount = cookieKeys.Count()
    end if
    
    print "> WelcomeScreen: Cookies registry - entries: " + str(cookieCount)
    
    isValid = hasToken and hasPowerGuideHash and cookieCount > 0
    
    print "> WelcomeScreen: session validity check result: " + isValid.ToStr()
    
    return isValid
End Function
