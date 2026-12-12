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

function ProfileManager_getMaxProfiles() as Integer
    return 5
end function

function ProfileManager_generateProfileId(existingProfiles as Object) as String
    dt = CreateObject("roDateTime")
    baseTs = dt.AsSeconds().ToStr()

    for attempt = 0 to 19
        suffix = Int(Rnd(9000) + 1000).ToStr()
        candidate = "profile_" + baseTs + "_" + suffix
        if ProfileManager_findProfileById(existingProfiles, candidate) = invalid
            return candidate
        end if
    next

    return "profile_" + baseTs + "_" + existingProfiles.Count().ToStr()
end function

function ProfileManager_isActiveProfileMain() as Boolean
    activeProfile = ProfileManager_getActiveProfile()
    return (activeProfile <> invalid and activeProfile.isMainProfile = true)
end function

function ProfileManager_createProfile(name as String) as Object
    if not ProfileManager_isActiveProfileMain()
        return { success: false, error: "Only the Main Profile can create profiles.", profile: invalid }
    end if

    trimmedName = ""
    if type(name) = "roString" or type(name) = "String"
        trimmedName = name.Trim()
    end if
    if trimmedName = ""
        return { success: false, error: "Profile name cannot be empty.", profile: invalid }
    end if

    store = ProfileManager_loadStore()
    maxProfiles = ProfileManager_getMaxProfiles()
    if store.profiles.Count() >= maxProfiles
        return { success: false, error: "Maximum number of profiles (" + maxProfiles.ToStr() + ") reached.", profile: invalid }
    end if

    avatarIndex = (store.profiles.Count() mod 8) + 1
    newProfile = {
        id: ProfileManager_generateProfileId(store.profiles),
        name: trimmedName,
        avatarId: "avatar_" + avatarIndex.ToStr(),
        pin: "",
        isMainProfile: false
    }

    store.profiles.push(newProfile)
    if not ProfileManager_saveStore(store)
        return { success: false, error: "Failed to save new profile.", profile: invalid }
    end if

    return { success: true, error: "", profile: newProfile }
end function

function ProfileManager_deleteProfile(profileId as String) as Object
    if not ProfileManager_isActiveProfileMain()
        return { success: false, error: "Only the Main Profile can delete profiles.", activeProfileChanged: false }
    end if

    trimmedId = ""
    if type(profileId) = "roString" or type(profileId) = "String"
        trimmedId = profileId.Trim()
    end if
    if trimmedId = ""
        return { success: false, error: "Profile not found.", activeProfileChanged: false }
    end if

    store = ProfileManager_loadStore()
    target = ProfileManager_findProfileById(store.profiles, trimmedId)
    if target = invalid
        return { success: false, error: "Profile not found.", activeProfileChanged: false }
    end if

    if target.isMainProfile = true or target.id = "main"
        return { success: false, error: "Cannot delete the Main Profile.", activeProfileChanged: false }
    end if

    remainingProfiles = []
    for each profile in store.profiles
        if profile <> invalid and profile.id <> trimmedId
            remainingProfiles.push(profile)
        end if
    next

    activeChanged = false
    if store.activeProfileId = trimmedId
        store.activeProfileId = ProfileManager_resolveFallbackActiveId(remainingProfiles)
        activeChanged = true
    end if
    store.profiles = remainingProfiles

    if not ProfileManager_saveStore(store)
        return { success: false, error: "Failed to save profile changes.", activeProfileChanged: false }
    end if

    ' Clean up per-profile favorites registry section
    ProfileManager_clearProfileFavorites(trimmedId)

    if activeChanged and m.global <> invalid and m.global.hasField("activeProfile")
        m.global.activeProfile = ProfileManager_findProfileById(store.profiles, store.activeProfileId)
    end if

    return { success: true, error: "", activeProfileChanged: activeChanged }
end function

function ProfileManager_setActiveProfile(profileId as String) as Object
    trimmedId = ""
    if type(profileId) = "roString" or type(profileId) = "String"
        trimmedId = profileId.Trim()
    end if
    if trimmedId = ""
        return { success: false, error: "Profile not found.", profile: invalid }
    end if

    store = ProfileManager_loadStore()
    target = ProfileManager_findProfileById(store.profiles, trimmedId)
    if target = invalid
        return { success: false, error: "Profile not found.", profile: invalid }
    end if

    store.activeProfileId = target.id
    if not ProfileManager_saveStore(store)
        return { success: false, error: "Failed to switch active profile.", profile: invalid }
    end if

    if m.global <> invalid and m.global.hasField("activeProfile")
        m.global.activeProfile = target
    end if

    return { success: true, error: "", profile: target }
