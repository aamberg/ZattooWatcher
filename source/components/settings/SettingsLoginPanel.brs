Sub init()
    m.emailText = m.top.findNode("emailText")
    m.passwordText = m.top.findNode("passwordText")
    m.emailBorder = m.top.findNode("emailBorder")
    m.passwordBorder = m.top.findNode("passwordBorder")
    m.buttonBg = m.top.findNode("buttonBg")
    m.buttonText = m.top.findNode("buttonText")
    m.statusLabel = m.top.findNode("statusLabel")
    m.dialogPane = m.top.findNode("dialogPane")

    m.emailValue = ""
    m.passwordValue = ""
    m.loginFocusIndex = 0
    m.activeInputMode = ""
    m.authTask = invalid
    m.pendingLoginEmail = ""
    m.pendingLoginPassword = ""

    m.top.focusable = true
    loadAuthData()
    updateLoginFocusUI()
End Sub

Sub focusPanel()
    m.loginFocusIndex = 0
    updateLoginFocusUI()
    m.top.setFocus(true)
End Sub

Sub clearCredentials()
    registry = CreateObject("roRegistrySection", "Auth")
    if registry.Exists("email")
        registry.Delete("email")
    end if
    if registry.Exists("password")
        registry.Delete("password")
    end if
    registry.Flush()

    m.emailValue = ""
    m.passwordValue = ""
    m.emailText.text = "email@example.com"
    m.emailText.color = "#8E9099"
    m.passwordText.text = "••••••••"
    m.passwordText.color = "#8E9099"
    m.loginFocusIndex = 0
    updateLoginFocusUI()
End Sub

Sub showStatusMessage(message as String, success as Boolean)
    m.statusLabel.text = message
    m.statusLabel.visible = (message <> "")
    if success
        m.statusLabel.color = "#6DD58C"
    else
        m.statusLabel.color = "#F2B8B5"
    end if
End Sub

Sub stopTasks()
    if m.authTask <> invalid
        m.authTask.unobserveField("result")
        m.authTask.control = "STOP"
        m.authTask = invalid
    end if
End Sub

Sub loadAuthData()
    registry = CreateObject("roRegistrySection", "Auth")
    if registry.Exists("email")
        m.emailValue = registry.Read("email")
        if m.emailValue <> ""
            m.emailText.text = m.emailValue
            m.emailText.color = "#E2E2E9"
        end if
    end if
End Sub

Sub saveAuthData(email as String, password as String)
    registry = CreateObject("roRegistrySection", "Auth")
    registry.Write("email", email)
    registry.Write("password", password)
    registry.Flush()
End Sub

Sub updateLoginFocusUI()
    m.emailBorder.blendColor = "#353942"
    m.passwordBorder.blendColor = "#353942"
    m.buttonBg.blendColor = "#252932"
    m.buttonText.color = "#E2E2E9"

    if m.loginFocusIndex = 0
        m.emailBorder.blendColor = "#A8C7FA"
    else if m.loginFocusIndex = 1
        m.passwordBorder.blendColor = "#A8C7FA"
    else if m.loginFocusIndex = 2
        m.buttonBg.blendColor = "#A8C7FA"
        m.buttonText.color = "#062E6F"
    end if
End Sub

Function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.global <> invalid and m.global.hasField("userActivityTick")
        m.global.userActivityTick = true
    end if

    if m.dialogPane.getChildCount() > 0
        if key = "back"
            closeFallbackDialog()
            return true
        end if
        return false
    end if

    if key = "down"
        if m.loginFocusIndex < 2
            m.loginFocusIndex = m.loginFocusIndex + 1
            updateLoginFocusUI()
            return true
        end if
    else if key = "up"
        if m.loginFocusIndex > 0
            m.loginFocusIndex = m.loginFocusIndex - 1
            updateLoginFocusUI()
            return true
        end if
    else if key = "OK"
        if m.loginFocusIndex = 0
            openTextInputDialog("Email eingeben", m.emailValue, "email")
            return true
        else if m.loginFocusIndex = 1
            openTextInputDialog("Passwort eingeben", m.passwordValue, "password")
            return true
        else if m.loginFocusIndex = 2
            triggerLoginFlow()
            return true
        end if
    else if key = "back"
        stopTasks()
        m.top.requestPop = true
        return true
    end if

    return false
