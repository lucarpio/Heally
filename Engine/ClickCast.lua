local _, ns = ...

local Compat = ns.Compat
local Database = ns.Database
local Downrank = ns.Downrank
local SmartActions = ns.SmartActions

local ClickCast = {
    registeredFrames = {},
    pendingFrames = {},
    pendingUnregister = {},
    appliedAttrs = {},   -- frame -> { attrName = true, ... }
    keyButtons = {},     -- index -> SecureActionButton
    rankProxies = {},    -- spellID -> SecureActionButton
    smartBindings = {},  -- active bindings that dynamically adapt out of combat
    pendingRebuild = false,
    hoveredFrame = nil,
    hoveredUnit = nil,
}
ns.ClickCast = ClickCast

-- Central SecureHandlerBaseTemplate frame for hover keyboard/wheel bindings
local HeallyHeader = CreateFrame("Frame", "HeallySecureHeader", UIParent, "SecureHandlerBaseTemplate")
ClickCast.Header = HeallyHeader

local ENTER_SNIPPET = [[
    local unit = self:GetAttribute("unit")
    if (unit == "target" or unit == "focus") and UnitIsFriend and not UnitIsFriend("player", unit) then
        return
    end
    local count = control:GetAttribute("heally_kb_count") or 0
    for i = 1, count do
        local combo = control:GetAttribute("heally_kb_key_" .. i)
        local btnName = control:GetAttribute("heally_kb_btn_" .. i)
        if combo and btnName then
            control:SetBindingClick(true, combo, btnName)
        end
    end
]]

local LEAVE_SNIPPET = [[
    control:ClearBindings()
]]

local function IsMouseButtonKey(key)
    return key == "BUTTON1" or key == "BUTTON2" or key == "BUTTON3" or key == "BUTTON4" or key == "BUTTON5"
end

local function BuildModPrefix(mods)
    local m = Database.NormalizeMods(mods)
    local prefix = ""
    if m.alt then prefix = prefix .. "alt-" end
    if m.ctrl then prefix = prefix .. "ctrl-" end
    if m.shift then prefix = prefix .. "shift-" end
    return prefix
end

