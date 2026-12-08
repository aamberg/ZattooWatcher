Sub init()
    m.LoginStatusCircle = m.top.findNode("LoginStatusCircle")
    m.LoginStatusLabel = m.top.findNode("LoginStatusLabel")
    m.sidebarMenu = m.top.findNode("sidebarMenu")
    m.timeLabel = m.top.findNode("timeLabel")
    m.dateLabel = m.top.findNode("dateLabel")
    m.ClockTimer = m.top.findNode("ClockTimer")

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

    m.global.loggedIn = result.success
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
            handled = true
        end if
    end if
    return handled
end function

sub onMenuItemSelected()
    selectedIndex = m.sidebarMenu.itemSelected
    
    print "Selected menu index: "; selectedIndex

    if selectedIndex = 0
        m.top.navigationRequest = "HomeScreen"
    else if selectedIndex = 1
        ' @TODO add EPG Screen
        'm.global.navigateToScene("EPGScene")
    else if selectedIndex = 2
        m.top.navigationRequest = "SettingsScreen"
    end if
end sub

Function updateClock() As Void
    currentTime = CreateObject("roDateTime")
    currentTime.ToLocalTime()
    hours = currentTime.getHours().ToStr()
    minutes = currentTime.getMinutes().ToStr()

    if hours.Len() < 2 then hours = "0" + hours
    if minutes.Len() < 2 then minutes = "0" + minutes

    m.timeLabel.text = hours + ":" + minutes
End Function

Function updateLoginStatus() As Void
    if m.global.loggedIn = true
        m.LoginStatusCircle.color = "#00FF00"
        m.LoginStatusLabel.text = "Logged in"
    else
        m.LoginStatusCircle.color = "#FF0000"
        m.LoginStatusLabel.text = "Not logged in"
    end if
End Function
