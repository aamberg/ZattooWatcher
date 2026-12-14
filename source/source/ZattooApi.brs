'=============================================================================
' ZattooApi: Pure BrightScript Zattoo API Endpoints & Authentication Flow
' Requires pkg:/source/HttpManager.brs to be included alongside this file.
'=============================================================================

function ZattooApi_ensureClient(client as Object) as Object
  if client <> invalid then
    return client
  end if
  return HttpManager_createClient()
end function

function ZattooApi_getToken(client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://www.zattoo.com/token.json"

  result = HttpManager_makeRequestWithRetry(client, url, "GET", invalid, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and (type(jsonResponse.session_token) = "String" or type(jsonResponse.session_token) = "roString") then
      client.token = jsonResponse.session_token
      HttpManager_saveSession(client)

      print "> ZattooApi: token fetched successfully"
      return { success: true, token: client.token }
    else
      return { success: false, error: "Invalid token response", code: result.code }
    end if
  else
    return result
  end if
end function

function ZattooApi_createSession(client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/v3/session/hello"
  uuid = HttpManager_generateUUIDv4()

  print "> ZattooApi: create hello session with UUID: " + uuid
  print "> ZattooApi: using token: " + client.token

  client.cookies["uuid"] = uuid
  client.cookies["domain"] = "https://www.zattoo.com"

  ' todo: set lang in settings
  body = "client_app_token=" + HttpManager_escape(client, client.token) + "&app_version=" + HttpManager_escape(client, client.appVersion) + "&format=json&lang=de&uuid=" + HttpManager_escape(client, uuid)

  result = HttpManager_makeRequestWithRetry(client, url, "POST", body, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.active = true then
      print "> ZattooApi: hello successfully"
      return { success: true, data: jsonResponse }
    else
      return { success: false, error: "Invalid createSession response", code: result.code }
    end if
  else
    return result
  end if
end function

function ZattooApi_loginAccount(email as String, password as String, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/v3/account/login"

  body = "login=" + HttpManager_escape(client, email) + "&password=" + HttpManager_escape(client, password) + "&remember=true&format=json"

  result = HttpManager_makeRequestWithRetry(client, url, "POST", body, invalid)

  if result.success and result.code >= 200 and result.code < 300 then
    jsonResponse = ParseJson(result.content)
    print "> ZattooApi: login result: " + result.content

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.active = true then
      client.powerGuideHash = jsonResponse.power_guide_hash
      client.accountIsActive = jsonResponse.active
      if type(jsonResponse.assets) = "roAssociativeArray" then
        if jsonResponse.assets.logo_base_url <> invalid then client.logoBaseUrl = jsonResponse.assets.logo_base_url
        if jsonResponse.assets.image_base_url <> invalid then client.imageBaseUrl = jsonResponse.assets.image_base_url
      end if

      print "> ZattooApi: login successful"
      return { success: true, loggedIn: true, data: jsonResponse }
    else
      return { success: false, error: "Invalid login response", code: result.code }
    end if
  else
    return { success: false, error: "Invalid login response", code: result.code }
  end if
end function

function ZattooApi_performAuthLogin(client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)

  registryAuth = CreateObject("roRegistrySection", "Auth")
  if not registryAuth.Exists("email") or not registryAuth.Exists("password") then
    return { success: false, error: "No stored credentials found" }
  end if

  email = registryAuth.Read("email")
  password = registryAuth.Read("password")

  return ZattooApi_performLogin(email, password, client)
end function

function ZattooApi_performLogin(email as String, password as String, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  print "> ZattooApi: starting multi-step login flow"

  print "> ZattooApi: step 1 - getting token"
  tokenResult = ZattooApi_getToken(client)

  if not tokenResult.success then
    print "> ZattooApi: failed to get token - " + tokenResult.error
    return { success: false, error: "Failed to get authentication token", detail: tokenResult }
  end if

  print "> ZattooApi: step 2 - creating session"
  sessionResult = ZattooApi_createSession(client)

  if not sessionResult.success then
    print "> ZattooApi: failed to create session - " + sessionResult.error
    return { success: false, error: "Failed to create session", detail: sessionResult }
  end if

  print "> ZattooApi: step 3 - logging in"
  loginResult = ZattooApi_loginAccount(email, password, client)

  if not loginResult.success then
    print "> ZattooApi: failed to login - " + loginResult.error
    return { success: false, error: "Login failed", detail: loginResult }
  end if

  HttpManager_saveSession(client)
  HttpManager_saveCookies(client)

  print "> ZattooApi: multi-step login flow completed successfully"
  return { success: true, loggedIn: true, data: loginResult.data }
end function

function ZattooApi_getChannelList(client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/v2/cached/channels/" + client.powerGuideHash + "?details=False"
  result = HttpManager_makeRequestWithRetry(client, url, "GET", invalid, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> ZattooApi: channel list fetched successfully"
      return { success: true, channels: jsonResponse.channel_groups }
    else
      return { success: false, error: "Invalid channel list response", code: result.code }
    end if
  else
    return result
  end if
end function

function ZattooApi_extractStreamUrlResult(jsonResponse as Object, fallbackCode as Integer) as Object
  if type(jsonResponse) <> "roAssociativeArray"
    return { success: false, error: "Invalid stream urls response", code: fallbackCode }
  end if

  payload = jsonResponse
  if jsonResponse.Success = true and type(jsonResponse.Data) = "roAssociativeArray"
    payload = jsonResponse.Data
  end if

  if payload.success = true
    print "> ZattooApi: stream urls resolved successfully"

    streamObj = payload.stream
    watchUrls = invalid
    streamUrl = ""

    if type(streamObj) = "roAssociativeArray"
      watchUrls = streamObj.watch_urls
      if streamObj.url <> invalid then streamUrl = streamObj.url
    else
      watchUrls = payload.watch_urls
      if payload.url <> invalid then streamUrl = payload.url
    end if

    return { success: true, url: streamUrl, watchUrls: watchUrls }
  else
    return { success: false, error: "Invalid stream urls response", code: fallbackCode }
  end if
end function

function ZattooApi_resolveStreamUrl(channelId as String, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/watch"

  ' hls7 currently set as default. (maybe only hls7 is supported on roku?)
  body = "https_watch_urls=true&stream_type=hls7&cid=" + HttpManager_escape(client, channelId)

  result = HttpManager_makeRequestWithRetry(client, url, "POST", body, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)
    return ZattooApi_extractStreamUrlResult(jsonResponse, result.code)
  else
    return result
  end if
end function

' Mocks are not included in github repo; loads a mock channel list when m.global.useMocks = true
function ZattooApi_getChannelListMock() as Object
  localFileBrowser = CreateObject("roFileSystem")

  if localFileBrowser.Exists("pkg://mocks/getChannelList.json") then
    text = ReadAsciiFile("pkg://mocks/getChannelList.json")
    jsonResponse = ParseJson(text)

    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> ZattooApi: channel list mock fetched successfully"
      return { success: true, channels: jsonResponse.channel_groups }
    else
      return { success: false, error: "Invalid channel list response", code: 1 }
    end if
  else
    return { success: false, error: "File not found", code: 2 }
  end if
end function

function ZattooApi_getEpgData(startTs as Integer, endTs as Integer, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  if client.powerGuideHash = invalid or client.powerGuideHash = "" then
    return { success: false, error: "Missing powerGuideHash", code: 0 }
  end if

  url = "https://zattoo.com/zapi/v3/cached/" + client.powerGuideHash + "/guide?start=" + startTs.ToStr() + "&end=" + endTs.ToStr()
  result = HttpManager_makeRequestWithRetry(client, url, "GET", invalid, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)

    if type(jsonResponse) = "roAssociativeArray" and type(jsonResponse.channels) = "roAssociativeArray" then
      print "> ZattooApi: EPG data fetched successfully"
      return { success: true, channels: jsonResponse.channels }
    else
      return { success: false, error: "Invalid EPG data response", code: result.code }
    end if
  else
    return result
  end if
end function

function ZattooApi_getEpgDataMock() as Object
  localFileBrowser = CreateObject("roFileSystem")

  if localFileBrowser.Exists("pkg://mocks/getEpgData.json") then
    text = ReadAsciiFile("pkg://mocks/getEpgData.json")
    jsonResponse = ParseJson(text)

    if type(jsonResponse) = "roAssociativeArray" then
      if jsonResponse.Success = true and type(jsonResponse.Data) = "roAssociativeArray" and type(jsonResponse.Data.channels) = "roAssociativeArray" then
        print "> ZattooApi: EPG mock data fetched successfully"
        return { success: true, channels: jsonResponse.Data.channels }
      else if jsonResponse.success = true and type(jsonResponse.channels) = "roAssociativeArray" then
        print "> ZattooApi: EPG mock data fetched successfully"
        return { success: true, channels: jsonResponse.channels }
      end if
    end if

    return { success: false, error: "Invalid EPG mock data response", code: 1 }
  else
    return { success: false, error: "File not found", code: 2 }
  end if
end function

function ZattooApi_extractRecordingsResult(jsonResponse as Object, fallbackCode as Integer) as Object
  if type(jsonResponse) <> "roAssociativeArray"
    return { success: false, error: "Invalid recordings response", code: fallbackCode }
  end if

  payload = jsonResponse
  if jsonResponse.Success = true and type(jsonResponse.Data) = "roAssociativeArray"
    payload = jsonResponse.Data
  end if

  if payload.success = true and type(payload.recordings) = "roArray"
    print "> ZattooApi: recordings fetched successfully"
    return { success: true, recordings: payload.recordings }
  end if

  return { success: false, error: "Invalid recordings response", code: fallbackCode }
end function

function ZattooApi_getRecordings(client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/v2/playlist"
  result = HttpManager_makeRequestWithRetry(client, url, "GET", invalid, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)
    return ZattooApi_extractRecordingsResult(jsonResponse, result.code)
  else
    return result
  end if
end function

function ZattooApi_getRecordingsMock() as Object
  localFileBrowser = CreateObject("roFileSystem")

  if localFileBrowser.Exists("pkg://mocks/getRecordings.json") then
    text = ReadAsciiFile("pkg://mocks/getRecordings.json")
    jsonResponse = ParseJson(text)
    return ZattooApi_extractRecordingsResult(jsonResponse, 1)
  else
    return { success: false, error: "File not found", code: 2 }
  end if
end function

function ZattooApi_resolveRecordingStreamUrl(recordingId as String, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/watch/recording/" + HttpManager_escape(client, recordingId)
  body = "https_watch_urls=true&stream_type=hls7"

  result = HttpManager_makeRequestWithRetry(client, url, "POST", body, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)
    return ZattooApi_extractStreamUrlResult(jsonResponse, result.code)
  else
    return result
  end if
end function

function ZattooApi_resolveRecordingStreamUrlMock(recordingId = "" as String) as Object
  localFileBrowser = CreateObject("roFileSystem")

  if localFileBrowser.Exists("pkg://mocks/getRecordingUrl.json") then
    text = ReadAsciiFile("pkg://mocks/getRecordingUrl.json")
    jsonResponse = ParseJson(text)
    return ZattooApi_extractStreamUrlResult(jsonResponse, 1)
  else
    return { success: false, error: "File not found", code: 2 }
  end if
end function

function ZattooApi_deleteRecording(recordingId as String, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/playlist/remove"
  body = "recording_id=" + HttpManager_escape(client, recordingId)

  result = HttpManager_makeRequestWithRetry(client, url, "POST", body, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)
    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> ZattooApi: recording deleted successfully"
      return { success: true }
    else
      errMsg = "Failed to delete recording"
      if type(jsonResponse) = "roAssociativeArray" and jsonResponse.message <> invalid and jsonResponse.message <> ""
        errMsg = jsonResponse.message
      end if
      return { success: false, error: errMsg, code: result.code }
    end if
  else
    return result
  end if
end function

function ZattooApi_scheduleRecording(programId as String, client = invalid as Object) as Object
  client = ZattooApi_ensureClient(client)
  url = "https://zattoo.com/zapi/playlist/program"
  body = "program_id=" + HttpManager_escape(client, programId) + "&series_force=false&series=false"

  result = HttpManager_makeRequestWithRetry(client, url, "POST", body, invalid)

  if result.success then
    jsonResponse = ParseJson(result.content)
    if type(jsonResponse) = "roAssociativeArray" and jsonResponse.success = true then
      print "> ZattooApi: recording scheduled successfully"
      return { success: true, data: jsonResponse }
    else
      errMsg = "Failed to schedule recording"
      if type(jsonResponse) = "roAssociativeArray"
        if jsonResponse.message <> invalid and jsonResponse.message <> ""
          errMsg = jsonResponse.message
        else if jsonResponse.internal_code <> invalid and jsonResponse.internal_code <> ""
          errMsg = jsonResponse.internal_code
        end if
      end if
      return { success: false, error: errMsg, code: result.code }
    end if
  else
    return result
  end if
end function
