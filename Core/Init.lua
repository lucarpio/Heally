local ADDON_NAME, ns = ...

local Compat = ns.Compat
local Database = ns.Database
local Scanner = ns.Scanner
local Downrank = ns.Downrank
local ClickCast = ns.ClickCast

local eventFrame = CreateFrame("Frame", "HeallyEventFrame")
local hoverThrottleElapsed = 0
local pendingRefreshTimer = nil

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff44d6ff[Heally]|r " .. tostring(msg))
end

function ns.RefreshAll(announce)
    Scanner.Rescan()
    Downrank.Recalculate()
    ClickCast.Rebuild()
    if ns.MinimapButton and ns.MinimapButton.UpdateVisibility then
        ns.MinimapButton.UpdateVisibility()
    end
    if ns.ConfigFrame and ns.ConfigFrame.RefreshIfShown then
        ns.ConfigFrame.RefreshIfShown()
    end
    if announce then
        ns.Print(ns.L.RECALC_DONE_MSG)
    end
    if ClickCast.pendingRebuild and InCombatLockdown() then
        ns.Print(ns.L.COMBAT_DEFER_MSG)
    end
end

local function ScheduleRefresh()
    if pendingRefreshTimer then
        return
    end
    pendingRefreshTimer = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.15, function()
            pendingRefreshTimer = nil
            ns.RefreshAll(false)
        end)
    else
        pendingRefreshTimer = nil
        ns.RefreshAll(false)
    end
end

local function SafeRegister(ev)
    pcall(eventFrame.RegisterEvent, eventFrame, ev)
end

SafeRegister("ADDON_LOADED")
SafeRegister("PLAYER_LOGIN")
SafeRegister("PLAYER_ENTERING_WORLD")
SafeRegister("GROUP_ROSTER_UPDATE")
SafeRegister("SPELLS_CHANGED")
SafeRegister("LEARNED_SPELL_IN_TAB")
SafeRegister("UNIT_STATS")
SafeRegister("PLAYER_EQUIPMENT_CHANGED")
SafeRegister("PLAYER_LEVEL_UP")
SafeRegister("PLAYER_TALENT_UPDATE")
SafeRegister("TRAIT_CONFIG_UPDATED")
SafeRegister("PLAYER_SPECIALIZATION_CHANGED")
SafeRegister("PLAYER_REGEN_ENABLED")
SafeRegister("UNIT_AURA")
SafeRegister("UNIT_HEALTH")
SafeRegister("UNIT_POWER_UPDATE")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        Database.Init()
    elseif event == "PLAYER_LOGIN" then
        Database.Init()
        ClickCast.InitHooks()
        ns.Tooltip.Init()
        ns.MinimapButton.Init()
        ns.ConfigFrame.RegisterBlizzardOptions()
        ns.RefreshAll(false)
        if C_Timer and C_Timer.After then
            C_Timer.After(1.0, function()
                if not InCombatLockdown() then
                    ClickCast.DiscoverFrames()
                    ClickCast.Rebuild()
                else
                    ClickCast.pendingRebuild = true
                end
            end)
        end
        ns.Print(string.format(ns.L.LOADED_MSG, Database.GetActiveProfileName()))
    elseif event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE" then
        if not InCombatLockdown() then
            ClickCast.DiscoverFrames()
            ClickCast.Rebuild()
        else
            ClickCast.pendingRebuild = true
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if ClickCast.pendingRebuild then
            ClickCast.Rebuild()
        end
        if ClickCast.hoveredUnit then
            ClickCast.RefreshHoverSmartBindings(ClickCast.hoveredUnit)
        end
    elseif event == "SPELLS_CHANGED"
        or event == "LEARNED_SPELL_IN_TAB"
        or event == "UNIT_STATS"
        or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "PLAYER_LEVEL_UP"
        or event == "PLAYER_TALENT_UPDATE"
        or event == "TRAIT_CONFIG_UPDATED"
        or event == "PLAYER_SPECIALIZATION_CHANGED" then
        if event == "UNIT_STATS" and arg1 ~= "player" then
            return
        end
        ScheduleRefresh()
    elseif event == "UNIT_AURA" or event == "UNIT_HEALTH" or event == "UNIT_POWER_UPDATE" then
        if not InCombatLockdown() and ClickCast.hoveredUnit and (arg1 == ClickCast.hoveredUnit or arg1 == "player") then
            local now = GetTime and GetTime() or 0
            if now - hoverThrottleElapsed >= 0.08 then
                hoverThrottleElapsed = now
                ClickCast.RefreshHoverSmartBindings(ClickCast.hoveredUnit)
            end
        end
    end