local function BuildBindingComboString(key, mods)
    local m = Database.NormalizeMods(mods)
    local parts = {}
    if m.shift then parts[#parts + 1] = "SHIFT" end
    if m.ctrl then parts[#parts + 1] = "CTRL" end
    if m.alt then parts[#parts + 1] = "ALT" end
    parts[#parts + 1] = string.upper(key)
    return table.concat(parts, "-")
end

function ClickCast.ResolveBindingCast(binding, unit, allowSmartOOC)
    local act = binding.actionType
    if act == "target" then
        return { kind = "target" }
    elseif act == "menu" then
        return { kind = "menu" }
    elseif act == "macro" then
        if binding.macroText and binding.macroText ~= "" then
            return { kind = "macro", macroText = binding.macroText, label = binding.label or "Macro" }
        end
        return nil
    elseif act == "spell" then
        local sid = binding.spellID
        local name = binding.spellName
        local subtext = binding.subtext
        if sid and Compat.IsSpellKnown(sid) then
            local liveName = Compat.GetSpellName(sid) or name
            local liveSub = Compat.GetSpellSubtext(sid) or subtext
            local castSpec = Compat.FormatCastString(liveName, liveSub)
            if castSpec then
                local useID = false
                local byName = liveName and ns.Scanner.spellbookByName[liveName]
                if byName and #byName > 1 then
                    local maxEntry = byName[#byName]
                    for i = 1, #byName do
                        if (byName[i].rankNum or 0) > (maxEntry.rankNum or 0) then
                            maxEntry = byName[i]
                        end
                    end
                    useID = (maxEntry.spellID ~= sid)
                end
                return { kind = "spell", castSpec = castSpec, spellName = liveName, subtext = liveSub, spellID = sid, useSpellID = useID }
            end
        elseif name and name ~= "" and ns.Scanner.spellbookByName[name] then
            local entry = ns.Scanner.spellbookByName[name][1]
            if entry then
                return { kind = "spell", castSpec = entry.castSpec, spellName = entry.name, subtext = entry.subtext, spellID = entry.spellID, useSpellID = false }
            end
        end
        return nil
    elseif act == "heal_tier" then
        local tier = binding.tier or "EFFICIENT"
        local entry
        if tier == "SMART_OOC" then
            if allowSmartOOC and unit and not InCombatLockdown() then
                entry = Downrank.PickSmartRankOutOfCombat(binding.spellKey, unit, binding.combatFallbackTier or "EFFICIENT")
            else
                entry = Downrank.ResolveTier(binding.spellKey, binding.combatFallbackTier or "EFFICIENT")
            end
        else
            entry = Downrank.ResolveTier(binding.spellKey, tier, binding.fixedRank)
        end
        if entry and entry.castSpec then
            return {
                kind = "spell",
                castSpec = entry.castSpec,
                spellName = entry.name,
                subtext = entry.subtext,
                spellID = entry.spellID,
                useSpellID = (entry.isMaxRank == false),
                rank = entry.rank,
                effectiveHeal = entry.effectiveHeal,
                manaCost = entry.manaCost,
            }
        end
        return nil
    elseif act == "dispel" then
        local mode = binding.dispelMode or "PRIMARY"
        local entry
        if mode == "SMART_DISPEL" then
            if allowSmartOOC and unit and not InCombatLockdown() then
                entry = SmartActions.InspectUnitForSmartDispel(unit, binding.combatFallback or "PRIMARY")
            else
                entry = SmartActions.ResolveDispel(binding.combatFallback or "PRIMARY", "NONE")
            end
        else
            entry = SmartActions.ResolveDispel(mode, binding.combatFallback or "NONE")
        end
        if entry and entry.castSpec then
            return { kind = "spell", castSpec = entry.castSpec, spellName = entry.name, subtext = entry.subtext, spellID = entry.spellID, useSpellID = false }
        end
        return nil
    elseif act == "buff" then
        local prof = Database.GetProfile()
        local mode = binding.buffMode or "SINGLE"
        local entry
        if mode == "SMART_BUFF" then
            if allowSmartOOC and unit and not InCombatLockdown() then
                entry = SmartActions.InspectUnitForSmartBuff(unit, binding.combatFallbackBuffKey)
            else
                local fbKey = (binding.combatFallbackBuffKey and ns.Scanner.learnedBuffs[binding.combatFallbackBuffKey])
                    and binding.combatFallbackBuffKey or SmartActions.GetDefaultSmartBuffFallback()
                entry = SmartActions.ResolveBuff(fbKey, prof.preferGroupBuffs)
            end
        else
            entry = SmartActions.ResolveBuff(binding.buffKey, prof.preferGroupBuffs)
        end
        if entry and entry.castSpec then
            return { kind = "spell", castSpec = entry.castSpec, spellName = entry.name, subtext = entry.subtext, spellID = entry.spellID, useSpellID = false }
        end
        return nil
    end
    return nil
end

local function SetTrackedAttribute(frame, attrName, value)
    frame:SetAttribute(attrName, value)
    ClickCast.appliedAttrs[frame] = ClickCast.appliedAttrs[frame] or {}
    ClickCast.appliedAttrs[frame][attrName] = true
end

local function ClearFrameAttributes(frame)
    local attrs = ClickCast.appliedAttrs[frame]
    if not attrs then
        return
    end
    for attrName in pairs(attrs) do
        frame:SetAttribute(attrName, nil)
    end
    ClickCast.appliedAttrs[frame] = nil
end

local function IsIgnoredEnemyFrame(frame)
    local unit = (frame.GetAttribute and frame:GetAttribute("unit")) or frame.unit
    if type(unit) == "string" and (unit:match("^boss%d+") or unit:match("^arena%d+")) then
        return true
    end
    local fname = frame.GetName and frame:GetName()
    if type(fname) == "string" and (fname:find("Boss", 1, true) or fname:find("Arena", 1, true)) and not fname:find("ERFFriendlyBoss", 1, true) then
        return true
    end
    return false
end

local function IsMixedHostileFrame(frame)
    local unit = (frame.GetAttribute and frame:GetAttribute("unit")) or frame.unit
    if unit == "target" or unit == "focus" or unit == "targettarget" then
        return true
    end
    local fname = frame.GetName and frame:GetName()
    if type(fname) == "string" then
        if fname:find("TargetFrame", 1, true)
            or fname:find("FocusFrame", 1, true)
            or fname:find("EllesmereUIUnitFrames_Target", 1, true)
            or fname:find("EllesmereUIUnitFrames_Focus", 1, true) then
            return true
        end
    end
    return false
end

local function GetOrCreateRankProxy(spellID)
    local name = "HeallyRankProxy_" .. tostring(spellID)
    if not ClickCast.rankProxies[spellID] and not InCombatLockdown() then
        local p = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
        p:SetSize(1, 1)
        p:SetAlpha(0)
        p:EnableMouse(false)
        p:RegisterForClicks("AnyUp")
        p:SetAttribute("type", "spell")
        p:SetAttribute("type1", "spell")
        p:SetAttribute("spell", tostring(spellID))
        p:SetAttribute("unit", "mouseover")
        p:SetAttribute("useOnKeyDown", false)
        ClickCast.rankProxies[spellID] = p
    end
    return name
end

local function ResolveSpellAttrValue(resolved)
    if resolved.useSpellID and type(resolved.spellID) == "number" and resolved.spellID > 0 then
        return tostring(resolved.spellID)
    end
    return resolved.spellName or resolved.castSpec
end

local function ApplyResolvedToMouseFrame(frame, modPrefix, btnNum, virtualBtn, resolved)
    if IsMixedHostileFrame(frame) then
        if modPrefix == "" and (btnNum == "1" or btnNum == "2") then
            SetTrackedAttribute(frame, "helpbutton" .. btnNum, virtualBtn)
            if resolved.kind == "target" then
                SetTrackedAttribute(frame, "type-" .. virtualBtn, "target")
            elseif resolved.kind == "menu" then
                SetTrackedAttribute(frame, "type-" .. virtualBtn, "togglemenu")
            elseif resolved.kind == "macro" then
                SetTrackedAttribute(frame, "type-" .. virtualBtn, "macro")
                SetTrackedAttribute(frame, "macrotext-" .. virtualBtn, resolved.macroText)
            elseif resolved.kind == "spell" then
                SetTrackedAttribute(frame, "type-" .. virtualBtn, "spell")
                SetTrackedAttribute(frame, "spell-" .. virtualBtn, ResolveSpellAttrValue(resolved))
            end
        else
            local typeAttr = modPrefix .. "type" .. btnNum
            if resolved.kind == "target" then
                SetTrackedAttribute(frame, typeAttr, "macro")
                SetTrackedAttribute(frame, modPrefix .. "macrotext" .. btnNum, "/target [@mouseover,help]")
            elseif resolved.kind == "menu" then
                SetTrackedAttribute(frame, typeAttr, "togglemenu")
            elseif resolved.kind == "macro" then
                SetTrackedAttribute(frame, typeAttr, "macro")
                SetTrackedAttribute(frame, modPrefix .. "macrotext" .. btnNum, resolved.macroText)
            elseif resolved.kind == "spell" then
                SetTrackedAttribute(frame, typeAttr, "macro")
                if resolved.useSpellID and type(resolved.spellID) == "number" and resolved.spellID > 0 then
                    local proxyName = GetOrCreateRankProxy(resolved.spellID)
                    SetTrackedAttribute(frame, modPrefix .. "macrotext" .. btnNum, "/click [@mouseover,help,nodead] " .. proxyName)
                else
                    SetTrackedAttribute(frame, modPrefix .. "macrotext" .. btnNum, "/cast [@mouseover,help,nodead] " .. (resolved.spellName or resolved.castSpec))
                end
            end
        end
        return
    end

    local typeAttr = modPrefix .. "type" .. btnNum
    local spellAttr = modPrefix .. "spell" .. btnNum
    local macroAttr = modPrefix .. "macrotext" .. btnNum

    if resolved.kind == "target" then
        local targetMacro = (modPrefix ~= "" or btnNum ~= "1")
            and EllesmereUI and EllesmereUI.GetSecureTargetMacro and EllesmereUI.GetSecureTargetMacro(frame)
        if targetMacro then
            SetTrackedAttribute(frame, typeAttr, "macro")
            SetTrackedAttribute(frame, macroAttr, targetMacro)
            SetTrackedAttribute(frame, spellAttr, nil)
        else
            SetTrackedAttribute(frame, typeAttr, "target")
            SetTrackedAttribute(frame, spellAttr, nil)
            SetTrackedAttribute(frame, macroAttr, nil)
        end
    elseif resolved.kind == "menu" then
        local menuMacro = EllesmereUI and EllesmereUI.GetSecureMenuMacro and EllesmereUI.GetSecureMenuMacro(frame)
        if menuMacro then
            SetTrackedAttribute(frame, typeAttr, "macro")
            SetTrackedAttribute(frame, macroAttr, menuMacro)
            SetTrackedAttribute(frame, spellAttr, nil)
        else
            SetTrackedAttribute(frame, typeAttr, "togglemenu")
            SetTrackedAttribute(frame, spellAttr, nil)
            SetTrackedAttribute(frame, macroAttr, nil)
        end
    elseif resolved.kind == "macro" then
        SetTrackedAttribute(frame, typeAttr, "macro")
        SetTrackedAttribute(frame, macroAttr, resolved.macroText)
        SetTrackedAttribute(frame, spellAttr, nil)
    elseif resolved.kind == "spell" then
        SetTrackedAttribute(frame, typeAttr, "spell")
        SetTrackedAttribute(frame, spellAttr, ResolveSpellAttrValue(resolved))
        SetTrackedAttribute(frame, macroAttr, nil)
    end
end

local function ApplyResolvedToKeyButton(btn, resolved, castOnDown)
    if castOnDown then
        btn:RegisterForClicks("AnyDown")
    else
        btn:RegisterForClicks("AnyUp")
    end

    if resolved.kind == "target" then
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", "/target [@mouseover,help]")
        btn:SetAttribute("unit", nil)
    elseif resolved.kind == "menu" then
        btn:SetAttribute("type", "togglemenu")
        btn:SetAttribute("unit", "mouseover")
        btn:SetAttribute("macrotext", nil)
    elseif resolved.kind == "macro" then
        btn:SetAttribute("type", "macro")
        btn:SetAttribute("macrotext", resolved.macroText)
        btn:SetAttribute("unit", nil)
    elseif resolved.kind == "spell" then
        btn:SetAttribute("type", "macro")
        if resolved.useSpellID and type(resolved.spellID) == "number" and resolved.spellID > 0 then
            local proxyName = GetOrCreateRankProxy(resolved.spellID)
            btn:SetAttribute("macrotext", "/click [@mouseover,help,nodead] " .. proxyName)
        else
            btn:SetAttribute("macrotext", "/cast [@mouseover,help,nodead] " .. (resolved.spellName or resolved.castSpec))
        end
        btn:SetAttribute("unit", nil)
    end
end

local function IsSmartBinding(binding)
    return (binding.actionType == "heal_tier" and binding.tier == "SMART_OOC")
        or (binding.actionType == "dispel" and binding.dispelMode == "SMART_DISPEL")
        or (binding.actionType == "buff" and binding.buffMode == "SMART_BUFF")
end

function ClickCast.RefreshHoverSmartBindings(unit)
    if InCombatLockdown() or #ClickCast.smartBindings == 0 then
        return
    end

    local useSmart = unit and UnitExists(unit) and UnitIsFriend("player", unit)
    local prof = Database.GetProfile()

    for i = 1, #ClickCast.smartBindings do
        local info = ClickCast.smartBindings[i]
        local resolved = ClickCast.ResolveBindingCast(info.binding, useSmart and unit or nil, useSmart)
        if resolved then
            if info.isMouse then
                for frame in pairs(ClickCast.registeredFrames) do
                    if ClickCast.hoveredFrame == frame or not useSmart then
                        ApplyResolvedToMouseFrame(frame, info.modPrefix, info.btnNum, info.virtualBtn, resolved)
                    end
                end
            elseif info.keyBtn then
                ApplyResolvedToKeyButton(info.keyBtn, resolved, prof.castOnDown ~= false)
            end
        end
    end
end

local function OnFrameEnter(frame)
    local unit = frame:GetAttribute("unit") or frame.unit
    ClickCast.hoveredFrame = frame
    ClickCast.hoveredUnit = unit
    if not InCombatLockdown() and unit and UnitExists(unit) and UnitIsFriend("player", unit) then
        ClickCast.RefreshHoverSmartBindings(unit)
    end
end

local function OnFrameLeave(frame)
    if ClickCast.hoveredFrame == frame then
        ClickCast.hoveredFrame = nil
        ClickCast.hoveredUnit = nil
        if not InCombatLockdown() then
            ClickCast.RefreshHoverSmartBindings(nil)
        end
    end
end

local function AttachFrameScripts(frame)
    if frame._heallyWrapped then
        return
    end
    frame._heallyWrapped = true
    HeallyHeader:WrapScript(frame, "OnEnter", ENTER_SNIPPET)
    HeallyHeader:WrapScript(frame, "OnLeave", LEAVE_SNIPPET)
    HeallyHeader:WrapScript(frame, "OnHide", LEAVE_SNIPPET)
    frame:HookScript("OnEnter", OnFrameEnter)
    frame:HookScript("OnLeave", OnFrameLeave)
    frame:HookScript("OnHide", OnFrameLeave)
end

function ClickCast.RegisterFrame(frame)
    if not frame or type(frame) ~= "table" or not frame.GetObjectType then
        return
    end
    if IsIgnoredEnemyFrame(frame) then
        return
    end
    ClickCast.pendingUnregister[frame] = nil
    if InCombatLockdown() then
        if not ClickCast.registeredFrames[frame] then
            ClickCast.pendingFrames[frame] = true
        end
        ClickCast.pendingRebuild = true
        return
    end

    if frame.RegisterForClicks then
        frame:RegisterForClicks("AnyUp")
    end
    if not ClickCast.registeredFrames[frame] then
        ClickCast.registeredFrames[frame] = true
        ClickCast.pendingFrames[frame] = nil
        AttachFrameScripts(frame)
    end
    ClickCast.ApplyBindingsToFrame(frame)
end

function ClickCast.UnregisterFrame(frame)
    if not frame or type(frame) ~= "table" then
        return
    end
    ClickCast.pendingFrames[frame] = nil
    if not ClickCast.registeredFrames[frame] then
        return
    end
    if InCombatLockdown() then
        ClickCast.pendingUnregister[frame] = true
        ClickCast.pendingRebuild = true
        return
    end

    ClickCast.pendingUnregister[frame] = nil
    ClickCast.registeredFrames[frame] = nil
    ClearFrameAttributes(frame)
    if ClickCast.hoveredFrame == frame then
        ClickCast.hoveredFrame = nil
        ClickCast.hoveredUnit = nil
    end
end

local function GetOrCreateKeyButton(idx)
    local btn = ClickCast.keyButtons[idx]
    if not btn then
        btn = CreateFrame("Button", "HeallyKeyBtn_" .. idx, UIParent, "SecureActionButtonTemplate")
        btn:SetSize(1, 1)
        btn:Hide()
        ClickCast.keyButtons[idx] = btn
    end
    return btn
end

function ClickCast.ApplyBindingsToFrame(frame)
    if InCombatLockdown() then
        ClickCast.pendingRebuild = true
        return
    end
    ClearFrameAttributes(frame)
    local mouseList = ClickCast.compiledMouse or {}
    for i = 1, #mouseList do
        local m = mouseList[i]
        ApplyResolvedToMouseFrame(frame, m.modPrefix, m.btnNum, m.virtualBtn, m.resolved)
    end
end

function ClickCast.Rebuild()
    if InCombatLockdown() then
        ClickCast.pendingRebuild = true
        return
    end
    ClickCast.pendingRebuild = false

    for frame in pairs(ClickCast.pendingUnregister) do
        ClickCast.UnregisterFrame(frame)
    end
    for frame in pairs(ClickCast.pendingFrames) do
        ClickCast.RegisterFrame(frame)
    end

    local prof = Database.GetProfile()
    local bindings = prof.bindings or {}
    local castOnDown = prof.castOnDown ~= false

    ClickCast.compiledMouse = {}
    ClickCast.smartBindings = {}

    local kbCount = 0
    local mouseSeq = 0

    for i = 1, #bindings do
        local b = bindings[i]
        local resolved = ClickCast.ResolveBindingCast(b, nil, false)
        if resolved then
            local smart = IsSmartBinding(b)
            if IsMouseButtonKey(b.key) then
                mouseSeq = mouseSeq + 1
                local btnNum = b.key:match("BUTTON(%d+)")
                local modPrefix = BuildModPrefix(b.mods)
                local virtualBtn = "heally" .. mouseSeq
                ClickCast.compiledMouse[#ClickCast.compiledMouse + 1] = {
                    modPrefix = modPrefix,
                    btnNum = btnNum,
                    virtualBtn = virtualBtn,
                    resolved = resolved,
                    binding = b,
                }
                if smart then
                    ClickCast.smartBindings[#ClickCast.smartBindings + 1] = {
                        isMouse = true,
                        modPrefix = modPrefix,
                        btnNum = btnNum,
                        virtualBtn = virtualBtn,
                        binding = b,
                    }
                end
            else
                kbCount = kbCount + 1
                local btn = GetOrCreateKeyButton(kbCount)
                ApplyResolvedToKeyButton(btn, resolved, castOnDown)
                local combo = BuildBindingComboString(b.key, b.mods)
                HeallyHeader:SetAttribute("heally_kb_key_" .. kbCount, combo)
                HeallyHeader:SetAttribute("heally_kb_btn_" .. kbCount, btn:GetName())
                if smart then
                    ClickCast.smartBindings[#ClickCast.smartBindings + 1] = {
                        isMouse = false,
                        keyBtn = btn,
                        binding = b,
                    }
                end
            end
        end
    end

    -- Clear stale header attributes above kbCount
    local prevCount = HeallyHeader:GetAttribute("heally_kb_count") or 0
    for k = kbCount + 1, prevCount do
        HeallyHeader:SetAttribute("heally_kb_key_" .. k, nil)
        HeallyHeader:SetAttribute("heally_kb_btn_" .. k, nil)
    end
    HeallyHeader:SetAttribute("heally_kb_count", kbCount)

    for frame in pairs(ClickCast.registeredFrames) do
        ClickCast.ApplyBindingsToFrame(frame)
    end
end

function ClickCast.DiscoverFrames()
    local staticNames = {
        "PlayerFrame",
        "PetFrame",
        "TargetFrame",
        "FocusFrame",
        "PartyMemberFrame1",
        "PartyMemberFrame2",
        "PartyMemberFrame3",
        "PartyMemberFrame4",
    }
    for i = 1, #staticNames do
        local f = _G[staticNames[i]]
        if f then
            ClickCast.RegisterFrame(f)
        end
    end

    -- Modern PartyFrame (Retail/Forever)
    if PartyFrame then
        if PartyFrame.PartyMemberFramePool and PartyFrame.PartyMemberFramePool.EnumerateActive then
            for memberFrame in PartyFrame.PartyMemberFramePool:EnumerateActive() do
                ClickCast.RegisterFrame(memberFrame)
            end
        end
        for i = 1, 4 do
            local mf = PartyFrame["MemberFrame" .. i]
            if mf then
                ClickCast.RegisterFrame(mf)
            end
        end
    end

    for i = 1, 5 do
        local cf = _G["CompactPartyFrameMember" .. i]
        if cf then ClickCast.RegisterFrame(cf) end
    end
    for i = 1, 40 do
        local rf = _G["CompactRaidFrame" .. i]
        if rf then ClickCast.RegisterFrame(rf) end
    end
    for g = 1, 8 do
        for m = 1, 5 do
            local gf = _G["CompactRaidGroup" .. g .. "Member" .. m]
            if gf then ClickCast.RegisterFrame(gf) end
        end
    end

    -- EllesmereUIUnitFrames & EllesmereUIRaidFrames explicit discovery
    local euiStatic = {
        "EllesmereUIUnitFrames_Player",
        "EllesmereUIUnitFrames_Pet",
        "EllesmereUIUnitFrames_Target",
        "EllesmereUIUnitFrames_Focus",
        "ERFPartySelfButton",
    }
    for i = 1, #euiStatic do
        local f = _G[euiStatic[i]]
        if f then
            ClickCast.RegisterFrame(f)
        end
    end

    local function RegisterGroupHeaderChildren(hdrName, maxChildren)
        local hdr = _G[hdrName]
        if not hdr or not hdr.GetAttribute then
            return
        end
        for i = 1, maxChildren do
            local child = hdr:GetAttribute("child" .. i)
            if child then
                ClickCast.RegisterFrame(child)
            end
        end
    end

    RegisterGroupHeaderChildren("ERFPartyHeader", 5)
    for g = 1, 8 do
        RegisterGroupHeaderChildren("ERFGroupHeader" .. g, 5)
    end
    RegisterGroupHeaderChildren("ERFFlatHeader", 40)

    -- External unit frame addons via ClickCastFrames
    if type(ClickCastFrames) == "table" then
        for frame, enabled in pairs(ClickCastFrames) do
            if enabled and type(frame) == "table" then
                ClickCast.RegisterFrame(frame)
            end
        end
    end
end

function ClickCast.InitHooks()
    -- Hook CompactUnitFrame_SetUpFrame to catch dynamically spawned raid/party frames
    if CompactUnitFrame_SetUpFrame then
        hooksecurefunc("CompactUnitFrame_SetUpFrame", function(frame)
            if frame and frame.GetName then
                local fname = frame:GetName()
                if fname and (fname:find("CompactPartyFrame") or fname:find("CompactRaidFrame") or fname:find("CompactRaidGroup")) then
                    ClickCast.RegisterFrame(frame)
                end
            end
        end)
    end

    -- Hook or create ClickCastFrames table without clobbering existing handlers
    if type(ClickCastFrames) ~= "table" then
        ClickCastFrames = {}
    end
    local existingMT = getmetatable(ClickCastFrames)
    if not existingMT then
        setmetatable(ClickCastFrames, {
            __newindex = function(tbl, frame, val)
                rawset(tbl, frame, val)
                if type(frame) == "table" then
                    if val then
                        ClickCast.RegisterFrame(frame)
                    else
                        ClickCast.UnregisterFrame(frame)
                    end
                end
            end,
        })
    else
        local prevNewIndex = existingMT.__newindex
        existingMT.__newindex = function(tbl, frame, val)
            if type(prevNewIndex) == "function" then
                prevNewIndex(tbl, frame, val)
            elseif type(prevNewIndex) == "table" then
                prevNewIndex[frame] = val
            else
                rawset(tbl, frame, val)
            end
            if type(frame) == "table" then
                if val then
                    ClickCast.RegisterFrame(frame)
                else
                    ClickCast.UnregisterFrame(frame)
                end
            end
        end
    end

    ClickCast.DiscoverFrames()
end

function ClickCast.GetRegisteredFrameCount()
    local c = 0
    for _ in pairs(ClickCast.registeredFrames) do
        c = c + 1
    end
    return c
end

function ClickCast.GetRegisteredFrameNames(maxCount)
    local names = {}
    local limit = maxCount or 12
    for frame in pairs(ClickCast.registeredFrames) do
        local fname = frame.GetName and frame:GetName()
        local unit = frame.GetAttribute and frame:GetAttribute("unit") or frame.unit
        names[#names + 1] = (fname or "<anon>") .. (unit and ("[" .. tostring(unit) .. "]") or "")
        if #names >= limit then
            break
        end
    end
    table.sort(names)
    return names
end
