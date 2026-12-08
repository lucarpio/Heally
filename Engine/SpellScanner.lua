local _, ns = ...

local Compat = ns.Compat
local Data = ns.Data

local Scanner = {
    spellbookSpells = {},     -- array of { spellID, name, subtext, iconID, castSpec, isPassive }
    spellbookByID = {},       -- spellID -> entry
    spellbookByName = {},     -- localizedName -> array of entries
    learnedHealRanks = {},    -- spellKey -> array of rank entries (sorted ascending by rank/spellID)
    learnedDispels = {},      -- MAGIC/DISEASE/POISON/CURSE/PRIMARY/SECONDARY -> entry
    learnedBuffs = {},        -- buffKey -> { key, single = entry, group = entry, auraIDs = {...}, manaOnly = bool }
    learnedUtilities = {},    -- ordered array of { key, spellID, name, subtext, iconID, castSpec }
}
ns.Scanner = Scanner

local PLAYER_BANK = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0

local function ExtractNumericRank(subtext)
    if not subtext or subtext == "" then
        return nil
    end
    local num = subtext:match("(%d+)")
    return num and tonumber(num) or nil
end

local function AddSpellbookEntry(spellID, name, subtext, iconID, isPassive)
    if not spellID or Scanner.spellbookByID[spellID] then
        return
    end
    if not name or name == "" then
        name = Compat.GetSpellName(spellID)
    end
    if not name or name == "" then
        return
    end
    if subtext == nil then
        subtext = Compat.GetSpellSubtext(spellID)
    end
    if not iconID then
        local info = Compat.GetSpellInfo(spellID)
        iconID = info and info.iconID or nil
    end

    local entry = {
        spellID = spellID,
        name = name,
        subtext = subtext or "",
        rankNum = ExtractNumericRank(subtext),
        iconID = iconID or 134400,
        castSpec = Compat.FormatCastString(name, subtext),
        isPassive = isPassive and true or false,
    }

    Scanner.spellbookByID[spellID] = entry
    Scanner.spellbookSpells[#Scanner.spellbookSpells + 1] = entry
    Scanner.spellbookByName[name] = Scanner.spellbookByName[name] or {}
    local byName = Scanner.spellbookByName[name]
    byName[#byName + 1] = entry
end

local function ScanLiveSpellBook()
    local numLines = Compat.GetSpellBookSkillLineCount()
    for lineIdx = 1, numLines do
        local lineInfo = Compat.GetSpellBookSkillLineInfo(lineIdx)
        if lineInfo and not lineInfo.shouldHide and not lineInfo.offSpecID then
            local offset = lineInfo.itemIndexOffset or 0
            local count = lineInfo.numSpellBookItems or 0
            for slot = offset + 1, offset + count do
                local itemInfo = Compat.GetSpellBookItemInfo(slot, PLAYER_BANK)
                if itemInfo and itemInfo.spellID then
                    local isPassive = itemInfo.isPassive
                    local itemType = itemInfo.itemType
                    local isSpell = (not Enum or not Enum.SpellBookItemType)
                        or (itemType == Enum.SpellBookItemType.Spell)
                        or (itemType == Enum.SpellBookItemType.FutureSpell and false)
                    if isSpell and not isPassive then
                        local sbName, sbSubtext = Compat.GetSpellBookItemName(slot, PLAYER_BANK)
                        local info = Compat.GetSpellInfo(itemInfo.spellID)
                        local name = (sbName and sbName ~= "" and sbName) or (info and info.name)
                        local subtext = (sbSubtext and sbSubtext ~= "" and sbSubtext) or Compat.GetSpellSubtext(itemInfo.spellID)
                        AddSpellbookEntry(itemInfo.spellID, name, subtext, itemInfo.iconID or (info and info.iconID), false)
                    end
                end
            end
        end
    end
end

local function ScanKnownTableIDs(classFile)
    local heals = Data.Heals[classFile] or {}
    for i = 1, #heals do
        local spellDef = heals[i]
        for r = 1, #spellDef.ranks do
            local rInfo = spellDef.ranks[r]
            if Compat.IsSpellKnown(rInfo.spellID) then
                local info = Compat.GetSpellInfo(rInfo.spellID)
                local subtext = Compat.GetSpellSubtext(rInfo.spellID)
                if (not subtext or subtext == "") and rInfo.rank then
                    -- Keep nil/empty if client doesn't provide subtext, unless spell has multiple ranks
                    subtext = Compat.GetSpellSubtext(rInfo.spellID)
                end
                AddSpellbookEntry(rInfo.spellID, info and info.name, subtext, info and info.iconID, false)
            end
        end
    end

    local dispels = Data.Dispels[classFile]
    if dispels then
        for _, dtype in ipairs({ "MAGIC", "DISEASE", "POISON", "CURSE" }) do
            local list = dispels[dtype]
            if list then
                for i = 1, #list do
                    local sid = list[i]
                    if Compat.IsSpellKnown(sid) then
                        local info = Compat.GetSpellInfo(sid)
                        AddSpellbookEntry(sid, info and info.name, Compat.GetSpellSubtext(sid), info and info.iconID, false)
                    end
                end
            end
        end
    end

    local buffs = Data.Buffs[classFile] or {}
    for i = 1, #buffs do
        local b = buffs[i]
        for _, sid in ipairs(b.singleIDs or {}) do
            if Compat.IsSpellKnown(sid) then
                local info = Compat.GetSpellInfo(sid)
                AddSpellbookEntry(sid, info and info.name, Compat.GetSpellSubtext(sid), info and info.iconID, false)
            end
        end
        for _, sid in ipairs(b.groupIDs or {}) do
            if Compat.IsSpellKnown(sid) then
                local info = Compat.GetSpellInfo(sid)
                AddSpellbookEntry(sid, info and info.name, Compat.GetSpellSubtext(sid), info and info.iconID, false)
            end
        end
    end

    local utils = Data.Utilities[classFile] or {}
    for i = 1, #utils do
        local sid = utils[i]
        if Compat.IsSpellKnown(sid) then
            local info = Compat.GetSpellInfo(sid)
            AddSpellbookEntry(sid, info and info.name, Compat.GetSpellSubtext(sid), info and info.iconID, false)
        end
    end

    local utilGroups = Data.UtilityGroups and Data.UtilityGroups[classFile] or {}
    for i = 1, #utilGroups do
        for _, sid in ipairs(utilGroups[i].spellIDs or {}) do
            if Compat.IsSpellKnown(sid) then
                local info = Compat.GetSpellInfo(sid)
                AddSpellbookEntry(sid, info and info.name, Compat.GetSpellSubtext(sid), info and info.iconID, false)
            end
        end
    end
end

local function BuildLearnedHeals(classFile)
    local heals = Data.Heals[classFile] or {}
    for i = 1, #heals do
        local spellDef = heals[i]
        local rankEntries = {}
        local seenSpellID = {}
        local baseLocalizedName = nil

        -- Find localized name from any rank ID in table
        for r = 1, #spellDef.ranks do
            local rInfo = spellDef.ranks[r]
            local name = Compat.GetSpellName(rInfo.spellID)
            if name and name ~= "" then
                baseLocalizedName = name
                break
            end
        end

        -- 1) Add known ranks from static table
        for r = 1, #spellDef.ranks do
            local rInfo = spellDef.ranks[r]
            if Scanner.spellbookByID[rInfo.spellID] or Compat.IsSpellKnown(rInfo.spellID) then
                local sb = Scanner.spellbookByID[rInfo.spellID]
                local name = (sb and sb.name) or Compat.GetSpellName(rInfo.spellID) or spellDef.key
                local subtext = (sb and sb.subtext) or Compat.GetSpellSubtext(rInfo.spellID) or ""
                local iconID = (sb and sb.iconID) or (Compat.GetSpellInfo(rInfo.spellID) or {}).iconID or 135907
                seenSpellID[rInfo.spellID] = true
                rankEntries[#rankEntries + 1] = {
                    spellKey = spellDef.key,
                    rank = rInfo.rank,
                    spellID = rInfo.spellID,
                    level = rInfo.level,
                    minHeal = rInfo.minHeal,
                    maxHeal = rInfo.maxHeal,
                    mana = rInfo.mana,
                    coeff = spellDef.coeff,
                    kind = spellDef.kind,
                    name = name,
                    subtext = subtext,
                    iconID = iconID,
                    castSpec = Compat.FormatCastString(name, subtext),
                }
            end
        end

        -- 2) Discover any extra WoW Forever custom ranks in Spellbook sharing the same localized spell name
        if baseLocalizedName and Scanner.spellbookByName[baseLocalizedName] then
            for _, sb in ipairs(Scanner.spellbookByName[baseLocalizedName]) do
                if not seenSpellID[sb.spellID] then
                    seenSpellID[sb.spellID] = true
                    local rankNum = sb.rankNum or (#rankEntries + 1)
                    local playerLvl = UnitLevel("player") or 60
                    rankEntries[#rankEntries + 1] = {
                        spellKey = spellDef.key,
                        rank = rankNum,
                        spellID = sb.spellID,
                        level = playerLvl,
                        minHeal = nil,
                        maxHeal = nil,
                        mana = Compat.GetSpellManaCost(sb.spellID),
                        coeff = spellDef.coeff,
                        kind = spellDef.kind,
                        name = sb.name,
                        subtext = sb.subtext,
                        iconID = sb.iconID,
                        castSpec = sb.castSpec,
                    }
                end
            end
        end

        table.sort(rankEntries, function(a, b)
            if a.rank ~= b.rank then
                return a.rank < b.rank
            end
            return a.spellID < b.spellID
        end)

        if #rankEntries > 0 then
            Scanner.learnedHealRanks[spellDef.key] = rankEntries
        end
    end
end

local function BuildLearnedDispels(classFile)
    local dispels = Data.Dispels[classFile]
    if not dispels then
        return
    end

    local types = { "MAGIC", "DISEASE", "POISON", "CURSE" }
    for i = 1, #types do
        local dtype = types[i]
        local list = dispels[dtype]
        if list then
            for j = 1, #list do
                local sid = list[j]
                if Scanner.spellbookByID[sid] or Compat.IsSpellKnown(sid) then
                    local sb = Scanner.spellbookByID[sid]
                    local info = Compat.GetSpellInfo(sid)
                    local name = (sb and sb.name) or (info and info.name)
                    if name and name ~= "" then
                        local subtext = (sb and sb.subtext) or Compat.GetSpellSubtext(sid) or ""
                        Scanner.learnedDispels[dtype] = {
                            dispelType = dtype,
                            spellID = sid,
                            name = name,
                            subtext = subtext,
                            iconID = (sb and sb.iconID) or (info and info.iconID) or 135894,
                            castSpec = Compat.FormatCastString(name, subtext),
                        }
                        break
                    end
                end
            end
        end
    end

    for _, dtype in ipairs(dispels.primaryTypes or {}) do
        if Scanner.learnedDispels[dtype] then
            Scanner.learnedDispels.PRIMARY = Scanner.learnedDispels[dtype]
            break
        end
    end

    for _, dtype in ipairs(dispels.secondaryTypes or {}) do
        if Scanner.learnedDispels[dtype] then
            local primary = Scanner.learnedDispels.PRIMARY
            if not primary or Scanner.learnedDispels[dtype].spellID ~= primary.spellID then
                Scanner.learnedDispels.SECONDARY = Scanner.learnedDispels[dtype]
                break
            end
        end
    end
end

local function PickHighestKnownBuff(idList)
    if not idList then
        return nil
    end
    for i = 1, #idList do
        local sid = idList[i]
        if Scanner.spellbookByID[sid] or Compat.IsSpellKnown(sid) then
            local sb = Scanner.spellbookByID[sid]
            local info = Compat.GetSpellInfo(sid)
            local name = (sb and sb.name) or (info and info.name)
            if name and name ~= "" then
                local subtext = (sb and sb.subtext) or Compat.GetSpellSubtext(sid) or ""
                return {
                    spellID = sid,
                    name = name,
                    subtext = subtext,
                    iconID = (sb and sb.iconID) or (info and info.iconID) or 135987,
                    castSpec = Compat.FormatCastString(name, subtext),
                }
            end
        end
    end
    return nil
end

local function BuildLearnedBuffs(classFile)
    local buffs = Data.Buffs[classFile] or {}
    for i = 1, #buffs do
        local b = buffs[i]
        local single = PickHighestKnownBuff(b.singleIDs)
        local group = PickHighestKnownBuff(b.groupIDs)
        if single or group then
            local auraIDs = {}
            local auraNames = {}
            for _, sid in ipairs(b.auraIDs or {}) do
                auraIDs[sid] = true
                local nm = Compat.GetSpellName(sid)
                if nm and nm ~= "" then
                    auraNames[nm] = true
                end
            end
            if single and single.name then auraNames[single.name] = true end
            if group and group.name then auraNames[group.name] = true end

            Scanner.learnedBuffs[b.key] = {
                key = b.key,
                single = single or group,
                group = group,
                auraIDs = auraIDs,
                auraNames = auraNames,
                manaOnly = b.manaOnly and true or false,
                displayName = (single and single.name) or (group and group.name) or b.key,
            }
        end
    end
end

local function BuildLearnedUtilities(classFile)
    local groups = Data.UtilityGroups and Data.UtilityGroups[classFile] or {}
    for i = 1, #groups do
        local grp = groups[i]
        local best = PickHighestKnownBuff(grp.spellIDs)
        if best then
            best.key = grp.key
            Scanner.learnedUtilities[#Scanner.learnedUtilities + 1] = best
        end
    end
end

function Scanner.GetHealSpellDisplayName(spellKey)
    local ranks = Scanner.learnedHealRanks[spellKey]
    if ranks and ranks[1] and ranks[1].name then
        return ranks[1].name
    end
    local _, classFile = UnitClass("player")
    local heals = Data.Heals[classFile] or {}
    for i = 1, #heals do
        if heals[i].key == spellKey and heals[i].ranks[1] then
            return Compat.GetSpellName(heals[i].ranks[1].spellID) or spellKey
        end
    end
    return spellKey
end

function Scanner.GetBuffDisplayName(buffKey)
    local learned = Scanner.learnedBuffs[buffKey]
    if learned then
        return learned.displayName
    end
    local _, classFile = UnitClass("player")
    local buffs = Data.Buffs[classFile] or {}
    for i = 1, #buffs do
        if buffs[i].key == buffKey and buffs[i].singleIDs[1] then
            return Compat.GetSpellName(buffs[i].singleIDs[1]) or buffKey
        end
    end
    return buffKey
end

function Scanner.Rescan()
    Scanner.spellbookSpells = {}
    Scanner.spellbookByID = {}
    Scanner.spellbookByName = {}
    Scanner.learnedHealRanks = {}
    Scanner.learnedDispels = {}
    Scanner.learnedBuffs = {}
    Scanner.learnedUtilities = {}

    local _, classFile = UnitClass("player")
    classFile = classFile or "PRIEST"

    ScanLiveSpellBook()
    ScanKnownTableIDs(classFile)

    table.sort(Scanner.spellbookSpells, function(a, b)
        if a.name ~= b.name then
            return a.name < b.name
        end
        return (a.rankNum or 0) < (b.rankNum or 0)
    end)

    BuildLearnedHeals(classFile)
    BuildLearnedDispels(classFile)
    BuildLearnedBuffs(classFile)
    BuildLearnedUtilities(classFile)
end
