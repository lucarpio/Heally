local _, ns = ...

local Compat = ns.Compat
local Database = ns.Database
local Downrank = ns.Downrank
local SmartActions = ns.SmartActions

local Tooltip = {}
ns.Tooltip = Tooltip

local function HasActionBound(actionType, subField, subValue)
    local prof = Database.GetProfile()
    local bindings = prof.bindings or {}
    for i = 1, #bindings do
        local b = bindings[i]
        if b.actionType == actionType then
            if not subField or b[subField] == subValue then
                return b
            end
        end
    end
    return nil
end

local function AppendUnitHints(tt, unit)
    if InCombatLockdown() or not tt or not unit then
        return
    end
    if Compat.IsSecret(unit) or type(unit) ~= "string" then
        return
    end
    if not UnitExists(unit) or not UnitIsFriend("player", unit) then
        return
    end

    local prof = Database.GetProfile()
    if not prof.showTooltipHint and not prof.showTooltipBinds then
        return
    end

    local L = ns.L
    local added = false

    if prof.showTooltipHint then
        local smartDispelBind = HasActionBound("dispel", "dispelMode", "SMART_DISPEL")
        if smartDispelBind then
            local entry, dtype, isFallback = SmartActions.InspectUnitForSmartDispel(unit, smartDispelBind.combatFallback)
            if entry and not isFallback and dtype then
                tt:AddLine(string.format(L.TT_SMART_DISPEL, entry.name, dtype), 0.4, 0.85, 1.0)
                added = true
            else
                tt:AddLine(L.TT_SMART_DISPEL_CLEAN, 0.55, 0.55, 0.55)
                added = true
            end
        end

        local smartBuffBind = HasActionBound("buff", "buffMode", "SMART_BUFF")
        if smartBuffBind then
            local entry, isAllPresent = SmartActions.InspectUnitForSmartBuff(unit, smartBuffBind.combatFallbackBuffKey)
            if entry and not isAllPresent then
                tt:AddLine(string.format(L.TT_SMART_BUFF, entry.name), 0.45, 1.0, 0.55)
                added = true
            elseif isAllPresent then
                tt:AddLine(L.TT_SMART_BUFF_FULL, 0.55, 0.55, 0.55)
                added = true
            end
        end

        local smartHealBind = HasActionBound("heal_tier", "tier", "SMART_OOC")
        if smartHealBind then
            local entry = Downrank.PickSmartRankOutOfCombat(smartHealBind.spellKey, unit, smartHealBind.combatFallbackTier)
            if entry and entry.castSpec then
                tt:AddLine(string.format(L.TT_SMART_HEAL, entry.castSpec), 1.0, 0.85, 0.35)
                added = true
            end
        end
    end

    if prof.showTooltipBinds then
        local summary = {}
        local bindings = prof.bindings or {}
        for i = 1, #bindings do
            local b = bindings[i]
            local resolved = ns.ClickCast.ResolveBindingCast(b, unit, true)
            if resolved then
                local combo = Database.FormatComboDisplay(b.key, b.mods)
                local label = resolved.castSpec or resolved.label or L["ACT_" .. string.upper(b.actionType)]
                summary[#summary + 1] = combo .. ": " .. label
                if #summary >= 4 then
                    break
                end
            end
        end
        if #summary > 0 then
            tt:AddLine(L.TT_BINDS_HEADER .. " " .. table.concat(summary, " | "), 0.78, 0.82, 0.90, true)
            added = true
        end
    end

    if added then
        tt:Show()
    end
end

function Tooltip.Init()
    if Tooltip._initialized then
        return
    end
    Tooltip._initialized = true

    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt, data)
            if tt ~= GameTooltip then
                return
            end
            local _, unit = tt:GetUnit()
            AppendUnitHints(tt, unit)
        end)
    elseif GameTooltip and GameTooltip.HookScript then
        GameTooltip:HookScript("OnTooltipSetUnit", function(tt)
            local _, unit = tt:GetUnit()
            AppendUnitHints(tt, unit)
        end)
    end
end
