'=============================================================================
' Zattoo API Endpoints & Authentication Flow
'=============================================================================

function getToken() as Object
  url = "https://www.zattoo.com/token.json"
  
  result = makeRequestWithRetry(url, "GET", invalid, invalid)
  
  if result.success then
    jsonResponse = ParseJson(result.content)
    
    if type(jsonResponse) = "roAssociativeArray" and type(jsonResponse.session_token) = "String" then
      m.token = jsonResponse.session_token
      saveSession()

      print "> HttpManager: token fetched successfully"
      return { success: true, token: m.token }
    else
      return { success: false, error: "Invalid token response", code: result.code }
    end if
    
  else
    return result
  end if
end function

function createSession() as Object
  url = "https://zattoo.com/zapi/v3/session/hello"
  uuid = generateUUIDv4()
  
  print "> HttpManager: create hello session with UUID: " + uuid
  print "> HttpManager: using token: " + m.token

  m.cookies["uuid"] = uuid
  m.cookies["domain"] = "https://www.zattoo.com"

  ' todo: set lang in settings
  body = "client_app_token=" + m.transfer.Escape(m.token) + "&app_version=" + m.transfer.Escape(m.appVersion) + "&format=json&lang=de&uuid=" + m.transfer.Escape(uuid)
  
  result = makeRequestWithRetry(url, "POST", body, invalid)
  
  if result.success then
    jsonResponse = ParseJson(result.content)
    
    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.active = true then
      print "> HttpManager: hello successfully"
      return { success: true, data: jsonResponse }
    else
      return { success: false, error: "Invalid createSession response", code: result.code }
    end if

  else
    return result
  end if
end function

function loginAccount(email as String, password as String) as Object
  url = "https://zattoo.com/zapi/v3/account/login"

  body = "login=" + m.transfer.Escape(email) + "&password=" + m.transfer.Escape(password) + "&remember=true&format=json"
  
  result = makeRequestWithRetry(url, "POST", body, invalid)
  
  if result.success and result.code >= 200 and result.code < 300 then
    jsonResponse = ParseJson(result.content)
    print "> HttpManager: login result: " + result.content
    
    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.active = true then
      m.powerGuideHash = jsonResponse.power_guide_hash
      m.accountIsActive = jsonResponse.active
      m.logoBaseUrl = jsonResponse.assets.logo_base_url or "https://images.zattic.com/logos"
      m.imageBaseUrl = jsonResponse.assets.image_base_url or "https://images.zattic.com/cms"
      
      print "> HttpManager: login successful"
        
      return { success: true, loggedIn: true, data: jsonResponse }
    else
      return { success: false, error: "Invalid login response", code: result.code }
    end if
    
  else
    return { success: false, error: "Invalid login response", code: result.code }
  end if
end function

function performAuthLogin() as Object
  registryAuth = CreateObject("roRegistrySection", "Auth")
  if not registryAuth.Exists("email") or not registryAuth.Exists("password") then
    return { success: false, error: "No stored credentials found" }
  end if
  
  email = registryAuth.Read("email")
  password = registryAuth.Read("password")

  result = performLogin(email, password)

  if result.success then
    saveSession()
    saveCookies()
  end if

  return result
end function

function performLogin(email as String, password as String) as Object
  print "> HttpManager: starting multi-step login flow"
  
  print "> HttpManager: step 1 - getting token"
  tokenResult = getToken()
  
  if not tokenResult.success then
    print "> HttpManager: failed to get token - " + tokenResult.error
    return { success: false, error: "Failed to get authentication token", detail: tokenResult }
  end if
  
  print "> HttpManager: step 2 - creating session"
  sessionResult = createSession()
  
  if not sessionResult.success then
    print "> HttpManager: failed to create session - " + sessionResult.error
    return { success: false, error: "Failed to create session", detail: sessionResult }
  end if
  
  print "> HttpManager: step 3 - logging in"
  loginResult = loginAccount(email, password)
  
  if not loginResult.success then
    print "> HttpManager: failed to login - " + loginResult.error
    return { success: false, error: "Login failed", detail: loginResult }
  end if
  
  print "> HttpManager: multi-step login flow completed successfully"
  return { success: true, loggedIn: true, data: loginResult.data }
