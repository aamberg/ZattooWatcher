sub init()
    m.driftGroup = m.top.findNode("driftGroup")
    m.clockLabel = m.top.findNode("clockLabel")
    m.driftAnimation = m.top.findNode("driftAnimation")
    m.driftInterpolator = m.top.findNode("driftInterpolator")
    m.clockTimer = m.top.findNode("clockTimer")
    m.driftTimer = m.top.findNode("driftTimer")

    m.minX = 120
    m.maxX = 1440
    m.minY = 100
    m.maxY = 740

    m.clockTimer.observeField("fire", "onClockTimerFired")
    m.driftTimer.observeField("fire", "onDriftTimerFired")
    updateClock()
end sub

sub activate()
    updateClock()
    startPos = pickRandomPosition(invalid)
    m.driftAnimation.control = "stop"
    m.driftGroup.translation = startPos

    m.top.visible = true
    m.top.setFocus(true)
    m.clockTimer.control = "start"
    m.driftTimer.control = "start"
end sub

sub deactivate()
    m.clockTimer.control = "stop"
    m.driftTimer.control = "stop"
    m.driftAnimation.control = "stop"
    m.top.visible = false
end sub

sub onClockTimerFired()
    updateClock()
end sub

sub onDriftTimerFired()
    currentPos = m.driftGroup.translation
    nextPos = pickRandomPosition(currentPos)

    m.driftAnimation.control = "stop"
    m.driftInterpolator.keyValue = [currentPos, nextPos]
    m.driftAnimation.control = "start"
end sub

function pickRandomPosition(currentPos as Dynamic) as Object
    spanX = m.maxX - m.minX
    spanY = m.maxY - m.minY

    for attempt = 0 to 5
        x = m.minX + Int(Rnd(spanX + 1)) - 1
        y = m.minY + Int(Rnd(spanY + 1)) - 1
        if currentPos = invalid
            return [x, y]
        end if
        dx = Abs(x - currentPos[0])
        dy = Abs(y - currentPos[1])
        if dx >= 180 or dy >= 140
            return [x, y]
        end if
    end for

    return [m.minX + Int(Rnd(spanX + 1)) - 1, m.minY + Int(Rnd(spanY + 1)) - 1]
end function

sub updateClock()
    currentTime = CreateObject("roDateTime")
    currentTime.ToLocalTime()
    hours = StrI(currentTime.getHours()).Trim()
    minutes = StrI(currentTime.getMinutes()).Trim()

    if hours.Len() < 2 then hours = "0" + hours
    if minutes.Len() < 2 then minutes = "0" + minutes

    m.clockLabel.text = hours + ":" + minutes
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not m.top.visible then return false
    if press and key <> ""
        m.top.wakeRequested = true
    end if
    return true
end function
