'=============================================================================
' HttpManager: Pure BrightScript HTTP, Cookie & Session Persistence Module
' Intended for use inside Roku SceneGraph Task threads (and standalone
' HttpManager_clearSession() for registry cleanup on any thread).
'=============================================================================

function HttpManager_createClient() as Object
  port = CreateObject("roMessagePort")

  transfer = CreateObject("roUrlTransfer")
  if transfer <> invalid then
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.AddHeader("X-Roku-Reserved-Dev-Id", "")
    transfer.InitClientCertificates()
    transfer.SetPort(port)
  end if

  client = {
    port: port,
    transfer: transfer,
    cookies: {},
    defaultHeaders: {
      "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/80.0.3987.87 Safari/537.36",
      "Accept": "application/json",
      "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8",
      "X-Requested-With": "XMLHttpRequest",
      "Referer": "https://www.zattoo.com/client"
    },
    timeoutMs: 15000,
    maxRetries: 3,
    retryDelayMs: 1000,
    appVersion: "3.2120.1",
    powerGuideHash: "",
    accountIsActive: false,
    token: "",
    logoBaseUrl: "https://images.zattic.com/logos",
    imageBaseUrl: "https://images.zattic.com/cms"
  }

  HttpManager_loadCookies(client)
  HttpManager_loadSession(client)

  return client
end function

function HttpManager_escape(client as Object, value as String) as String
  if client <> invalid and client.transfer <> invalid then
    return client.transfer.Escape(value)
  end if
  return value
end function

function HttpManager_makeRequest(client as Object, url as String, method as String, body as Object, headers as Object) as Object
  if client = invalid or client.transfer = invalid then
    return { success: false, error: "Failed to create roUrlTransfer" }
  end if

  client.transfer.SetUrl(url)

  print "> HttpManager: making request to '" + url + "'"
  print "> HttpManager: method: " + method

  if client.defaultHeaders <> invalid then
    for each key in client.defaultHeaders
      client.transfer.AddHeader(key, client.defaultHeaders[key])
    end for
  end if

  if headers <> invalid and type(headers) = "roAssociativeArray" then
    for each key in headers
      client.transfer.AddHeader(key, headers[key])
    end for
  end if

  HttpManager_addCookiesToRequest(client, client.transfer, url)

  result = invalid

  if method = "GET" then
    result = client.transfer.AsyncGetToString()
  else if method = "POST" then
    if body <> invalid and (type(body) = "roString" or type(body) = "String") then
      print "> HttpManager: making POST request with string body"
      print "> HttpManager: body: " + body
      result = client.transfer.AsyncPostFromString(body)
    else if body <> invalid and type(body) = "roAssociativeArray" then
      jsonBody = FormatJson(body)
      client.transfer.AddHeader("Content-Type", "application/json")
      print "> HttpManager: making POST request with JSON body"
      print "> HttpManager: body: " + jsonBody
      result = client.transfer.AsyncPostFromString(jsonBody)
    else
      return { success: false, error: "Invalid body for POST request" }
    end if
  else
    return { success: false, error: "Unsupported HTTP method: " + method }
  end if

  if result = false then
    errorMsg = client.transfer.GetFailureString()
    responseCode = client.transfer.GetResponseCode()
    print "> HttpManager: request failed for '" + url + "' - " + errorMsg
    return { success: false, error: errorMsg, code: responseCode }
  end if

  msg = wait(0, client.port)

  if type(msg) = "roUrlEvent" then
    responseCode = msg.GetResponseCode()

    cookies = client.transfer.GetCookies("zattoo.com", "/")
    for each cookiename in cookies
      print "> HttpManager: received cookie: " + cookiename + "=" + cookies[cookiename]
    end for

    print "> HttpManager: Cookiesize for '" + url + "': " + str(cookies.count())

    content = msg.GetString()

    print "> HttpManager: GET/POST '" + url + "' returned code " + str(responseCode)

    if responseCode >= 200 and responseCode < 300 then
      HttpManager_parseSetCookieHeaders(client, msg, url)
      HttpManager_saveCookies(client)
    end if

    return { success: true, code: responseCode, content: content }
  else
    print "> HttpManager: unexpected response type for request: " + type(msg)
    return { success: false, error: "Unexpected response type", code: -1 }
  end if