end function

function ProfileManager_getMaxFavorites() as Integer
    return 30
end function

function ProfileManager_getFavoritesSectionName(profileId as String) as String
    resolvedId = "main"
    if type(profileId) = "roString" or type(profileId) = "String"
        trimmed = profileId.Trim()
        if trimmed <> "" then resolvedId = trimmed
    end if
    return "Favorites_" + resolvedId
end function

function ProfileManager_migrateLegacyFavorites() as Void
    legacyRegistry = CreateObject("roRegistrySection", "Favorites")
    keyList = legacyRegistry.GetKeyList()
    if keyList.Count() = 0 then return

    mainSectionName = ProfileManager_getFavoritesSectionName("main")
    mainRegistry = CreateObject("roRegistrySection", mainSectionName)
    maxFavs = ProfileManager_getMaxFavorites()

    currentCount = 0
    for each existingKey in mainRegistry.GetKeyList()
        if mainRegistry.Read(existingKey) = "true"
            currentCount = currentCount + 1
        end if
    next

    for each key in keyList
        if legacyRegistry.Read(key) = "true" and mainRegistry.Read(key) <> "true" and currentCount < maxFavs
            mainRegistry.Write(key, "true")
            currentCount = currentCount + 1
        end if
        legacyRegistry.Delete(key)
    next

    mainRegistry.Flush()
    legacyRegistry.Flush()
end function

function ProfileManager_loadFavorites(profileId as String) as Object
    ProfileManager_migrateLegacyFavorites()
    registry = CreateObject("roRegistrySection", ProfileManager_getFavoritesSectionName(profileId))
    favorites = {}
    for each key in registry.GetKeyList()
        if registry.Read(key) = "true"
            favorites[key] = true
        end if
    next
    return favorites
end function

function ProfileManager_saveFavorite(profileId as String, channelId as String, isFavorite as Boolean) as Object
    ProfileManager_migrateLegacyFavorites()
    favorites = ProfileManager_loadFavorites(profileId)
    maxFavs = ProfileManager_getMaxFavorites()

    trimmedChannelId = ""
    if type(channelId) = "roString" or type(channelId) = "String"
        trimmedChannelId = channelId.Trim()
    end if
    if trimmedChannelId = ""
        return { success: false, count: favorites.Count(), limitReached: (favorites.Count() >= maxFavs) }
    end if

    registry = CreateObject("roRegistrySection", ProfileManager_getFavoritesSectionName(profileId))
    if isFavorite
        if favorites[trimmedChannelId] <> true and favorites.Count() >= maxFavs
            return { success: false, count: favorites.Count(), limitReached: true }
        end if
        registry.Write(trimmedChannelId, "true")
        registry.Flush()
        favorites[trimmedChannelId] = true
    else
        registry.Delete(trimmedChannelId)
        registry.Flush()
        favorites.Delete(trimmedChannelId)
    end if

    return { success: true, count: favorites.Count(), limitReached: (favorites.Count() >= maxFavs) }
end function

function ProfileManager_getActiveProfileId() as String
    activeProfile = ProfileManager_getActiveProfile()
    if activeProfile <> invalid and activeProfile.id <> invalid and activeProfile.id <> ""
        return activeProfile.id
    end if
    return "main"
end function

function ProfileManager_loadActiveFavorites() as Object
    return ProfileManager_loadFavorites(ProfileManager_getActiveProfileId())
end function

function ProfileManager_saveActiveFavorite(channelId as String, isFavorite as Boolean) as Object
    return ProfileManager_saveFavorite(ProfileManager_getActiveProfileId(), channelId, isFavorite)
end function

function ProfileManager_clearProfileFavorites(profileId as String) as Boolean
    registry = CreateObject("roRegistrySection", ProfileManager_getFavoritesSectionName(profileId))
    for each key in registry.GetKeyList()
        registry.Delete(key)
    next
    return registry.Flush()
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
