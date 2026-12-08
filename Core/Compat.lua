local ADDON_NAME, ns = ...
Heally = ns

local Compat = {}
ns.Compat = Compat

local PLAYER_BANK = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
local MANA_POWER_TYPE = Enum and Enum.PowerType and Enum.PowerType.Mana or 0

function Compat.IsSecret(val)
    if issecretvalue then
        return issecretvalue(val) and true or false
    end
    return false
end

function Compat.SafeNumber(val)
    if val == nil or Compat.IsSecret(val) then
        return nil
    end
    if type(val) ~= "number" then
        return nil
    end
    return val
end

function Compat.SafeString(val)
    if val == nil or Compat.IsSecret(val) then
        return nil
    end
    if type(val) ~= "string" then
        return nil
    end
    return val
end

function Compat.GetSpellInfo(spellIDOrName)
    if not spellIDOrName then
        return nil
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spellIDOrName)
        if info then
            return {
                name = info.name,
                iconID = info.iconID or info.originalIconID,
                castTime = info.castTime or 0,
                minRange = info.minRange or 0,
                maxRange = info.maxRange or 0,
                spellID = info.spellID,
            }
        end
    end
    return nil
end

function Compat.GetSpellName(spellID)
    if not spellID then
        return nil
    end
    if C_Spell and C_Spell.GetSpellName then
        local name = C_Spell.GetSpellName(spellID)
        if name and name ~= "" then
            return name
        end
    end
    local info = Compat.GetSpellInfo(spellID)
    return info and info.name or nil
end

function Compat.GetSpellSubtext(spellID)
    if not spellID then
        return nil
    end
    if C_Spell and C_Spell.GetSpellSubtext then
        local subtext = C_Spell.GetSpellSubtext(spellID)
        if subtext and subtext ~= "" then
            return subtext
        end
        if C_Spell.RequestLoadSpellData then
            C_Spell.RequestLoadSpellData(spellID)
        end
    end
    return nil
end

function Compat.GetSpellManaCost(spellID)
    if not spellID or not C_Spell or not C_Spell.GetSpellPowerCost then
        return 0
    end
    local costs = C_Spell.GetSpellPowerCost(spellID)
    if type(costs) == "table" then
        for i = 1, #costs do
            local entry = costs[i]
            if entry and (entry.type == MANA_POWER_TYPE or entry.name == "MANA") then
                local cost = Compat.SafeNumber(entry.cost) or Compat.SafeNumber(entry.minCost)
                if cost and cost > 0 then
                    return cost
                end
            end
        end
    end
    return 0
end

function Compat.IsSpellKnown(spellID)
    if not spellID then
        return false
    end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        if C_SpellBook.IsSpellKnown(spellID) then
            return true
        end
    end
    if IsPlayerSpell and IsPlayerSpell(spellID) then
        return true
    end
    if IsSpellKnown and IsSpellKnown(spellID) then
        return true
    end
    return false
end

function Compat.GetSpellBookSkillLineCount()
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines then
        return C_SpellBook.GetNumSpellBookSkillLines() or 0
    end
    return 0
end

function Compat.GetSpellBookSkillLineInfo(index)
    if C_SpellBook and C_SpellBook.GetSpellBookSkillLineInfo then
        return C_SpellBook.GetSpellBookSkillLineInfo(index)
    end
    return nil
end

function Compat.GetSpellBookItemInfo(slot, bank)
    if C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
        return C_SpellBook.GetSpellBookItemInfo(slot, bank or PLAYER_BANK)
    end
    return nil
end

function Compat.GetSpellBookItemName(slot, bank)
    if C_SpellBook and C_SpellBook.GetSpellBookItemName then
        return C_SpellBook.GetSpellBookItemName(slot, bank or PLAYER_BANK)
    end
    return nil
end