end function

function HttpManager_makeRequestWithRetry(client as Object, url as String, method as String, body as Object, headers as Object) as Object
  if client = invalid then
    return { success: false, error: "Invalid HttpManager client" }
  end if

  lastError = ""

  for i = 1 to client.maxRetries
    result = HttpManager_makeRequest(client, url, method, body, headers)

    if result.success then
      return result
    end if

    lastError = result.error

    if type(result.code) = "roInt" and (result.code >= 500 or result.code < 0) then
      print "> HttpManager: retrying request (" + str(i) + "/" + str(client.maxRetries) + ")"

      delayMs = client.retryDelayMs * i
      Sleep(delayMs)
    else
      print "> HttpManager: non-retryable error, stopping retries"
      exit for
    end if
  next

  return { success: false, error: "Request failed after " + str(client.maxRetries) + " retries. Last error: " + lastError }
end function

sub HttpManager_loadCookies(client as Object)
  if client = invalid then return

  registry = CreateObject("roRegistrySection", "Cookies")
  cookieList = registry.GetKeyList()

  for each name in cookieList
    client.cookies[name] = registry.Read(name)
  end for

  print "> HttpManager: loaded persisted cookies (" + str(cookieList.count()) + " entries)"
end sub

sub HttpManager_saveCookies(client as Object)
  if client = invalid then return

  registry = CreateObject("roRegistrySection", "Cookies")

  for each name in client.cookies
    registry.Write(name, client.cookies[name])
  end for

  success = registry.Flush()
  if success then
    print "> HttpManager: saved cookies to registry"
  else
    print "> HttpManager: Error: Failed to write cookie registry."
  end if
end sub

sub HttpManager_addCookiesToRequest(client as Object, transfer as Object, url as String)
  if client = invalid or client.cookies.count() = 0 then return

  cookieString = ""

  for each name in client.cookies
    cookieValue = client.cookies[name]
    cookieString += name + "=" + cookieValue + "; "
  end for

  if cookieString <> "" then
    cookieString = HttpManager_trimRight(cookieString, "; ")
    transfer.AddHeader("Cookie", cookieString)
    print "> HttpManager: added cookies to request for '" + url + "': " + cookieString
  end if
end sub

sub HttpManager_parseSetCookieHeaders(client as Object, msg as Object, url as String)
  if client = invalid or msg = invalid then return

  domain = HttpManager_extractDomain(url)

  responseHeaders = msg.GetResponseHeaders()
  for each key in responseHeaders
    print "> HttpManager: header: " + key + " found"
  end for

  setCookieValue = responseHeaders["Set-Cookie"]

  print "> HttpManager: parsing set-cookies - type: " + type(setCookieValue)

  if (type(setCookieValue) = "roString" or type(setCookieValue) = "String") and setCookieValue <> "" then
    print "> HttpManager: cookie string presented: " + setCookieValue
    HttpManager_parseSingleSetCookie(client, setCookieValue, domain)
  end if
end sub

sub HttpManager_parseSingleSetCookie(client as Object, setCookieValue as String, defaultDomain as String)
  if client = invalid or setCookieValue = "" then return

  name = ""
  value = ""
  domain = defaultDomain
  path = ""
  expires = ""
  maxAge = ""
  secure = false
  httpOnly = false

  parts = setCookieValue.Split(";")

  if parts.count() > 0 then
    firstPart = HttpManager_trimLeft(HttpManager_trimRight(parts[0], " "), " ")
    equalsPos = Instr(firstPart, "=")

    if equalsPos > 0 then
      name = HttpManager_trimLeft(HttpManager_trimRight(Mid(firstPart, 1, equalsPos - 1), " "), " ")
      value = HttpManager_trimLeft(HttpManager_trimRight(Mid(firstPart, equalsPos + 1), " "), " ")
    end if

    for i = 2 to parts.count()
      attr = LCase(HttpManager_trimLeft(HttpManager_trimRight(parts[i - 1], " "), " "))

      if attr = "domain" or Left(attr, 9) = "domain=" then
        domainValue = Mid(attr, 8)
        domain = HttpManager_trimLeft(HttpManager_trimRight(domainValue, " "), " ")
      else if attr = "path" or Left(attr, 6) = "path=" then
        pathValue = Mid(attr, 7)
        path = HttpManager_trimLeft(HttpManager_trimRight(pathValue, " "), " ")
      else if attr = "expires" or Left(attr, 9) = "expires=" then
        expires = Mid(attr, 10)
      else if attr = "max-age" or Left(attr, 8) = "max-age=" then
        maxAge = Mid(attr, 9)
      else if attr = "secure" then
        secure = true
      else if attr = "httponly" then
        httpOnly = true
      end if
    next
  end if

  if name <> "" and value <> "" then
    client.cookies[name] = value
    print "> HttpManager: stored cookie '" + name + "'"
  end if
