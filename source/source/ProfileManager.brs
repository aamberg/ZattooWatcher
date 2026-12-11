function ProfileManager_createDefaultMainProfile() as Object
    return {
        id: "main",
        name: "Main Profile",
        avatarId: "avatar_1",
        pin: "",
        isMainProfile: true
    }
end function

function ProfileManager_normalizeProfile(raw as Object) as Object
    profile = ProfileManager_createDefaultMainProfile()
    if type(raw) <> "roAssociativeArray" then return profile

    if type(raw.id) = "roString" or type(raw.id) = "String"
        idVal = raw.id.Trim()
        if idVal <> "" then profile.id = idVal
    end if

    if type(raw.name) = "roString" or type(raw.name) = "String"
        nameVal = raw.name.Trim()
        if nameVal <> "" then profile.name = nameVal
    end if

    if type(raw.avatarId) = "roString" or type(raw.avatarId) = "String"
        avatarVal = raw.avatarId.Trim()
        if avatarVal <> "" then profile.avatarId = avatarVal
    end if

    if type(raw.pin) = "roString" or type(raw.pin) = "String"
        profile.pin = raw.pin.Trim()
    end if

    if type(raw.isMainProfile) = "roBoolean" or type(raw.isMainProfile) = "Boolean"
        profile.isMainProfile = raw.isMainProfile
    else
        profile.isMainProfile = (profile.id = "main")
    end if

    return profile
end function

function ProfileManager_loadStore() as Object
    registry = CreateObject("roRegistrySection", "Profiles")
    rawJson = registry.Read("data")

    if rawJson <> invalid and rawJson <> ""
        parsed = ParseJson(rawJson)
        if type(parsed) = "roAssociativeArray" and type(parsed.profiles) = "roArray" and parsed.profiles.Count() > 0
            normalizedProfiles = []
            for each rawProfile in parsed.profiles
                if type(rawProfile) = "roAssociativeArray"
                    normalizedProfiles.push(ProfileManager_normalizeProfile(rawProfile))
                end if
            next

            if normalizedProfiles.Count() > 0
                activeId = ""
                if type(parsed.activeProfileId) = "roString" or type(parsed.activeProfileId) = "String"
                    activeId = parsed.activeProfileId.Trim()
                end if

                if ProfileManager_findProfileById(normalizedProfiles, activeId) = invalid
                    activeId = ProfileManager_resolveFallbackActiveId(normalizedProfiles)
                end if

                return {
                    activeProfileId: activeId,
                    profiles: normalizedProfiles
                }
            end if
        end if
    end if

    defaultProfile = ProfileManager_createDefaultMainProfile()
    store = {
        activeProfileId: defaultProfile.id,
        profiles: [defaultProfile]
    }
    ProfileManager_saveStore(store)
    return store
end function

function ProfileManager_saveStore(store as Object) as Boolean
    if type(store) <> "roAssociativeArray" then return false
    registry = CreateObject("roRegistrySection", "Profiles")
    registry.Write("data", FormatJson(store))
    return registry.Flush()
end function

function ProfileManager_findProfileById(profiles as Object, profileId as String) as Object
    if type(profiles) <> "roArray" or profileId = "" then return invalid
    for each profile in profiles
        if profile <> invalid and profile.id = profileId
            return profile
        end if
    next
    return invalid
end function

function ProfileManager_resolveFallbackActiveId(profiles as Object) as String
    if type(profiles) <> "roArray" or profiles.Count() = 0 then return ""
    for each profile in profiles
        if profile <> invalid and profile.isMainProfile = true
            return profile.id
        end if
    next
    return profiles[0].id
end function

function ProfileManager_getAllProfiles() as Object
    store = ProfileManager_loadStore()
    return store.profiles
end function

function ProfileManager_getActiveProfile() as Object
    store = ProfileManager_loadStore()
    active = ProfileManager_findProfileById(store.profiles, store.activeProfileId)
    if active <> invalid then return active
    return ProfileManager_normalizeProfile(store.profiles[0])
end function

function ProfileManager_updateActiveProfile(updates as Object) as Object
    store = ProfileManager_loadStore()
    activeIndex = -1
    for i = 0 to store.profiles.Count() - 1
        if store.profiles[i].id = store.activeProfileId
            activeIndex = i
            exit for
        end if
    next

    if activeIndex < 0 then activeIndex = 0
    current = ProfileManager_normalizeProfile(store.profiles[activeIndex])

    if type(updates) = "roAssociativeArray"
        if updates.DoesExist("name") and (type(updates.name) = "roString" or type(updates.name) = "String")
            trimmedName = updates.name.Trim()
            if trimmedName <> "" then current.name = trimmedName
        end if

        if updates.DoesExist("avatarId") and (type(updates.avatarId) = "roString" or type(updates.avatarId) = "String")
            trimmedAvatar = updates.avatarId.Trim()
            if trimmedAvatar <> "" then current.avatarId = trimmedAvatar
        end if

        if updates.DoesExist("pin") and (type(updates.pin) = "roString" or type(updates.pin) = "String")
            current.pin = updates.pin.Trim()
        end if
    end if

    store.profiles[activeIndex] = current
    ProfileManager_saveStore(store)

    if m.global <> invalid and m.global.hasField("activeProfile")
        m.global.activeProfile = current
    end if

    return current
end function

function ProfileManager_syncGlobalActiveProfile(globalNode as Object) as Object
    activeProfile = ProfileManager_getActiveProfile()
    if globalNode <> invalid
        if not globalNode.hasField("activeProfile")
            globalNode.addField("activeProfile", "assocarray", true)
        end if
        globalNode.activeProfile = activeProfile
    end if
    return activeProfile
end function

function ProfileManager_getAvatarOptions() as Object
    return [
        { id: "avatar_1", uri: "pkg:/images/avatar_1.png" },
        { id: "avatar_2", uri: "pkg:/images/avatar_2.png" },
        { id: "avatar_3", uri: "pkg:/images/avatar_3.png" },
        { id: "avatar_4", uri: "pkg:/images/avatar_4.png" },
        { id: "avatar_5", uri: "pkg:/images/avatar_5.png" },
        { id: "avatar_6", uri: "pkg:/images/avatar_6.png" },
        { id: "avatar_7", uri: "pkg:/images/avatar_7.png" },
        { id: "avatar_8", uri: "pkg:/images/avatar_8.png" }
    ]
end function

function ProfileManager_getAvatarUri(avatarId as String) as String
    options = ProfileManager_getAvatarOptions()
    for each option in options
        if option.id = avatarId
            return option.uri
        end if
    next
    return "pkg:/images/avatar_1.png"
end function