function Compat.GetAuraDataByIndex(unit, index, filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        return C_UnitAuras.GetAuraDataByIndex(unit, index, filter)
    end
    return nil
end

function Compat.GetSpellBonusHealing()
    if GetSpellBonusHealing then
        local val = Compat.SafeNumber(GetSpellBonusHealing())
        if val then
            return val
        end
    end
    if GetSpellBonusDamage then
        local val = Compat.SafeNumber(GetSpellBonusDamage(2))
        if val then
            return val
        end
    end
    return 0
end

function Compat.GetUnitHealthInfo(unit)
    if not unit or not UnitExists(unit) then
        return nil, nil, nil
    end
    local hp = Compat.SafeNumber(UnitHealth(unit))
    local maxHP = Compat.SafeNumber(UnitHealthMax(unit))
    local missing = nil
    if UnitHealthMissing then
        missing = Compat.SafeNumber(UnitHealthMissing(unit))
    end
    if missing == nil and hp ~= nil and maxHP ~= nil then
        missing = math.max(0, maxHP - hp)
    end
    if hp == nil or maxHP == nil or missing == nil then
        return nil, nil, nil
    end
    return hp, maxHP, missing
end

function Compat.GetPlayerMana()
    local cur = Compat.SafeNumber(UnitPower("player", MANA_POWER_TYPE))
    local maxP = Compat.SafeNumber(UnitPowerMax("player", MANA_POWER_TYPE))
    return cur, maxP
end

local function CleanNumberStr(numStr)
    if not numStr then
        return nil
    end
    -- Remove thousands separators (1,234 or 1.234) when followed by 3 digits
    local cleaned = numStr:gsub("(%d)[%.,](%d%d%d)", "%1%2")
    cleaned = cleaned:gsub(",", ".")
    return tonumber(cleaned)
end

function Compat.ParseTooltipHealValues(spellID)
    if not spellID or not C_TooltipInfo or not C_TooltipInfo.GetSpellByID then
        return nil
    end
    local tip = C_TooltipInfo.GetSpellByID(spellID)
    if not tip or not tip.lines then
        return nil
    end

    for i = 1, #tip.lines do
        local line = tip.lines[i]
        local text = line and line.leftText
        if text and not Compat.IsSecret(text) then
            local lower = text:lower()
            local looksLikeHeal = lower:find("heal") or lower:find("cura") or lower:find("sana")
                or lower:find("restor") or lower:find("absorb") or lower:find("shield") or lower:find("escudo")
            if looksLikeHeal then
                local a, b = text:match("([%d][%d%.,]*)%s+to%s+([%d][%d%.,]*)")
                if not a then
                    a, b = text:match("([%d][%d%.,]*)%s+a%s+([%d][%d%.,]*)")
                end
                if not a then
                    a, b = text:match("([%d][%d%.,]*)%s*%-%s*([%d][%d%.,]*)")
                end
                if a and b then
                    local na, nb = CleanNumberStr(a), CleanNumberStr(b)
                    if na and nb and na > 0 and nb >= na then
                        return (na + nb) * 0.5
                    end
                end
                local single = text:match("([%d][%d%.,]*)")
                if single then
                    local nsVal = CleanNumberStr(single)
                    if nsVal and nsVal >= 15 then
                        return nsVal
                    end
                end
            end
        end
    end
    return nil
end

function Compat.GetSpecKey()
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecialization then
        local specIdx = C_SpecializationInfo.GetSpecialization()
        if specIdx and C_SpecializationInfo.GetSpecializationInfo then
            local _, name = C_SpecializationInfo.GetSpecializationInfo(specIdx)
            if name and name ~= "" then
                return name
            end
        end
    elseif GetSpecialization then
        local specIdx = GetSpecialization()
        if specIdx and GetSpecializationInfo then
            local _, name = GetSpecializationInfo(specIdx)
            if name and name ~= "" then
                return name
            end
        end
    end
    return "Default"
end

function Compat.FormatCastString(spellName, subtext)
    if not spellName or spellName == "" then
        return nil
    end
    if subtext and subtext ~= "" then
        return spellName .. "(" .. subtext .. ")"
    end
    return spellName
end