end)

local function PrintDebugInfo()
    local L = ns.L
    ns.Print(L.DEBUG_HEADER)
    ns.Print(string.format("Profile: %s | Frames: %d | +Healing: %d | Lvl: %d",
        Database.GetActiveProfileName(),
        ClickCast.GetRegisteredFrameCount(),
        Downrank.lastBonusHealing or 0,
        Downrank.lastPlayerLevel or 0
    ))
    for spellKey, calc in pairs(Downrank.calculated) do
        local t = calc.tiers
        ns.Print(string.format("  %s -> LOW: R%d (%dm, %d heal) | HPM: R%d (%dm, %d heal) | MAX: R%d (%dm, %d heal)",
            Scanner.GetHealSpellDisplayName(spellKey),
            t.LOW.rank, t.LOW.manaCost, math.floor(t.LOW.effectiveHeal + 0.5),
            t.EFFICIENT.rank, t.EFFICIENT.manaCost, math.floor(t.EFFICIENT.effectiveHeal + 0.5),
            t.MAX.rank, t.MAX.manaCost, math.floor(t.MAX.effectiveHeal + 0.5)
        ))
    end
    local dList = {}
    for _, dtype in ipairs({ "MAGIC", "DISEASE", "POISON", "CURSE" }) do
        local d = Scanner.learnedDispels[dtype]
        if d then
            dList[#dList + 1] = dtype .. "=" .. d.name
        end
    end
    ns.Print("Dispels: " .. (#dList > 0 and table.concat(dList, ", ") or L.DISPEL_NONE))

    local frameNames = ClickCast.GetRegisteredFrameNames(12)
    ns.Print("Registered Frames: " .. (#frameNames > 0 and table.concat(frameNames, ", ") or "none"))

    local prof = Database.GetProfile()
    local bindings = prof.bindings or {}
    ns.Print("Bindings (" .. #bindings .. "):")
    for i = 1, #bindings do
        local b = bindings[i]
        local combo = Database.FormatComboDisplay(b.key, b.mods)
        local resolved = ClickCast.ResolveBindingCast(b, nil, false)
        if resolved then
            local detail
            if resolved.kind == "spell" then
                local modeTag = resolved.useSpellID and ("ID:" .. tostring(resolved.spellID)) or "NAME"
                detail = string.format("[%s] %s (ID %s)", modeTag, tostring(resolved.spellName or resolved.castSpec), tostring(resolved.spellID or "?"))
            else
                detail = resolved.castSpec or resolved.label or resolved.kind
            end
            ns.Print("  " .. combo .. " -> " .. tostring(detail))
        else
            ns.Print("  " .. combo .. " -> " .. L.NOT_LEARNED)
        end
    end
end

SLASH_HEALLY1 = "/heally"
SLASH_HEALLY2 = "/hl"
SlashCmdList["HEALLY"] = function(msg)
    local cmd = string.lower((msg or ""):match("^%s*(.-)%s*$"))
    if cmd == "recalc" then
        ns.RefreshAll(true)
    elseif cmd == "preset" then
        Database.ApplyClassPreset()
        ns.RefreshAll(false)
        local _, classFile = UnitClass("player")
        ns.Print(string.format(ns.L.PRESET_APPLIED_MSG, classFile or "Class"))
    elseif cmd == "reset" then
        Database.ResetActiveProfile()
        ns.RefreshAll(false)
        ns.Print(ns.L.RESET_DONE_MSG)
    elseif cmd == "debug" then
        PrintDebugInfo()
    else
        ns.ConfigFrame.Toggle()
    end
end