End Function

Sub openTextInputDialog(title as String, currentText as String, mode as String)
    m.activeInputMode = mode
    kbDialog = createObject("roSGNode", "StandardKeyboardDialog")
    kbDialog.title = title
    kbDialog.text = currentText
    kbDialog.buttons = ["OK", "Cancel"]

    scene = m.top.getScene()
    if scene <> invalid
        kbDialog.observeField("buttonSelected", "onDialogButtonSelected")
        kbDialog.observeField("wasClosed", "onSceneDialogClosed")
        scene.dialog = kbDialog
    else
        m.dialogPane.appendChild(kbDialog)
        kbDialog.observeField("buttonSelected", "onDialogButtonSelected")
        kbDialog.setFocus(true)
    end if
End Sub

Sub onSceneDialogClosed(event as Object)
    dialog = event.getRoSGNode()
    if dialog <> invalid
        dialog.unobserveField("buttonSelected")
        dialog.unobserveField("wasClosed")
    end if
    m.top.setFocus(true)
    updateLoginFocusUI()
End Sub

Sub closeFallbackDialog()
    while m.dialogPane.getChildCount() > 0
        dlg = m.dialogPane.getChild(0)
        dlg.unobserveField("buttonSelected")
        m.dialogPane.removeChild(dlg)
    end while
    m.top.setFocus(true)
    updateLoginFocusUI()
End Sub

Sub onDialogButtonSelected(event as Object)
    dialog = event.getRoSGNode()
    buttonIndex = dialog.buttonSelected
    mode = m.activeInputMode

    dialog.unobserveField("buttonSelected")
    dialog.unobserveField("wasClosed")

    scene = m.top.getScene()
    if scene <> invalid and scene.dialog <> invalid and scene.dialog.isSameNode(dialog)
        dialog.close = true
        scene.dialog = invalid
    else
        m.dialogPane.removeChild(dialog)
    end if

    if buttonIndex = 0
        if mode = "email"
            inputText = dialog.text
            m.emailValue = inputText
            if inputText <> ""
                m.emailText.text = inputText
                m.emailText.color = "#E2E2E9"
            else
                m.emailText.text = "email@example.com"
                m.emailText.color = "#8E9099"
            end if
            m.loginFocusIndex = 1
        else if mode = "password"
            inputText = dialog.text
            m.passwordValue = inputText
            if inputText <> ""
                masked = ""
                for i = 1 to inputText.len()
                    masked = masked + "•"
                end for
                m.passwordText.text = masked
                m.passwordText.color = "#E2E2E9"
            else
                m.passwordText.text = "••••••••"
                m.passwordText.color = "#8E9099"
            end if
            m.loginFocusIndex = 2
        end if
    end if

    m.top.setFocus(true)
    updateLoginFocusUI()
End Sub

Sub triggerLoginFlow()
    if m.authTask <> invalid then return

    email = m.emailValue.Trim()
    password = m.passwordValue

    if email = "" or password = ""
        showStatusMessage("Error: Please enter both email and password.", false)
        return
    end if

    m.pendingLoginEmail = email
    m.pendingLoginPassword = password
    showStatusMessage("Logging in...", true)

    m.authTask = createObject("roSGNode", "AuthTask")
    m.authTask.mode = "login"
    m.authTask.email = email
    m.authTask.password = password
    m.authTask.observeField("result", "onLoginTaskFinished")
    m.authTask.control = "RUN"
End Sub

Sub onLoginTaskFinished()
    result = invalid
    if m.authTask <> invalid
        result = m.authTask.result
    end if
    stopTasks()

    if result <> invalid and result.success = true
        saveAuthData(m.pendingLoginEmail, m.pendingLoginPassword)
        m.pendingLoginEmail = ""
        m.pendingLoginPassword = ""
        m.statusLabel.visible = false
        m.global.loggedIn = true
    else
        m.pendingLoginEmail = ""
        m.pendingLoginPassword = ""
        showStatusMessage("Login failed. Please check your credentials.", false)
    end if
End Sub
