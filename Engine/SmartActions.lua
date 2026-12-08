local _, ns = ...

local Compat = ns.Compat
local Scanner = ns.Scanner

local SmartActions = {}
ns.SmartActions = SmartActions

local DISPEL_PRIORITY = { "MAGIC", "POISON", "DISEASE", "CURSE" }
local MANA_CLASSES = {
    PRIEST = true,
    PALADIN = true,
    DRUID = true,
    SHAMAN = true,
    MAGE = true,
    WARLOCK = true,
    HUNTER = true,
}

function SmartActions.GetDefaultSmartBuffFallback()
    local prof = ns.Database.GetProfile()
    local order = prof.smartBuffOrder or {}
    local enabled = prof.smartBuffEnabled or {}
    for i = 1, #order do
        local bKey = order[i]
        if enabled[bKey] and Scanner.learnedBuffs[bKey] then
            return bKey
        end
    end
    for i = 1, #order do
        local bKey = order[i]
        if Scanner.learnedBuffs[bKey] then
            return bKey
        end
    end
    return nil
end

function SmartActions.ResolveDispel(mode, combatFallback)
    local learned = Scanner.learnedDispels
    if mode == "SMART_DISPEL" then
        mode = combatFallback or "PRIMARY"
    end
    if mode == "NONE" then
        return nil
    end
    if mode == "PRIMARY" then
        return learned.PRIMARY
    elseif mode == "SECONDARY" then
        return learned.SECONDARY
    elseif learned[mode] then
        return learned[mode]
    end
    if combatFallback and combatFallback ~= "NONE" and combatFallback ~= mode then
        return SmartActions.ResolveDispel(combatFallback, "NONE")
    end
    return nil
end

function SmartActions.InspectUnitForSmartDispel(unit, combatFallback)
    local fallbackEntry = SmartActions.ResolveDispel(combatFallback or "PRIMARY", "NONE")
    if InCombatLockdown() or not unit or not UnitExists(unit) or not UnitIsFriend("player", unit) then
        if fallbackEntry then
            return fallbackEntry, nil, true
        end
        return nil, nil, true
    end

    local foundByType = {}
    for i = 1, 40 do
        local aura = Compat.GetAuraDataByIndex(unit, i, "HARMFUL")
        if not aura then
            break
        end
        if not Compat.IsSecret(aura.dispelName) and type(aura.dispelName) == "string" and aura.dispelName ~= "" then
            local dtype = string.upper(aura.dispelName)
            if Scanner.learnedDispels[dtype] and not foundByType[dtype] then
                foundByType[dtype] = Scanner.learnedDispels[dtype]
            end
        end
    end

    for i = 1, #DISPEL_PRIORITY do
        local dtype = DISPEL_PRIORITY[i]
        if foundByType[dtype] then
            return foundByType[dtype], dtype, false
        end
    end

    if fallbackEntry then
        return fallbackEntry, nil, true
    end
    return nil, nil, true
end

function SmartActions.ResolveBuff(buffKey, preferGroup)
    if not buffKey then
        return nil
    end
    local entry = Scanner.learnedBuffs[buffKey]
    if not entry then
        return nil
    end
    if preferGroup and IsInGroup() and entry.group then
        return entry.group
    end
    return entry.single
end

function SmartActions.InspectUnitForSmartBuff(unit, combatFallbackKey)
    local prof = ns.Database.GetProfile()
    local preferGroup = prof.preferGroupBuffs and true or false
    local fbKey = (combatFallbackKey and Scanner.learnedBuffs[combatFallbackKey]) and combatFallbackKey
        or SmartActions.GetDefaultSmartBuffFallback()
    local fallbackEntry = SmartActions.ResolveBuff(fbKey, preferGroup)

    if InCombatLockdown() or not unit or not UnitExists(unit) or not UnitIsFriend("player", unit) then
        return fallbackEntry, true
    end

    local _, unitClass = UnitClass(unit)
    local activeIDs = {}
    local activeNames = {}
    for i = 1, 40 do
        local aura = Compat.GetAuraDataByIndex(unit, i, "HELPFUL")
        if not aura then
            break
        end
        local sid = Compat.SafeNumber(aura.spellId)
        if sid then
            activeIDs[sid] = true
        end
        local aname = Compat.SafeString(aura.name)
        if aname then
            activeNames[aname] = true
        end
    end

    local order = prof.smartBuffOrder or {}
    local enabled = prof.smartBuffEnabled or {}

    for i = 1, #order do
        local bKey = order[i]
        local bInfo = Scanner.learnedBuffs[bKey]
        if enabled[bKey] and bInfo and not (bInfo.manaOnly and unitClass and not MANA_CLASSES[unitClass]) then
            local hasBuff = false
            for sid in pairs(bInfo.auraIDs or {}) do
                if activeIDs[sid] then
                    hasBuff = true
                    break
                end
            end
            if not hasBuff then
                for nm in pairs(bInfo.auraNames or {}) do
                    if activeNames[nm] then
                        hasBuff = true
                        break
                    end
                end
            end
            if not hasBuff then
                local chosen = SmartActions.ResolveBuff(bKey, preferGroup)
                if chosen then
                    return chosen, false
                end
            end
        end
    end

    return fallbackEntry, true
end
