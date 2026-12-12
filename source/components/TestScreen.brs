sub init()
    m.Video = m.top.findNode("Video")
    m.ErrorBanner = m.top.findNode("ErrorBanner")
    m.ErrorLabel = m.top.findNode("ErrorLabel")
    m.ErrorTimer = m.top.findNode("ErrorTimer")

    m.ErrorTimer.observeField("fire", "hideError")
    m.Video.observeField("state", "onVideoStateChanged")

    playMockWidevine()
end sub

sub playMockWidevine()
    rawJson = ReadAsciiFile("pkg:/mocks/widevine.json")
    if rawJson = invalid or rawJson = ""
        print "> TestScreen: failed to read pkg:/mocks/widevine.json"
        showError("Failed to read pkg:/mocks/widevine.json")
        return
    end if

    parsed = ParseJson(rawJson)
    if parsed = invalid or parsed.Data = invalid or parsed.Data.stream = invalid or parsed.Data.stream.watch_urls = invalid
        print "> TestScreen: invalid JSON structure in widevine.json"
        showError("Invalid JSON structure in widevine.json")
        return
    end if

    targetEntry = invalid
    for each entry in parsed.Data.stream.watch_urls
        if entry <> invalid and entry.maxrate <> invalid and entry.maxrate = 5001
            targetEntry = entry
            exit for
        end if
    next

    if targetEntry = invalid
        print "> TestScreen: no watch_urls entry found with maxrate = 5001"
        showError("No stream found with maxrate 5001 in widevine.json")
        return
    end if

    streamUrl = targetEntry.url
    licenseUrl = targetEntry.license_url
    if streamUrl = invalid or streamUrl = "" or licenseUrl = invalid or licenseUrl = ""
        print "> TestScreen: missing url or license_url in maxrate 5001 entry"
        showError("Missing url or license_url for maxrate 5001")
        return
    end if

    print "> TestScreen: starting Widevine DASH playback"
    print "> TestScreen: url = "; streamUrl
    print "> TestScreen: licenseServerURL = "; licenseUrl

    content = createObject("roSGNode", "ContentNode")
    content.url = streamUrl
    content.streamFormat = "dash"
    content.drmParams = {
        keySystem: "Widevine",
        licenseServerURL: licenseUrl + "||a{SSM}|"
    }

    m.Video.content = content
    m.Video.setFocus(true)
    m.Video.control = "play"
end sub

sub onVideoStateChanged()
    state = m.Video.state
    print "> TestScreen: video state = "; state
    if state = "error"
        errCode = m.Video.errorCode
        errMsg = m.Video.errorMsg
        errStr = m.Video.errorStr
        print "> TestScreen: playback error code="; errCode; " msg="; errMsg; " str="; errStr
        detail = "Playback error (" + errCode.toStr() + ")"
        if errMsg <> invalid and errMsg <> ""
            detail = detail + ": " + errMsg
        else if errStr <> invalid and errStr <> ""
            detail = detail + ": " + errStr
        end if
        showError(detail)
    end if
end sub

sub showError(message as String)
    m.ErrorLabel.text = message
    m.ErrorBanner.visible = true
    m.ErrorTimer.control = "stop"
    m.ErrorTimer.control = "start"
end sub

sub hideError()
    m.ErrorBanner.visible = false
    m.ErrorLabel.text = ""
    m.ErrorTimer.control = "stop"
end sub
