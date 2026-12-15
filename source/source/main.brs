sub Main()
    screen = CreateObject("roSGScreen")
    m.port = CreateObject("roMessagePort")
    screen.setMessagePort(m.port)

    m.global = screen.getGlobalNode()
    m.global.addField("Model", "int", true)
    m.global.Model = 0
    m.global.addField("Options", "int", true)
    m.global.Options = 2
    m.global.addField("loggedIn", "boolean", true)
    m.global.loggedIn = false
    m.global.addField("useMocks", "boolean", true)
    m.global.useMocks = false
    m.global.addField("selectedChannelId", "string", true)
    m.global.selectedChannelId = ""
    m.global.addField("epgHandoffVideo", "node", false)
    m.global.epgHandoffVideo = invalid
    m.global.addField("selectedRecording", "assocarray", true)
    m.global.selectedRecording = invalid
    ProfileManager_syncGlobalActiveProfile(m.global)
    SettingsManager_syncGlobalSettings(m.global)

    dev = createObject("roDeviceInfo")
    model = (Left(dev.GetModel(),1)).toInt()
    if model < 4
        m.global.Model = 1
    end if

    scene = screen.CreateScene("MainScene")
    screen.show()

    while(true)
       msg = wait(0, m.port)
	   msgType = type(msg)
       if msgType = "roSGScreenEvent"
            if msg.isScreenClosed() then return
       end if
    end while
end sub