end function

function getChannelList() as Object
  url = "https://zattoo.com/zapi/v2/cached/channels/" + m.powerGuideHash + "?details=False"
  result = makeRequestWithRetry(url, "GET", invalid, invalid)
  
  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> HttpManager: channel list fetched successfully"

      return { success: true, channels: jsonResponse.channel_groups }
    else
      return { success: false, error: "Invalid channel list response", code: result.code }
    end if

    
  else
    return result
  end if
end function

function resolveStreamUrl(channelId as String) as Object
  url = "https://zattoo.com/zapi/watch"
  
  ' hls7 currently set as default. (maybe only hls7 is supported on roku?)
  body = "https_watch_urls=true&stream_type=hls7&cid=" + m.transfer.Escape(channelId)
  
  result = makeRequestWithRetry(url, "POST", body, invalid)
  
  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> HttpManager: channel urls resolved successfully"

      streamObj = jsonResponse.stream
      watchUrls = invalid
      streamUrl = ""

      if type(streamObj) = "roAssociativeArray" then
        watchUrls = streamObj.watch_urls
        if streamObj.url <> invalid then streamUrl = streamObj.url
      else
        watchUrls = jsonResponse.watch_urls
        if jsonResponse.url <> invalid then streamUrl = jsonResponse.url
      end if

      return { success: true, url: streamUrl, watchUrls: watchUrls }
    else
      return { success: false, error: "Invalid channel urls response", code: result.code }
    end if
  else
    return result
  end if
end function

' mocks are not included in github repo, but this function can be used to load a mock channel list for testing purposes
function getChannelListMock() as Object
  localFileBrowser = CreateObject("roFileSystem")
  
  if localFileBrowser.Exists("pkg://mocks/getChannelList.json") then
    text = ReadAsciiFile("pkg://mocks/getChannelList.json")
    jsonResponse = ParseJson(text)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> HttpManager: channel list fetched successfully"

      return { success: true, channels: jsonResponse.channel_groups }
    else
      return { success: false, error: "Invalid channel list response", code: 1 }
    end if

  else
    return { success: false, error: "File not found", code: 2 }
  end if
end function

function getEpgData(startTs as Integer, endTs as Integer) as Object
  if m.powerGuideHash = invalid or m.powerGuideHash = "" then
    return { success: false, error: "Missing powerGuideHash", code: 0 }
  end if

  url = "https://zattoo.com/zapi/v3/cached/" + m.powerGuideHash + "/guide?start=" + startTs.ToStr() + "&end=" + endTs.ToStr()
  result = makeRequestWithRetry(url, "GET", invalid, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true and type(jsonResponse.channels) = "roAssociativeArray" then
      print "> HttpManager: EPG data fetched successfully"
      return { success: true, channels: jsonResponse.channels }
    else
      return { success: false, error: "Invalid EPG data response", code: result.code }
    end if
  else
    return result
  end if
end function

function getEpgDataMock() as Object
  localFileBrowser = CreateObject("roFileSystem")

  if localFileBrowser.Exists("pkg://mocks/getEpgData.json") then
    text = ReadAsciiFile("pkg://mocks/getEpgData.json")
    jsonResponse = ParseJson(text)

    if type(jsonResponse) = "roAssociativeArray" then
      if jsonResponse.Success = true and type(jsonResponse.Data) = "roAssociativeArray" and type(jsonResponse.Data.channels) = "roAssociativeArray" then
        print "> HttpManager: EPG mock data fetched successfully"
        return { success: true, channels: jsonResponse.Data.channels }
      else if jsonResponse.success = true and type(jsonResponse.channels) = "roAssociativeArray" then
        print "> HttpManager: EPG mock data fetched successfully"
        return { success: true, channels: jsonResponse.channels }
      end if
    end if

    return { success: false, error: "Invalid EPG mock data response", code: 1 }
  else
    return { success: false, error: "File not found", code: 2 }
  end if
end function
