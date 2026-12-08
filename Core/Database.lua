local _, ns = ...

local Database = {}
ns.Database = Database

local function DeepCopy(src)
    if type(src) ~= "table" then
        return src
    end
    local copy = {}
    for k, v in pairs(src) do
        copy[k] = DeepCopy(v)
    end
    return copy
end

Database.DeepCopy = DeepCopy

local function GetPlayerClassFile()
    local _, classFile = UnitClass("player")
    return classFile or "PRIEST"
end

function Database.NormalizeMods(mods)
    mods = mods or {}
    return {
        shift = mods.shift and true or false,
        ctrl = mods.ctrl and true or false,
        alt = mods.alt and true or false,
    }
end

function Database.NormalizeComboKey(key, mods)
    local m = Database.NormalizeMods(mods)
    local parts = {}
    if m.shift then parts[#parts + 1] = "SHIFT" end
    if m.ctrl then parts[#parts + 1] = "CTRL" end
    if m.alt then parts[#parts + 1] = "ALT" end
    parts[#parts + 1] = string.upper(tostring(key or ""))
    return table.concat(parts, "-")
end

function Database.FormatComboDisplay(key, mods)
    local L = ns.L
    local m = Database.NormalizeMods(mods)
    local parts = {}
    if m.shift then parts[#parts + 1] = "Shift" end
    if m.ctrl then parts[#parts + 1] = "Ctrl" end
    if m.alt then parts[#parts + 1] = "Alt" end

    local upperKey = string.upper(tostring(key or ""))
    local keyLabel = L["KEY_" .. upperKey]
    if keyLabel == ("KEY_" .. upperKey) then
        keyLabel = upperKey
    end
    parts[#parts + 1] = keyLabel
    return table.concat(parts, " + ")
end

function Database.FormatComboShort(key, mods)
    local L = ns.L
    local m = Database.NormalizeMods(mods)
    local modStr = ""
    if m.shift then modStr = modStr .. "Sh+" end
    if m.ctrl then modStr = modStr .. "Ct+" end
    if m.alt then modStr = modStr .. "Alt+" end

    local upperKey = string.upper(tostring(key or ""))
    local shortKey = L["KEY_SHORT_" .. upperKey]
    if shortKey == ("KEY_SHORT_" .. upperKey) then
        shortKey = upperKey
    end
    return modStr .. shortKey
end

local function BuildDefaultSmartBuffConfig(classFile)
    local enabled = {}
    local order = {}
    local buffs = ns.Data.Buffs[classFile] or {}
    for i = 1, #buffs do
        local b = buffs[i]
        enabled[b.key] = b.defaultEnabled and true or false
        order[#order + 1] = b.key
    end
    return enabled, order
end

local function BuildPresetBindings(classFile)
    local preset = ns.Data.Presets[classFile] or {}
    local list = {}
    for i = 1, #preset do
        local item = DeepCopy(preset[i])
        item.id = "b_" .. tostring(i)
        item.mods = Database.NormalizeMods(item.mods)
        list[#list + 1] = item
    end
    return list
end

function Database.CreateDefaultProfile(classFile)
    classFile = classFile or GetPlayerClassFile()
    local smartEnabled, smartOrder = BuildDefaultSmartBuffConfig(classFile)
    return {
        language = "auto",
        castOnDown = true,
        showMinimap = true,
        showTooltipHint = true,
        showTooltipBinds = false,
        showUnlearned = false,
        applyForeverDownrankPenalty = true,
        efficientMinPct = 35,
        lowMinPct = 20,
        smartOverhealPct = 10,
        preferGroupBuffs = false,
        smartBuffEnabled = smartEnabled,
        smartBuffOrder = smartOrder,
        bindings = BuildPresetBindings(classFile),
        nextBindingSeq = 100,
    }
end

local function EnsureProfileSchema(prof, classFile)
    local defaults = Database.CreateDefaultProfile(classFile)
    for k, v in pairs(defaults) do
        if prof[k] == nil then
            prof[k] = DeepCopy(v)
        end
    end
    if type(prof.smartBuffEnabled) ~= "table" then
        prof.smartBuffEnabled = DeepCopy(defaults.smartBuffEnabled)
    end
    if type(prof.smartBuffOrder) ~= "table" or #prof.smartBuffOrder == 0 then
        prof.smartBuffOrder = DeepCopy(defaults.smartBuffOrder)
    else
        -- Ensure any newly added buff keys for this class exist in order
        local seen = {}
        for i = 1, #prof.smartBuffOrder do
            seen[prof.smartBuffOrder[i]] = true
        end
        local buffs = ns.Data.Buffs[classFile] or {}
        for i = 1, #buffs do
            if not seen[buffs[i].key] then
                prof.smartBuffOrder[#prof.smartBuffOrder + 1] = buffs[i].key
                if prof.smartBuffEnabled[buffs[i].key] == nil then
                    prof.smartBuffEnabled[buffs[i].key] = buffs[i].defaultEnabled and true or false
                end
            end
        end
    end
    if type(prof.bindings) ~= "table" then
        prof.bindings = {}
    end
    for i = 1, #prof.bindings do
        prof.bindings[i].mods = Database.NormalizeMods(prof.bindings[i].mods)
        if not prof.bindings[i].id then
            prof.nextBindingSeq = (prof.nextBindingSeq or 100) + 1
            prof.bindings[i].id = "b_" .. tostring(prof.nextBindingSeq)
        end
    end
end

function Database.GetDefaultProfileName()
    local name = UnitName("player") or "Player"
    local realm = GetRealmName() or "Realm"
    local specKey = ns.Compat.GetSpecKey()
    if specKey and specKey ~= "Default" then
        return name .. "-" .. realm .. " (" .. specKey .. ")"
    end
    return name .. "-" .. realm
end

function Database.Init()
    HeallyDB = HeallyDB or {}
    HeallyDB.profiles = HeallyDB.profiles or {}
    if HeallyDB.minimapAngle == nil then
        HeallyDB.minimapAngle = 220
    end

    HeallyCharDB = HeallyCharDB or {}
    HeallyCharDB.specProfiles = HeallyCharDB.specProfiles or {}

    local classFile = GetPlayerClassFile()
    local specKey = ns.Compat.GetSpecKey()
    local profName = HeallyCharDB.specProfiles[specKey] or HeallyCharDB.activeProfile
    if not profName or profName == "" then
        profName = Database.GetDefaultProfileName()
    end

    if not HeallyDB.profiles[profName] then
        HeallyDB.profiles[profName] = Database.CreateDefaultProfile(classFile)
    else
        EnsureProfileSchema(HeallyDB.profiles[profName], classFile)
    end

    HeallyCharDB.activeProfile = profName
    HeallyCharDB.specProfiles[specKey] = profName
end

function Database.GetActiveProfileName()
    if not HeallyCharDB or not HeallyCharDB.activeProfile then
        Database.Init()
    end
    return HeallyCharDB.activeProfile
end

function Database.GetProfile()
    if not HeallyDB or not HeallyDB.profiles or not HeallyCharDB then
        Database.Init()
    end
    local profName = Database.GetActiveProfileName()
    local prof = HeallyDB.profiles[profName]
    if not prof then
        prof = Database.CreateDefaultProfile(GetPlayerClassFile())
        HeallyDB.profiles[profName] = prof
    end
    return prof
end

function Database.GetProfileNames()
    local names = {}
    if HeallyDB and HeallyDB.profiles then
        for k in pairs(HeallyDB.profiles) do
            names[#names + 1] = k
        end
    end
    table.sort(names)
    return names
end

function Database.SetActiveProfile(name)
    if not name or name == "" then
        return false
    end
    local classFile = GetPlayerClassFile()
    if not HeallyDB.profiles[name] then
        HeallyDB.profiles[name] = Database.CreateDefaultProfile(classFile)
    else
        EnsureProfileSchema(HeallyDB.profiles[name], classFile)
    end
    local specKey = ns.Compat.GetSpecKey()
    HeallyCharDB.activeProfile = name
    HeallyCharDB.specProfiles[specKey] = name
    return true
end

function Database.CreateProfile(name)
    if not name or name == "" then
        return false
    end
    if HeallyDB.profiles[name] then
        return Database.SetActiveProfile(name)
    end
    HeallyDB.profiles[name] = Database.CreateDefaultProfile(GetPlayerClassFile())
    return Database.SetActiveProfile(name)
end

function Database.CopyProfile(srcName)
    if not srcName or not HeallyDB.profiles[srcName] then
        return false
    end
    local curName = Database.GetActiveProfileName()
    if curName == srcName then
        return false
    end
    HeallyDB.profiles[curName] = DeepCopy(HeallyDB.profiles[srcName])
    EnsureProfileSchema(HeallyDB.profiles[curName], GetPlayerClassFile())
    return true
end

function Database.DeleteProfile(name)
    if not name or not HeallyDB.profiles[name] then
        return false
    end
    local names = Database.GetProfileNames()
    if #names <= 1 then
        return false
    end
    HeallyDB.profiles[name] = nil
    if Database.GetActiveProfileName() == name then
        local remaining = Database.GetProfileNames()
        Database.SetActiveProfile(remaining[1])
    end
    return true
end

function Database.ApplyClassPreset()
    local prof = Database.GetProfile()
    local classFile = GetPlayerClassFile()
    prof.bindings = BuildPresetBindings(classFile)
    return true
end

function Database.ResetActiveProfile()
    local curName = Database.GetActiveProfileName()
    HeallyDB.profiles[curName] = Database.CreateDefaultProfile(GetPlayerClassFile())
    return true
end

function Database.UpsertBinding(bindingData)
    local prof = Database.GetProfile()
    local b = DeepCopy(bindingData)
    b.mods = Database.NormalizeMods(b.mods)
    local targetCombo = Database.NormalizeComboKey(b.key, b.mods)

    -- Replace existing by ID or by matching combo key
    local replacedIndex = nil
    for i = #prof.bindings, 1, -1 do
        local existing = prof.bindings[i]
        if (b.id and existing.id == b.id) or (Database.NormalizeComboKey(existing.key, existing.mods) == targetCombo) then
            if not replacedIndex then
                replacedIndex = i
            else
                table.remove(prof.bindings, i)
                if replacedIndex > i then
                    replacedIndex = replacedIndex - 1
                end
            end
        end
    end

    if not b.id then
        prof.nextBindingSeq = (prof.nextBindingSeq or 100) + 1
        b.id = "b_" .. tostring(prof.nextBindingSeq)
    end

    if replacedIndex then
        prof.bindings[replacedIndex] = b
    else
        prof.bindings[#prof.bindings + 1] = b
    end
    return b
end

function Database.RemoveBinding(bindingId)
    local prof = Database.GetProfile()
    for i = 1, #prof.bindings do
        if prof.bindings[i].id == bindingId then
            table.remove(prof.bindings, i)
            return true
        end
    end
    return false
end

function Database.MatchesAction(b, spec)
    if not b or not spec or b.actionType ~= spec.actionType then
        return false
    end
    local act = spec.actionType
    if act == "heal_tier" then
        return b.spellKey == spec.spellKey and (b.tier or "EFFICIENT") == (spec.tier or "EFFICIENT")
    elseif act == "dispel" then
        return (b.dispelMode or "PRIMARY") == (spec.dispelMode or "PRIMARY")
    elseif act == "buff" then
        local bm = b.buffMode or "SINGLE"
        local sm = spec.buffMode or "SINGLE"
        if bm ~= sm then
            return false
        end
        if sm == "SMART_BUFF" then
            return true
        end
        return b.buffKey == spec.buffKey
    elseif act == "target" or act == "menu" then
        return true
    elseif act == "spell" then
        if spec.spellID and b.spellID == spec.spellID then
            return true
        end
        if spec.spellName and b.spellName == spec.spellName then
            return true
        end
        return false
    elseif act == "macro" then
        return spec.id ~= nil and b.id == spec.id
    end
    return false
end

function Database.FindBindingForAction(spec)
    local prof = Database.GetProfile()
    local bindings = prof.bindings or {}
    for i = 1, #bindings do
        if Database.MatchesAction(bindings[i], spec) then
            return bindings[i]
        end
    end
    return nil
end

function Database.UnbindAction(spec)
    local prof = Database.GetProfile()
    local bindings = prof.bindings or {}
    local removed = false
    for i = #bindings, 1, -1 do
        if Database.MatchesAction(bindings[i], spec) then
            table.remove(bindings, i)
            removed = true
        end
    end
    return removed
end

function Database.BindAction(spec, key, mods)
    local existing = Database.FindBindingForAction(spec)
    local keepId = existing and existing.id or nil
    Database.UnbindAction(spec)
    local payload = DeepCopy(spec)
    payload.id = keepId
    payload.key = key
    payload.mods = Database.NormalizeMods(mods)
    return Database.UpsertBinding(payload)
end