end sub

sub HttpManager_loadSession(client as Object)
  if client = invalid then return

  registry = CreateObject("roRegistrySection", "Session")

  if registry.Exists("deviceToken") then
    client.token = registry.Read("deviceToken")
  end if

  if registry.Exists("powerGuideHash") then
    client.powerGuideHash = registry.Read("powerGuideHash")
  end if

  print "> HttpManager: loaded persisted session from registry"
  print "> HttpManager: Token: " + client.token
  print "> HttpManager: PowerGuideHash: " + client.powerGuideHash
end sub

sub HttpManager_saveSession(client as Object)
  if client = invalid then return

  registry = CreateObject("roRegistrySection", "Session")
  registry.Write("deviceToken", client.token)
  registry.Write("powerGuideHash", client.powerGuideHash)
  registry.Flush()
  print "> HttpManager: saved session to registry"
end sub

' Standalone-safe: may be called with or without a client AA (touches only registry/cachefs)
sub HttpManager_clearSession(client = invalid as Object)
  if client <> invalid then
    client.cookies = {}
    client.token = ""
    client.powerGuideHash = ""
  end if

  cookieFile = "cachefs:/zattooWatcher/cookies.json"
  deleteFile = CreateObject("roFileSystem")

  if deleteFile.Exists(cookieFile) then
    deleteFile.Delete(cookieFile)
    print "> HttpManager: cleared cookies from disk"
  end if

  registrySession = CreateObject("roRegistrySection", "Session")

  if registrySession.Exists("deviceToken") then
    registrySession.Delete("deviceToken")
  end if

  if registrySession.Exists("powerGuideHash") then
    registrySession.Delete("powerGuideHash")
  end if

  registrySession.Flush()

  registryCookies = CreateObject("roRegistrySection", "Cookies")
  for each key in registryCookies.GetKeyList()
    registryCookies.Delete(key)
  next
  registryCookies.Flush()
end sub

function HttpManager_generateUUIDv4() as String
  hexChars = "0123456789abcdef"
  uuid = ""

  for i = 1 to 36
    if i = 9 or i = 14 or i = 19 or i = 24 then
      uuid = uuid + "-"
    else if i = 15 then
      uuid = uuid + "4"
    else if i = 20 then
      variantChars = "89ab"
      rIndex = rnd(4)
      uuid = uuid + mid(variantChars, rIndex, 1)
    else
      rIndex = rnd(16)
      uuid = uuid + mid(hexChars, rIndex, 1)
    end if
  end for

  return uuid
end function

function HttpManager_extractDomain(url as String) as String
  parts = url.split("//")
  if parts.count() > 1 then
    domainPart = parts[1]
    slashPos = Instr(domainPart, "/")
    if slashPos > 0 then
      return Mid(domainPart, 1, slashPos - 1)
    end if
    return domainPart
  end if

  return ""
end function

function HttpManager_domainEndsWith(domain as String, suffix as String) as Boolean
  suffixLen = Len(suffix)
  domainLen = Len(domain)

  if suffixLen > domainLen then
    return false
  end if

  return Right(domain, suffixLen) = suffix
end function

function HttpManager_trimRight(value as String, trimStr as String) as String
  while value <> "" and Right(value, Len(trimStr)) = trimStr
    value = Left(value, Len(value) - Len(trimStr))
  end while

  return value
end function

function HttpManager_trimLeft(value as String, trimStr as String) as String
  while value <> "" and Left(value, Len(trimStr)) = trimStr
    value = Mid(value, Len(trimStr) + 1)
  end while

  return value
end function
