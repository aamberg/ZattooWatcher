' =============================================================================
' SettingsManager.brs — Global app settings persistence (roRegistrySection)
' =============================================================================

function SettingsManager_getScreenSaverTimeoutOptions() as Object
    return [60, 300, 0]
end function

function SettingsManager_normalizeScreenSaverTimeout(rawValue as Dynamic) as Integer
    if type(rawValue) = "roInt" or type(rawValue) = "Integer" or type(rawValue) = "roInteger"
        if rawValue = 60 or rawValue = 300 or rawValue = 0
            return rawValue
        end if
    else if type(rawValue) = "roString" or type(rawValue) = "String"
        trimmed = rawValue.Trim()
        if trimmed = "60" then return 60
        if trimmed = "300" then return 300
        if trimmed = "0" then return 0
    end if
    return 60
end function

function SettingsManager_getScreenSaverTimeout() as Integer
    registry = CreateObject("roRegistrySection", "Settings")
    if registry.Exists("screenSaverTimeout")
        return SettingsManager_normalizeScreenSaverTimeout(registry.Read("screenSaverTimeout"))
    end if
    return 60
end function

function SettingsManager_setScreenSaverTimeout(timeoutSec as Integer, globalNode = invalid as Object) as Integer
    normalized = SettingsManager_normalizeScreenSaverTimeout(timeoutSec)
    registry = CreateObject("roRegistrySection", "Settings")
    registry.Write("screenSaverTimeout", StrI(normalized).Trim())
    registry.Flush()

    if globalNode <> invalid
        if not globalNode.hasField("screenSaverTimeout")
            globalNode.addField("screenSaverTimeout", "int", true)
        end if
        globalNode.screenSaverTimeout = normalized
    end if

    return normalized
end function

sub SettingsManager_syncGlobalSettings(globalNode as Object)
    if globalNode = invalid then return

    timeoutSec = SettingsManager_getScreenSaverTimeout()
    if not globalNode.hasField("screenSaverTimeout")
        globalNode.addField("screenSaverTimeout", "int", true)
    end if
    globalNode.screenSaverTimeout = timeoutSec

    if not globalNode.hasField("userActivityTick")
        globalNode.addField("userActivityTick", "boolean", true)
    end if
    globalNode.userActivityTick = false
end sub

sub SettingsManager_notifyUserActivity(globalNode as Object)
    if globalNode <> invalid and globalNode.hasField("userActivityTick")
        globalNode.userActivityTick = true
    end if
end sub

function SettingsManager_getScreenSaverTimeoutLabel(timeoutSec as Integer) as String
    normalized = SettingsManager_normalizeScreenSaverTimeout(timeoutSec)
    if normalized = 300
        return "5 Minutes"
    else if normalized = 0
        return "Off"
    end if
    return "1 Minute"
end function
