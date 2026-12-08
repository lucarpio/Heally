local _, ns = ...

local Compat = ns.Compat
local Database = ns.Database
local Scanner = ns.Scanner
local Downrank = ns.Downrank
local SmartActions = ns.SmartActions

local ConfigFrame = {}
ns.ConfigFrame = ConfigFrame

local mainFrame = nil
local activeTab = 1
local tabButtons = {}
local tabPanels = {}
local activeDropdownMenu = nil
local customDialog = nil

local BACKDROP_DARK = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local BACKDROP_PANEL = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true,
    tileSize = 16,
    edgeSize = 12,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
}

local TIER_COLORS = {
    LOW = { bg = { 0.14, 0.24, 0.38, 0.92 }, border = { 0.35, 0.68, 0.98, 1 }, text = "|cff77ccff" },
    EFFICIENT = { bg = { 0.12, 0.30, 0.18, 0.92 }, border = { 0.32, 0.88, 0.45, 1 }, text = "|cff44ff77" },
    MAX = { bg = { 0.34, 0.25, 0.10, 0.92 }, border = { 0.95, 0.72, 0.22, 1 }, text = "|cffffbb33" },
    SMART_OOC = { bg = { 0.12, 0.28, 0.32, 0.92 }, border = { 0.32, 0.85, 0.92, 1 }, text = "|cff55eeff" },
}

local function CloseDropdownMenu()
    if activeDropdownMenu then
        activeDropdownMenu:Hide()
    end
end

local function CreateStyledBox(parent, width, height, bgAlpha)
    local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    box:SetSize(width, height)
    box:SetBackdrop(BACKDROP_PANEL)
    box:SetBackdropColor(0.08, 0.09, 0.12, bgAlpha or 0.85)
    box:SetBackdropBorderColor(0.32, 0.36, 0.44, 0.9)
    return box
end

local function CreateActionButton(parent, width, height, text, onClick)
    local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    btn:SetSize(width, height)
    btn:SetText(text or "")
    if onClick then
        btn:SetScript("OnClick", onClick)
    end
    return btn
end

local function CreateCheckOption(parent, labelText, onToggle)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.label:SetText(labelText or "")
    cb.label:SetTextColor(0.92, 0.92, 0.92)
    cb:SetScript("OnClick", function(self)
        if onToggle then
            onToggle(self:GetChecked() and true or false)
        end
    end)
    return cb
end

local function CreateDropdown(parent, width, getOptions, getValue, onSelect)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, 24)
    btn:SetBackdrop(BACKDROP_PANEL)
    btn:SetBackdropColor(0.12, 0.14, 0.18, 0.95)
    btn:SetBackdropBorderColor(0.4, 0.45, 0.55, 1)

    btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.text:SetPoint("LEFT", 8, 0)
    btn.text:SetPoint("RIGHT", -20, 0)
    btn.text:SetJustifyH("LEFT")

    local arrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    arrow:SetPoint("RIGHT", -6, 0)
    arrow:SetText("v")
    arrow:SetTextColor(0.8, 0.8, 0.8)

    function btn:RefreshText()
        local cur = getValue()
        local opts = getOptions()
        local label = tostring(cur or "-")
        for i = 1, #opts do
            if opts[i].value == cur then
                label = opts[i].text
                break
            end
        end
        self.text:SetText(label)
    end

    btn:SetScript("OnClick", function(self)
        if activeDropdownMenu and activeDropdownMenu:IsShown() and activeDropdownMenu.owner == self then
            CloseDropdownMenu()
            return
        end
        if not activeDropdownMenu then
            activeDropdownMenu = CreateFrame("Frame", "HeallyDropdownPopup", UIParent, "BackdropTemplate")
            activeDropdownMenu:SetFrameStrata("FULLSCREEN_DIALOG")
            activeDropdownMenu:SetBackdrop(BACKDROP_DARK)
            activeDropdownMenu:SetBackdropColor(0.07, 0.08, 0.11, 0.98)
            activeDropdownMenu:SetBackdropBorderColor(0.45, 0.55, 0.72, 1)
            activeDropdownMenu.rows = {}
        end
        activeDropdownMenu.owner = self

        local opts = getOptions()
        local rowHeight = 20
        local maxWidth = width
        for i = 1, #opts do
            local row = activeDropdownMenu.rows[i]
            if not row then
                row = CreateFrame("Button", nil, activeDropdownMenu)
                row:SetHeight(rowHeight)
                row.bg = row:CreateTexture(nil, "HIGHLIGHT")
                row.bg:SetAllPoints()
                row.bg:SetColorTexture(0.25, 0.48, 0.85, 0.35)
                row.label = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                row.label:SetPoint("LEFT", 6, 0)
                row.label:SetJustifyH("LEFT")
                activeDropdownMenu.rows[i] = row
            end
            row:SetWidth(maxWidth - 8)
            row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * rowHeight)
            row.label:SetText(opts[i].text)
            local val = opts[i].value
            if val == getValue() then
                row.label:SetTextColor(0.35, 0.88, 1.0)
            else
                row.label:SetTextColor(0.95, 0.95, 0.95)
            end
            row:SetScript("OnClick", function()
                CloseDropdownMenu()
                onSelect(val)
                self:RefreshText()
            end)
            row:Show()
        end
        for i = #opts + 1, #activeDropdownMenu.rows do
            activeDropdownMenu.rows[i]:Hide()
        end

        activeDropdownMenu:SetSize(maxWidth, math.max(28, #opts * rowHeight + 8))
        activeDropdownMenu:ClearAllPoints()
        activeDropdownMenu:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -2)
        activeDropdownMenu:Show()
    end)

    return btn
end

local function CreateCustomSlider(parent, width, minVal, maxVal, step, labelText, onChanged)
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(width, 40)

    container.label = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    container.label:SetPoint("TOPLEFT", 0, 0)
    container.label:SetText(labelText)
    container.label:SetTextColor(0.92, 0.92, 0.92)

    container.valueText = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    container.valueText:SetPoint("TOPRIGHT", 0, 0)

    local slider = CreateFrame("Slider", nil, container, "BackdropTemplate")
    slider:SetSize(width, 14)
    slider:SetPoint("TOPLEFT", 0, -16)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")

    slider:SetScript("OnValueChanged", function(_, val)
        local rounded = math.floor(val + 0.5)
        container.valueText:SetText(tostring(rounded) .. "%")
        if not container._suppressCallback and onChanged then
            onChanged(rounded)
        end
    end)

    container.slider = slider
    function container:SetValueSilent(val)
        self._suppressCallback = true
        self.slider:SetValue(val)
        self.valueText:SetText(tostring(math.floor(val + 0.5)) .. "%")
        self._suppressCallback = false
    end

    return container
end

local function GetCurrentMods()
    return {
        shift = IsShiftKeyDown() and true or false,
        ctrl = IsControlKeyDown() and true or false,
        alt = IsAltKeyDown() and true or false,
    }
end

local function NormalizeKeyToken(rawKey)
    if not rawKey then return nil end
    local up = string.upper(rawKey)
    if up == "LEFTBUTTON" then return "BUTTON1" end
    if up == "RIGHTBUTTON" then return "BUTTON2" end
    if up == "MIDDLEBUTTON" then return "BUTTON3" end
    if up == "BUTTON4" or up == "BUTTON5" then return up end
    if up == "LSHIFT" or up == "RSHIFT" or up == "LCTRL" or up == "RCTRL" or up == "LALT" or up == "RALT" then
        return nil
    end
    return up
end

-- ============================================================
-- CUSTOM SPELLBOOK / MACRO POPUP DIALOG
-- ============================================================
local function OpenCustomActionDialog(onChosen)
    if not customDialog then
        customDialog = CreateFrame("Frame", "HeallyCustomActionDialog", UIParent, "BackdropTemplate")
        customDialog:SetSize(420, 320)
        customDialog:SetPoint("CENTER")
        customDialog:SetFrameStrata("FULLSCREEN_DIALOG")
        customDialog:SetMovable(true)
        customDialog:EnableMouse(true)
        customDialog:RegisterForDrag("LeftButton")
        customDialog:SetScript("OnDragStart", customDialog.StartMoving)
        customDialog:SetScript("OnDragStop", customDialog.StopMovingOrSizing)
        customDialog:SetBackdrop(BACKDROP_DARK)
        customDialog:SetBackdropColor(0.06, 0.07, 0.10, 0.98)
        customDialog:SetBackdropBorderColor(0.45, 0.60, 0.85, 1)
        table.insert(UISpecialFrames, "HeallyCustomActionDialog")

        customDialog.title = customDialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        customDialog.title:SetPoint("TOPLEFT", 14, -12)
        customDialog.title:SetTextColor(0.35, 0.85, 1.0)

        local closeBtn = CreateFrame("Button", nil, customDialog, "UIPanelCloseButton")
        closeBtn:SetPoint("TOPRIGHT", -4, -4)

        customDialog.tabSpellBtn = CreateActionButton(customDialog, 110, 22, "")
        customDialog.tabSpellBtn:SetPoint("TOPLEFT", 14, -36)
        customDialog.tabMacroBtn = CreateActionButton(customDialog, 110, 22, "")
        customDialog.tabMacroBtn:SetPoint("LEFT", customDialog.tabSpellBtn, "RIGHT", 8, 0)

        -- Spellbook sub-panel
        local spPanel = CreateFrame("Frame", nil, customDialog)
        spPanel:SetPoint("TOPLEFT", 14, -66)
        spPanel:SetPoint("BOTTOMRIGHT", -14, 14)

        spPanel.searchLbl = spPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        spPanel.searchLbl:SetPoint("TOPLEFT", 0, -4)

        spPanel.searchBox = CreateFrame("EditBox", nil, spPanel, "InputBoxTemplate")
        spPanel.searchBox:SetSize(220, 20)
        spPanel.searchBox:SetAutoFocus(false)
        spPanel.searchBox:SetPoint("LEFT", spPanel.searchLbl, "RIGHT", 8, 0)

        spPanel.listBox = CreateStyledBox(spPanel, 392, 206)
        spPanel.listBox:SetPoint("TOPLEFT", 0, -28)
        spPanel.scroll = CreateFrame("ScrollFrame", "HeallyCustomSpellScroll", spPanel.listBox, "UIPanelScrollFrameTemplate")
        spPanel.scroll:SetPoint("TOPLEFT", 4, -4)
        spPanel.scroll:SetPoint("BOTTOMRIGHT", -24, 4)
        spPanel.scrollChild = CreateFrame("Frame", nil, spPanel.scroll)
        spPanel.scrollChild:SetSize(360, 190)
        spPanel.scroll:SetScrollChild(spPanel.scrollChild)
        spPanel.rows = {}

        local function RefreshSpellList()
            local q = string.lower(spPanel.searchBox:GetText() or "")
            local filtered = {}
            local spells = Scanner.spellbookSpells or {}
            for i = 1, #spells do
                local sp = spells[i]
                if q == "" or string.lower(sp.name):find(q, 1, true) then
                    filtered[#filtered + 1] = sp
                end
            end
            local rowH = 20
            for i = 1, #filtered do
                local sp = filtered[i]
                local r = spPanel.rows[i]
                if not r then
                    r = CreateFrame("Button", nil, spPanel.scrollChild)
                    r:SetSize(356, rowH)
                    r.hl = r:CreateTexture(nil, "HIGHLIGHT")
                    r.hl:SetAllPoints()
                    r.hl:SetColorTexture(0.25, 0.55, 0.9, 0.28)
                    r.icon = r:CreateTexture(nil, "ARTWORK")
                    r.icon:SetSize(16, 16)
                    r.icon:SetPoint("LEFT", 4, 0)
                    r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                    r.label:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
                    r.label:SetJustifyH("LEFT")
                    spPanel.rows[i] = r
                end
                r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
                r.icon:SetTexture(sp.iconID)
                r.label:SetText(sp.castSpec or sp.name)
                r:SetScript("OnClick", function()
                    customDialog:Hide()
                    if customDialog._callback then
                        customDialog._callback({
                            actionType = "spell",
                            spellID = sp.spellID,
                            spellName = sp.name,
                            subtext = sp.subtext,
                        }, sp.castSpec or sp.name)
                    end
                end)
                r:Show()
            end
            for i = #filtered + 1, #spPanel.rows do
                spPanel.rows[i]:Hide()
            end
            spPanel.scrollChild:SetHeight(math.max(190, #filtered * rowH))
        end
        spPanel.searchBox:SetScript("OnTextChanged", RefreshSpellList)
        spPanel.Refresh = RefreshSpellList

        -- Macro sub-panel
        local macPanel = CreateFrame("Frame", nil, customDialog)
        macPanel:SetPoint("TOPLEFT", 14, -66)
        macPanel:SetPoint("BOTTOMRIGHT", -14, 14)
        macPanel:Hide()

        macPanel.nameLbl = macPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        macPanel.nameLbl:SetPoint("TOPLEFT", 0, -4)
        macPanel.nameBox = CreateFrame("EditBox", nil, macPanel, "InputBoxTemplate")
        macPanel.nameBox:SetSize(220, 20)
        macPanel.nameBox:SetAutoFocus(false)
        macPanel.nameBox:SetPoint("LEFT", macPanel.nameLbl, "RIGHT", 8, 0)

        macPanel.textLbl = macPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        macPanel.textLbl:SetPoint("TOPLEFT", 0, -34)
        macPanel.editBg = CreateStyledBox(macPanel, 392, 148)
        macPanel.editBg:SetPoint("TOPLEFT", 0, -52)
        macPanel.editBox = CreateFrame("EditBox", nil, macPanel.editBg)
        macPanel.editBox:SetMultiLine(true)
        macPanel.editBox:SetAutoFocus(false)
        macPanel.editBox:SetFontObject(ChatFontNormal)
        macPanel.editBox:SetPoint("TOPLEFT", 6, -6)
        macPanel.editBox:SetPoint("BOTTOMRIGHT", -6, 6)

        macPanel.saveBtn = CreateActionButton(macPanel, 150, 24, "", function()
            local text = macPanel.editBox:GetText() or ""
            if text:match("^%s*(.-)%s*$") == "" then
                return
            end
            local lbl = (macPanel.nameBox:GetText() or ""):match("^%s*(.-)%s*$")
            if lbl == "" then lbl = "Macro" end
            local prof = Database.GetProfile()
            prof.nextBindingSeq = (prof.nextBindingSeq or 100) + 1
            local newId = "b_" .. tostring(prof.nextBindingSeq)
            customDialog:Hide()
            if customDialog._callback then
                customDialog._callback({
                    id = newId,
                    actionType = "macro",
                    label = lbl,
                    macroText = text,
                }, lbl)
            end
        end)
        macPanel.saveBtn:SetPoint("BOTTOMRIGHT", 0, 2)

        local function SelectMode(mode)
            if mode == "macro" then
                spPanel:Hide()
                macPanel:Show()
            else
                macPanel:Hide()
                spPanel:Show()
                spPanel.Refresh()
            end
        end
        customDialog.tabSpellBtn:SetScript("OnClick", function() SelectMode("spell") end)
        customDialog.tabMacroBtn:SetScript("OnClick", function() SelectMode("macro") end)
        customDialog._selectMode = SelectMode
        customDialog._spPanel = spPanel
        customDialog._macPanel = macPanel
    end

    local L = ns.L
    customDialog.title:SetText(L.CUSTOM_MODAL_TITLE)
    customDialog.tabSpellBtn:SetText(L.CUSTOM_TAB_SPELL)
    customDialog.tabMacroBtn:SetText(L.CUSTOM_TAB_MACRO)
    customDialog._spPanel.searchLbl:SetText(L.SEARCH_LABEL)
    customDialog._spPanel.searchBox:SetText("")
    customDialog._macPanel.nameLbl:SetText(L.MACRO_NAME_LABEL)
    customDialog._macPanel.textLbl:SetText(L.MACRO_LABEL)
    customDialog._macPanel.saveBtn:SetText(L.ASSIGN_SHORTCUT_BTN)
    customDialog._macPanel.nameBox:SetText("")
    customDialog._macPanel.editBox:SetText("")
    customDialog._callback = onChosen
    customDialog._selectMode("spell")
    customDialog:Show()
end

-- ============================================================
-- TAB 1: STREAMLINED 1-STEP BINDINGS (CLIQUE STYLE)
-- ============================================================
local function BuildBindingsTab(panel)
    local L = ns.L
    local captureTarget = nil -- { spec = {...}, displayName = "..." }

    -- Top toolbar
    panel.showUnlearnedCb = CreateCheckOption(panel, L.CHECK_SHOW_UNLEARNED, function(checked)
        Database.GetProfile().showUnlearned = checked
        panel:Refresh()
    end)
    panel.showUnlearnedCb:SetPoint("TOPLEFT", 8, -4)

    panel.hintLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.hintLbl:SetPoint("LEFT", panel.showUnlearnedCb.label, "RIGHT", 16, 0)

    panel.presetBtn = CreateActionButton(panel, 165, 22, L.LOAD_PRESET_BTN, function()
        Database.ApplyClassPreset()
        ns.RefreshAll(false)
        local _, classFile = UnitClass("player")
        ns.Print(string.format(ns.L.PRESET_APPLIED_MSG, classFile or "Class"))
    end)
    panel.presetBtn:SetPoint("TOPRIGHT", -8, -4)

    -- Main scrollable list
    panel.listBox = CreateStyledBox(panel, 616, 366)
    panel.listBox:SetPoint("TOPLEFT", 8, -30)

    panel.scroll = CreateFrame("ScrollFrame", "HeallyBindingsListScroll", panel.listBox, "UIPanelScrollFrameTemplate")
    panel.scroll:SetPoint("TOPLEFT", 6, -6)
    panel.scroll:SetPoint("BOTTOMRIGHT", -26, 6)

    panel.scrollChild = CreateFrame("Frame", nil, panel.scroll)
    panel.scrollChild:SetSize(580, 350)
    panel.scroll:SetScrollChild(panel.scrollChild)

    -- Footer button
    panel.addCustomBtn = CreateActionButton(panel, 210, 24, L.ADD_CUSTOM_BTN, function()
        OpenCustomActionDialog(function(spec, displayName)
            panel:StartCapture(spec, displayName)
        end)
    end)
    panel.addCustomBtn:SetPoint("TOPLEFT", panel.listBox, "BOTTOMLEFT", 0, -6)

    -- Capture banner + full-list overlay (active only during 1-step capture)
    panel.captureBanner = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    panel.captureBanner:SetSize(616, 26)
    panel.captureBanner:SetPoint("TOPLEFT", 8, -3)
    panel.captureBanner:SetFrameLevel(panel:GetFrameLevel() + 25)
    panel.captureBanner:SetBackdrop(BACKDROP_PANEL)
    panel.captureBanner:SetBackdropColor(0.28, 0.21, 0.04, 0.98)
    panel.captureBanner:SetBackdropBorderColor(1.0, 0.80, 0.18, 1.0)
    panel.captureBanner:Hide()

    panel.captureBannerText = panel.captureBanner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.captureBannerText:SetAllPoints()
    panel.captureBannerText:SetJustifyH("CENTER")
    panel.captureBannerText:SetTextColor(1.0, 0.92, 0.45)

    panel.captureOverlay = CreateFrame("Button", nil, panel.listBox, "BackdropTemplate")
    panel.captureOverlay:SetAllPoints()
    panel.captureOverlay:SetFrameLevel(panel.listBox:GetFrameLevel() + 20)
    panel.captureOverlay:SetBackdrop(BACKDROP_PANEL)
    panel.captureOverlay:SetBackdropColor(0.05, 0.05, 0.08, 0.45)
    panel.captureOverlay:SetBackdropBorderColor(1.0, 0.80, 0.18, 1.0)
    panel.captureOverlay:EnableMouse(true)
    panel.captureOverlay:EnableMouseWheel(true)
    panel.captureOverlay:EnableKeyboard(false)
    panel.captureOverlay:Hide()

    local function StopCapture()
        captureTarget = nil
        panel.captureOverlay:EnableKeyboard(false)
        panel.captureOverlay:Hide()
        panel.captureBanner:Hide()
    end
    panel.StopCapture = StopCapture

    function panel:StartCapture(spec, displayName)
        CloseDropdownMenu()
        captureTarget = { spec = spec, displayName = displayName or "" }
        panel.captureBannerText:SetText(string.format(ns.L.CAPTURE_BANNER, captureTarget.displayName))
        panel.captureBanner:Show()
        panel.captureOverlay:Show()
        panel.captureOverlay:EnableKeyboard(true)
    end

    local function CompleteCapture(normKey)
        if not captureTarget or not normKey then
            return
        end
        local mods = GetCurrentMods()
        local spec = captureTarget.spec
        StopCapture()
        Database.BindAction(spec, normKey, mods)
        ns.RefreshAll(false)
    end

    panel.captureOverlay:SetScript("OnMouseDown", function(_, btn)
        CompleteCapture(NormalizeKeyToken(btn))
    end)

    panel.captureOverlay:SetScript("OnMouseWheel", function(_, delta)
        CompleteCapture(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
    end)

    panel.captureOverlay:SetScript("OnKeyDown", function(self, key)
        if not captureTarget then
            return
        end
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            StopCapture()
            return
        end
        local norm = NormalizeKeyToken(key)
        if norm then
            self:SetPropagateKeyboardInput(false)
            CompleteCapture(norm)
        end
    end)

    -- Widget pools inside scrollChild
    panel.sectionPool = {}
    panel.healRowPool = {}
    panel.actionRowPool = {}
    panel.smartBuffBox = nil

    local function GetSectionHeader(idx)
        local hdr = panel.sectionPool[idx]
        if not hdr then
            hdr = CreateFrame("Frame", nil, panel.scrollChild)
            hdr:SetSize(576, 20)
            hdr.text = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            hdr.text:SetPoint("LEFT", 4, 0)
            hdr.text:SetTextColor(0.35, 0.85, 1.0)
            hdr.line = hdr:CreateTexture(nil, "ARTWORK")
            hdr.line:SetHeight(1)
            hdr.line:SetPoint("LEFT", hdr.text, "RIGHT", 8, 0)
            hdr.line:SetPoint("RIGHT", -4, 0)
            hdr.line:SetColorTexture(0.28, 0.38, 0.52, 0.7)
            panel.sectionPool[idx] = hdr
        end
        return hdr
    end

    local function StyleTierPill(pill, tier, boundBinding)
        local curL = ns.L
        local tc = TIER_COLORS[tier] or TIER_COLORS.EFFICIENT
        local tierShort = curL["TIER_PILL_" .. tier] or tier
        if boundBinding then
            local shortCombo = Database.FormatComboShort(boundBinding.key, boundBinding.mods)
            pill:SetBackdropColor(tc.bg[1], tc.bg[2], tc.bg[3], tc.bg[4])
            pill:SetBackdropBorderColor(tc.border[1], tc.border[2], tc.border[3], tc.border[4])
            pill.text:SetText(tc.text .. tierShort .. ":|r " .. shortCombo)
        else
            pill:SetBackdropColor(0.11, 0.12, 0.16, 0.8)
            pill:SetBackdropBorderColor(0.28, 0.31, 0.38, 0.85)
            pill.text:SetText("|cff808694" .. tierShort .. "|r")
        end
    end

    local function GetHealRow(idx)
        local row = panel.healRowPool[idx]
        if not row then
            row = CreateFrame("Frame", nil, panel.scrollChild, "BackdropTemplate")
            row:SetSize(576, 28)
            row:SetBackdrop(BACKDROP_PANEL)
            row:SetBackdropColor(0.10, 0.12, 0.16, 0.78)
            row:SetBackdropBorderColor(0.22, 0.26, 0.34, 0.85)

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(18, 18)
            row.icon:SetPoint("LEFT", 6, 0)

            row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.name:SetWidth(150)
            row.name:SetJustifyH("LEFT")

            row.pills = {}
            local tiers = { "LOW", "EFFICIENT", "MAX", "SMART_OOC" }
            for pIdx = 1, #tiers do
                local pill = CreateFrame("Button", nil, row, "BackdropTemplate")
                pill:SetSize(92, 20)
                pill:SetPoint("RIGHT", -6 - (4 - pIdx) * 95, 0)
                pill:SetBackdrop(BACKDROP_PANEL)
                pill:RegisterForClicks("LeftButtonUp", "RightButtonUp")
                pill.text = pill:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                pill.text:SetAllPoints()
                pill.text:SetJustifyH("CENTER")
                pill.tier = tiers[pIdx]
                row.pills[pIdx] = pill
            end

            panel.healRowPool[idx] = row
        end
        return row
    end

    local function GetActionRow(idx)
        local row = panel.actionRowPool[idx]
        if not row then
            row = CreateFrame("Frame", nil, panel.scrollChild, "BackdropTemplate")
            row:SetSize(576, 25)
            row:SetBackdrop(BACKDROP_PANEL)
            row:SetBackdropColor(0.10, 0.12, 0.16, 0.78)
            row:SetBackdropBorderColor(0.22, 0.26, 0.34, 0.85)

            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(16, 16)
            row.icon:SetPoint("LEFT", 6, 0)

            row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.name:SetWidth(335)
            row.name:SetJustifyH("LEFT")

            row.clearBtn = CreateActionButton(row, 22, 19, "x")
            row.clearBtn:SetPoint("RIGHT", -5, 0)

            row.bindBtn = CreateFrame("Button", nil, row, "BackdropTemplate")
            row.bindBtn:SetSize(172, 20)
            row.bindBtn:SetPoint("RIGHT", row.clearBtn, "LEFT", -4, 0)
            row.bindBtn:SetBackdrop(BACKDROP_PANEL)
            row.bindBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            row.bindBtn.text = row.bindBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            row.bindBtn.text:SetAllPoints()
            row.bindBtn.text:SetJustifyH("CENTER")

            panel.actionRowPool[idx] = row
        end
        return row
    end

    local function EnsureSmartBuffBox()
        if panel.smartBuffBox then
            return panel.smartBuffBox
        end
        local box = CreateStyledBox(panel.scrollChild, 560, 80, 0.65)
        box.preferGroupCb = CreateCheckOption(box, "", function(checked)
            Database.GetProfile().preferGroupBuffs = checked
            ns.RefreshAll(false)
        end)
        box.preferGroupCb:SetPoint("TOPLEFT", 8, -4)

        box.fallbackLbl = box:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        box.fallbackLbl:SetPoint("TOPRIGHT", -10, -10)

        box.rows = {}
        panel.smartBuffBox = box
        return box
    end

    local function ConfigureActionRow(row, iconTex, labelText, spec, displayName, isLearned, tooltipBuilder)
        local curL = ns.L
        row.icon:SetTexture(iconTex or 134400)
        row.name:SetText(labelText)
        if isLearned == false then
            row.name:SetTextColor(0.55, 0.55, 0.58)
        else
            row.name:SetTextColor(0.95, 0.95, 0.95)
        end

        local bound = Database.FindBindingForAction(spec)
        if bound then
            row.bindBtn:SetBackdropColor(0.14, 0.26, 0.38, 0.92)
            row.bindBtn:SetBackdropBorderColor(0.38, 0.70, 0.98, 1.0)
            row.bindBtn.text:SetText("|cffd6f0ff" .. Database.FormatComboDisplay(bound.key, bound.mods) .. "|r")
            row.clearBtn:Show()
            row.clearBtn:SetScript("OnClick", function()
                Database.UnbindAction(spec)
                ns.RefreshAll(false)
            end)
        else
            row.bindBtn:SetBackdropColor(0.11, 0.12, 0.16, 0.85)
            row.bindBtn:SetBackdropBorderColor(0.28, 0.31, 0.38, 0.85)
            row.bindBtn.text:SetText("|cff808694" .. curL.BIND_UNBOUND .. "|r")
            row.clearBtn:Hide()
        end

        row.bindBtn:SetScript("OnClick", function(_, mouseBtn)
            if mouseBtn == "RightButton" then
                Database.UnbindAction(spec)
                ns.RefreshAll(false)
            else
                panel:StartCapture(spec, displayName)
            end
        end)

        row.bindBtn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(displayName, 0.35, 0.85, 1.0)
            if tooltipBuilder then
                tooltipBuilder(GameTooltip)
            end
            GameTooltip:AddLine(curL.TT_PILL_CLICK, 0.85, 0.85, 0.85)
            if bound then
                GameTooltip:AddLine(curL.TT_PILL_RIGHT_CLEAR, 0.85, 0.55, 0.55)
            end
            GameTooltip:Show()
        end)
        row.bindBtn:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end

    function panel:Refresh()
        local curL = ns.L
        local prof = Database.GetProfile()
        local showUnlearned = prof.showUnlearned and true or false
        local _, classFile = UnitClass("player")
        classFile = classFile or "PRIEST"

        panel.showUnlearnedCb.label:SetText(curL.CHECK_SHOW_UNLEARNED)
        panel.showUnlearnedCb:SetChecked(showUnlearned)
        panel.hintLbl:SetText(curL.CLICK_TO_BIND_HINT)
        panel.presetBtn:SetText(curL.LOAD_PRESET_BTN)
        panel.addCustomBtn:SetText(curL.ADD_CUSTOM_BTN)

        local yOffset = 2
        local secIdx, healIdx, actIdx = 0, 0, 0

        local function AddSection(title)
            secIdx = secIdx + 1
            local hdr = GetSectionHeader(secIdx)
            hdr.text:SetText(title)
            hdr:SetPoint("TOPLEFT", 2, -yOffset)
            hdr:Show()
            yOffset = yOffset + 22
        end

        -- 1) HEALS SECTION
        local healsDef = ns.Data.Heals[classFile] or {}
        local healRowsToShow = {}
        for i = 1, #healsDef do
            local h = healsDef[i]
            local learnedRanks = Scanner.learnedHealRanks[h.key]
            if (learnedRanks and #learnedRanks > 0) or showUnlearned then
                healRowsToShow[#healRowsToShow + 1] = { def = h, learned = learnedRanks }
            end
        end

        if #healRowsToShow > 0 then
            AddSection(curL.SEC_HEALS)
            for i = 1, #healRowsToShow do
                local item = healRowsToShow[i]
                local h = item.def
                local learned = item.learned
                healIdx = healIdx + 1
                local row = GetHealRow(healIdx)
                row:SetPoint("TOPLEFT", 2, -yOffset)

                local displayName = Scanner.GetHealSpellDisplayName(h.key)
                local firstSid = h.ranks[1] and h.ranks[1].spellID
                local iconID = (learned and learned[1] and learned[1].iconID)
                    or (firstSid and (Compat.GetSpellInfo(firstSid) or {}).iconID) or 135907
                row.icon:SetTexture(iconID)
                if learned then
                    row.name:SetText(displayName)
                    row.name:SetTextColor(0.95, 0.95, 0.95)
                else
                    row.name:SetText(displayName .. " (" .. curL.NOT_LEARNED .. ")")
                    row.name:SetTextColor(0.55, 0.55, 0.58)
                end

                for pIdx = 1, #row.pills do
                    local pill = row.pills[pIdx]
                    local tier = pill.tier
                    local spec = {
                        actionType = "heal_tier",
                        spellKey = h.key,
                        tier = tier,
                        combatFallbackTier = "EFFICIENT",
                    }
                    local bound = Database.FindBindingForAction(spec)
                    StyleTierPill(pill, tier, bound)

                    pill:SetScript("OnClick", function(_, mouseBtn)
                        if mouseBtn == "RightButton" then
                            Database.UnbindAction(spec)
                            ns.RefreshAll(false)
                        else
                            local tierTitle = curL["TIER_" .. tier] or tier
                            panel:StartCapture(spec, displayName .. " [" .. tierTitle .. "]")
                        end
                    end)

                    pill:SetScript("OnEnter", function(self)
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:AddLine(displayName .. " - " .. (curL["TIER_" .. tier] or tier), 0.35, 0.85, 1.0)
                        local resolvedTier = (tier == "SMART_OOC") and "EFFICIENT" or tier
                        local rEntry = Downrank.ResolveTier(h.key, resolvedTier)
                        if rEntry then
                            local rLabel = rEntry.subtext ~= "" and rEntry.subtext or ("Rank " .. rEntry.rank)
                            GameTooltip:AddLine(string.format("%s (%d heal / %d mana)", rLabel, math.floor(rEntry.effectiveHeal + 0.5), rEntry.manaCost), 1, 1, 1)
                        else
                            GameTooltip:AddLine(curL.NOT_LEARNED, 0.65, 0.65, 0.65)
                        end
                        GameTooltip:AddLine(curL.TT_PILL_CLICK, 0.8, 0.8, 0.8)
                        if bound then
                            GameTooltip:AddLine(curL.TT_PILL_RIGHT_CLEAR, 0.85, 0.55, 0.55)
                        end
                        GameTooltip:Show()
                    end)
                    pill:SetScript("OnLeave", function()
                        GameTooltip:Hide()
                    end)
                end

                row:Show()
                yOffset = yOffset + 30
            end
            yOffset = yOffset + 4
        end

        -- 2) DISPELS SECTION
        local dispelDef = ns.Data.Dispels[classFile] or {}
        local dispelModes = {}
        local hasAnyDispel = Scanner.learnedDispels.PRIMARY ~= nil
        if hasAnyDispel or (dispelDef.primaryTypes and #dispelDef.primaryTypes > 0 and showUnlearned) then
            dispelModes[#dispelModes + 1] = "PRIMARY"
        end
        if Scanner.learnedDispels.SECONDARY ~= nil or (dispelDef.secondaryTypes and #dispelDef.secondaryTypes > 1 and showUnlearned) then
            dispelModes[#dispelModes + 1] = "SECONDARY"
        end
        if hasAnyDispel or (dispelDef.primaryTypes and #dispelDef.primaryTypes > 0 and showUnlearned) then
            dispelModes[#dispelModes + 1] = "SMART_DISPEL"
        end

        if #dispelModes > 0 then
            AddSection(curL.SEC_DISPELS)
            for i = 1, #dispelModes do
                local dMode = dispelModes[i]
                local resolved = SmartActions.ResolveDispel(dMode, "PRIMARY")
                actIdx = actIdx + 1
                local row = GetActionRow(actIdx)
                row:SetPoint("TOPLEFT", 2, -yOffset)

                local modeTitle = curL["DISPEL_" .. (dMode == "SMART_DISPEL" and "SMART" or dMode)]
                local displayName = resolved and (modeTitle .. " (" .. resolved.name .. ")") or modeTitle
                local spec = {
                    actionType = "dispel",
                    dispelMode = dMode,
                    combatFallback = (dMode == "SECONDARY") and "SECONDARY" or "PRIMARY",
                }
                ConfigureActionRow(row, resolved and resolved.iconID or 135894, displayName, spec, displayName, resolved ~= nil, function(tt)
                    if resolved then
                        tt:AddLine(string.format(curL.TT_CASTS_LINE, resolved.name, resolved.spellID), 0.7, 1.0, 0.7)
                    else
                        tt:AddLine(curL.NOT_LEARNED, 0.65, 0.65, 0.65)
                    end
                end)
                row:Show()
                yOffset = yOffset + 27
            end
            yOffset = yOffset + 4
        end

        -- 3) BUFFS SECTION (Smart Buff + priority box + individual learned buffs)
        local buffsDef = ns.Data.Buffs[classFile] or {}
        local learnedBuffCount = 0
        for _ in pairs(Scanner.learnedBuffs) do
            learnedBuffCount = learnedBuffCount + 1
        end

        if #buffsDef > 0 and (learnedBuffCount > 0 or showUnlearned) then
            AddSection(curL.SEC_BUFFS)

            -- Smart Buff row
            actIdx = actIdx + 1
            local sbRow = GetActionRow(actIdx)
            sbRow:SetPoint("TOPLEFT", 2, -yOffset)
            local fbKey = SmartActions.GetDefaultSmartBuffFallback()
            local fbEntry = SmartActions.ResolveBuff(fbKey, prof.preferGroupBuffs)
            local sbSpec = { actionType = "buff", buffMode = "SMART_BUFF" }
            ConfigureActionRow(sbRow, fbEntry and fbEntry.iconID or 135987, curL.BUFF_SMART, sbSpec, curL.BUFF_SMART, learnedBuffCount > 0, function(tt)
                if fbEntry then
                    tt:AddLine(string.format(curL.TT_CASTS_LINE, fbEntry.name, fbEntry.spellID), 0.7, 1.0, 0.7)
                end
                tt:AddLine(curL.AUTO_FALLBACK_HINT, 0.75, 0.78, 0.85)
            end)
            sbRow:Show()
            yOffset = yOffset + 27

            -- Inline Smart Buff priority sub-box
            local sbBox = EnsureSmartBuffBox()
            sbBox.preferGroupCb.label:SetText(curL.CHECK_PREFER_GROUP_BUFFS)
            sbBox.preferGroupCb:SetChecked(prof.preferGroupBuffs and true or false)
            sbBox.fallbackLbl:SetText(curL.AUTO_FALLBACK_HINT)

            local order = prof.smartBuffOrder or {}
            local visibleOrder = {}
            for i = 1, #order do
                local bKey = order[i]
                if Scanner.learnedBuffs[bKey] or showUnlearned then
                    visibleOrder[#visibleOrder + 1] = { key = bKey, orderIdx = i }
                end
            end

            for i = 1, #visibleOrder do
                local item = visibleOrder[i]
                local bKey = item.key
                local bRow = sbBox.rows[i]
                if not bRow then
                    bRow = CreateFrame("Frame", nil, sbBox)
                    bRow:SetSize(540, 22)
                    bRow.cb = CreateCheckOption(bRow, "", nil)
                    bRow.cb:SetPoint("LEFT", 0, 0)
                    bRow.downBtn = CreateActionButton(bRow, 22, 18, "v")
                    bRow.downBtn:SetPoint("RIGHT", 0, 0)
                    bRow.upBtn = CreateActionButton(bRow, 22, 18, "^")
                    bRow.upBtn:SetPoint("RIGHT", bRow.downBtn, "LEFT", -3, 0)
                    sbBox.rows[i] = bRow
                end
                bRow:SetPoint("TOPLEFT", 10, -28 - (i - 1) * 23)
                local bName = Scanner.GetBuffDisplayName(bKey)
                local learned = Scanner.learnedBuffs[bKey]
                bRow.cb.label:SetText(learned and bName or (bName .. " (" .. curL.NOT_LEARNED .. ")"))
                bRow.cb.label:SetTextColor(learned and 0.92 or 0.55, learned and 0.92 or 0.55, learned and 0.92 or 0.58)
                bRow.cb:SetChecked(prof.smartBuffEnabled[bKey] and true or false)
                bRow.cb:SetScript("OnClick", function(self)
                    prof.smartBuffEnabled[bKey] = self:GetChecked() and true or false
                    ns.RefreshAll(false)
                end)
                bRow.upBtn:SetEnabled(i > 1)
                bRow.downBtn:SetEnabled(i < #visibleOrder)
                bRow.upBtn:SetScript("OnClick", function()
                    if i > 1 then
                        local prevIdx = visibleOrder[i - 1].orderIdx
                        local curIdx = item.orderIdx
                        order[curIdx], order[prevIdx] = order[prevIdx], order[curIdx]
                        ns.RefreshAll(false)
                    end
                end)
                bRow.downBtn:SetScript("OnClick", function()
                    if i < #visibleOrder then
                        local nextIdx = visibleOrder[i + 1].orderIdx
                        local curIdx = item.orderIdx
                        order[curIdx], order[nextIdx] = order[nextIdx], order[curIdx]
                        ns.RefreshAll(false)
                    end
                end)
                bRow:Show()
            end
            for i = #visibleOrder + 1, #sbBox.rows do
                sbBox.rows[i]:Hide()
            end

            local boxH = 34 + math.max(1, #visibleOrder) * 23
            sbBox:SetHeight(boxH)
            sbBox:SetPoint("TOPLEFT", 18, -yOffset)
            sbBox:Show()
            yOffset = yOffset + boxH + 4

            -- Individual Buff rows
            for i = 1, #buffsDef do
                local bDef = buffsDef[i]
                local learned = Scanner.learnedBuffs[bDef.key]
                if learned or showUnlearned then
                    actIdx = actIdx + 1
                    local row = GetActionRow(actIdx)
                    row:SetPoint("TOPLEFT", 2, -yOffset)
                    local resolved = SmartActions.ResolveBuff(bDef.key, prof.preferGroupBuffs)
                    local bName = Scanner.GetBuffDisplayName(bDef.key)
                    local label = learned and bName or (bName .. " (" .. curL.NOT_LEARNED .. ")")
                    local firstID = bDef.singleIDs and bDef.singleIDs[1]
                    local iconID = (resolved and resolved.iconID) or (firstID and (Compat.GetSpellInfo(firstID) or {}).iconID) or 135987
                    local spec = { actionType = "buff", buffMode = "SINGLE", buffKey = bDef.key }
                    ConfigureActionRow(row, iconID, label, spec, bName, learned ~= nil, function(tt)
                        if resolved then
                            tt:AddLine(string.format(curL.TT_CASTS_LINE, resolved.name, resolved.spellID), 0.7, 1.0, 0.7)
                        else
                            tt:AddLine(curL.NOT_LEARNED, 0.65, 0.65, 0.65)
                        end
                    end)
                    row:Show()
                    yOffset = yOffset + 27
                end
            end
            yOffset = yOffset + 4
        elseif panel.smartBuffBox then
            panel.smartBuffBox:Hide()
        end

        -- 4) UTILITIES & OTHER SECTION
        AddSection(curL.SEC_UTILITIES)

        local utilSpellIDs = {}
        local utilNames = {}
        for i = 1, #Scanner.learnedUtilities do
            local u = Scanner.learnedUtilities[i]
            utilSpellIDs[u.spellID] = true
            utilNames[u.name] = true
            actIdx = actIdx + 1
            local row = GetActionRow(actIdx)
            row:SetPoint("TOPLEFT", 2, -yOffset)
            local spec = { actionType = "spell", spellID = u.spellID, spellName = u.name, subtext = u.subtext }
            ConfigureActionRow(row, u.iconID, u.name, spec, u.name, true, function(tt)
                tt:AddLine(string.format(curL.TT_CASTS_LINE, u.name, u.spellID), 0.7, 1.0, 0.7)
            end)
            row:Show()
            yOffset = yOffset + 27
        end

        -- Target Unit & Unit Menu
        actIdx = actIdx + 1
        local tgtRow = GetActionRow(actIdx)
        tgtRow:SetPoint("TOPLEFT", 2, -yOffset)
        ConfigureActionRow(tgtRow, "Interface\\Icons\\Ability_Hunter_SniperShot", curL.ACT_TARGET, { actionType = "target" }, curL.ACT_TARGET, true)
        tgtRow:Show()
        yOffset = yOffset + 27

        actIdx = actIdx + 1
        local menuRow = GetActionRow(actIdx)
        menuRow:SetPoint("TOPLEFT", 2, -yOffset)
        ConfigureActionRow(menuRow, "Interface\\Icons\\INV_Misc_Note_01", curL.ACT_MENU, { actionType = "menu" }, curL.ACT_MENU, true)
        menuRow:Show()
        yOffset = yOffset + 27

        -- Custom user-added spells and macros
        local bindings = prof.bindings or {}
        for i = 1, #bindings do
            local b = bindings[i]
            if b.actionType == "macro" then
                actIdx = actIdx + 1
                local row = GetActionRow(actIdx)
                row:SetPoint("TOPLEFT", 2, -yOffset)
                local lbl = (b.label and b.label ~= "" and b.label) or "Macro"
                local spec = { id = b.id, actionType = "macro", label = lbl, macroText = b.macroText }
                ConfigureActionRow(row, "Interface\\Icons\\INV_Misc_QuestionMark", curL.ACT_MACRO .. ": " .. lbl, spec, lbl, true, function(tt)
                    tt:AddLine(b.macroText or "", 0.85, 0.85, 0.85, true)
                end)
                row:Show()
                yOffset = yOffset + 27
            elseif b.actionType == "spell" then
                local isClassUtil = (b.spellID and utilSpellIDs[b.spellID]) or (b.spellName and utilNames[b.spellName])
                if not isClassUtil then
                    actIdx = actIdx + 1
                    local row = GetActionRow(actIdx)
                    row:SetPoint("TOPLEFT", 2, -yOffset)
                    local info = b.spellID and Compat.GetSpellInfo(b.spellID)
                    local display = Compat.FormatCastString(b.spellName or (info and info.name), b.subtext) or tostring(b.spellID or "?")
                    local spec = { actionType = "spell", spellID = b.spellID, spellName = b.spellName, subtext = b.subtext }
                    ConfigureActionRow(row, info and info.iconID or 134400, display, spec, display, true)
                    row:Show()
                    yOffset = yOffset + 27
                end
            end
        end

        -- Hide unused pooled widgets
        for i = secIdx + 1, #panel.sectionPool do panel.sectionPool[i]:Hide() end
        for i = healIdx + 1, #panel.healRowPool do panel.healRowPool[i]:Hide() end
        for i = actIdx + 1, #panel.actionRowPool do panel.actionRowPool[i]:Hide() end

        panel.scrollChild:SetHeight(math.max(350, yOffset + 6))
    end
end

-- ============================================================
-- TAB 2: DOWNRANK & HPM
-- ============================================================
local function BuildDownrankTab(panel)
    local L = ns.L

    panel.statsLbl = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.statsLbl:SetPoint("TOPLEFT", 10, -10)

    panel.recalcBtn = CreateActionButton(panel, 130, 22, L.RECALC_BTN, function()
        ns.RefreshAll(true)
    end)
    panel.recalcBtn:SetPoint("TOPRIGHT", -10, -6)

    panel.effSlider = CreateCustomSlider(panel, 280, 10, 90, 5, L.SLIDER_EFFICIENT_MIN, function(val)
        local prof = Database.GetProfile()
        prof.efficientMinPct = val
        ns.RefreshAll(false)
    end)
    panel.effSlider:SetPoint("TOPLEFT", 10, -38)

    panel.lowSlider = CreateCustomSlider(panel, 280, 5, 60, 5, L.SLIDER_LOW_MIN, function(val)
        local prof = Database.GetProfile()
        prof.lowMinPct = val
        ns.RefreshAll(false)
    end)
    panel.lowSlider:SetPoint("TOPLEFT", 320, -38)

    panel.overhealSlider = CreateCustomSlider(panel, 280, 0, 50, 5, L.SLIDER_SMART_OVERHEAL, function(val)
        local prof = Database.GetProfile()
        prof.smartOverhealPct = val
    end)
    panel.overhealSlider:SetPoint("TOPLEFT", 10, -84)

    panel.penaltyCheck = CreateCheckOption(panel, L.CHECK_FOREVER_PENALTY, function(checked)
        local prof = Database.GetProfile()
        prof.applyForeverDownrankPenalty = checked
        ns.RefreshAll(false)
    end)
    panel.penaltyCheck:SetPoint("TOPLEFT", 316, -92)

    panel.tableBox = CreateStyledBox(panel, 616, 290)
    panel.tableBox:SetPoint("TOPLEFT", 8, -134)

    panel.scroll = CreateFrame("ScrollFrame", "HeallyDownrankScroll", panel.tableBox, "UIPanelScrollFrameTemplate")
    panel.scroll:SetPoint("TOPLEFT", 6, -6)
    panel.scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    panel.scrollChild = CreateFrame("Frame", nil, panel.scroll)
    panel.scrollChild:SetSize(580, 270)
    panel.scroll:SetScrollChild(panel.scrollChild)
    panel.rows = {}

    panel.emptyLbl = panel.tableBox:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    panel.emptyLbl:SetPoint("CENTER")

    function panel:Refresh()
        local curL = ns.L
        local prof = Database.GetProfile()

        local spellKeys = {}
        for k in pairs(Downrank.calculated) do
            spellKeys[#spellKeys + 1] = k
        end
        table.sort(spellKeys)

        panel.statsLbl:SetText(string.format(curL.STATS_HEADER,
            Downrank.lastBonusHealing or 0,
            Downrank.lastPlayerLevel or (UnitLevel("player") or 1),
            #spellKeys))
        panel.recalcBtn:SetText(curL.RECALC_BTN)

        panel.effSlider.label:SetText(curL.SLIDER_EFFICIENT_MIN)
        panel.effSlider:SetValueSilent(prof.efficientMinPct or 35)

        panel.lowSlider.label:SetText(curL.SLIDER_LOW_MIN)
        panel.lowSlider:SetValueSilent(prof.lowMinPct or 20)

        panel.overhealSlider.label:SetText(curL.SLIDER_SMART_OVERHEAL)
        panel.overhealSlider:SetValueSilent(prof.smartOverhealPct or 10)

        panel.penaltyCheck.label:SetText(curL.CHECK_FOREVER_PENALTY)
        panel.penaltyCheck:SetChecked(prof.applyForeverDownrankPenalty ~= false)

        panel.emptyLbl:SetText(curL.NO_HEALS_KNOWN)
        panel.emptyLbl:SetShown(#spellKeys == 0)

        local yOffset = 0
        local rowIdx = 0

        local function GetRow(height)
            rowIdx = rowIdx + 1
            local r = panel.rows[rowIdx]
            if not r then
                r = CreateFrame("Frame", nil, panel.scrollChild)
                r.c1 = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                r.c2 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c3 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c4 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c5 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                r.c6 = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                panel.rows[rowIdx] = r
            end
            r:SetSize(576, height)
            r:SetPoint("TOPLEFT", 4, -yOffset)
            r.c1:ClearAllPoints(); r.c1:SetPoint("LEFT", 4, 0); r.c1:SetWidth(140); r.c1:SetJustifyH("LEFT")
            r.c2:ClearAllPoints(); r.c2:SetPoint("LEFT", 148, 0); r.c2:SetWidth(80); r.c2:SetJustifyH("RIGHT")
            r.c3:ClearAllPoints(); r.c3:SetPoint("LEFT", 232, 0); r.c3:SetWidth(70); r.c3:SetJustifyH("RIGHT")
            r.c4:ClearAllPoints(); r.c4:SetPoint("LEFT", 306, 0); r.c4:SetWidth(70); r.c4:SetJustifyH("RIGHT")
            r.c5:ClearAllPoints(); r.c5:SetPoint("LEFT", 380, 0); r.c5:SetWidth(60); r.c5:SetJustifyH("RIGHT")
            r.c6:ClearAllPoints(); r.c6:SetPoint("LEFT", 448, 0); r.c6:SetWidth(124); r.c6:SetJustifyH("LEFT")
            r:Show()
            yOffset = yOffset + height
            return r
        end

        for i = 1, #spellKeys do
            local sKey = spellKeys[i]
            local calc = Downrank.calculated[sKey]
            local hdr = GetRow(20)
            hdr.c1:SetText("|cff44d6ff" .. Scanner.GetHealSpellDisplayName(sKey) .. "|r")
            hdr.c2:SetText("|cffaaaaaa" .. curL.COL_HEAL .. "|r")
            hdr.c3:SetText("|cffaaaaaa" .. curL.COL_MANA .. "|r")
            hdr.c4:SetText("|cffaaaaaa" .. curL.COL_HPM .. "|r")
            hdr.c5:SetText("|cffaaaaaa" .. curL.COL_SCALE .. "|r")
            hdr.c6:SetText("|cffaaaaaa" .. curL.COL_TIERS .. "|r")

            for j = 1, #calc.ranks do
                local rk = calc.ranks[j]
                local row = GetRow(17)
                local badges = {}
                if calc.tiers.LOW and calc.tiers.LOW.spellID == rk.spellID then
                    badges[#badges + 1] = "|cff77ccff[" .. curL.TIER_BADGE_LOW .. "]|r"
                end
                if calc.tiers.EFFICIENT and calc.tiers.EFFICIENT.spellID == rk.spellID then
                    badges[#badges + 1] = "|cff44ff77[" .. curL.TIER_BADGE_EFFICIENT .. "]|r"
                end
                if calc.tiers.MAX and calc.tiers.MAX.spellID == rk.spellID then
                    badges[#badges + 1] = "|cffffbb33[" .. curL.TIER_BADGE_MAX .. "]|r"
                end

                row.c1:SetText("  " .. (rk.subtext ~= "" and rk.subtext or ("Rank " .. rk.rank)))
                row.c2:SetText(tostring(math.floor(rk.effectiveHeal + 0.5)))
                row.c3:SetText(tostring(rk.manaCost))
                row.c4:SetText(string.format("%.2f", rk.hpm))
                row.c5:SetText(tostring(rk.scalingPct) .. "%")
                row.c6:SetText(table.concat(badges, " "))
            end
            yOffset = yOffset + 6
        end

        for i = rowIdx + 1, #panel.rows do
            panel.rows[i]:Hide()
        end
        panel.scrollChild:SetHeight(math.max(270, yOffset))
    end
end

-- ============================================================
-- TAB 3: PROFILES & SETTINGS
-- ============================================================
local function BuildProfilesTab(panel)
    local L = ns.L

    panel.profBox = CreateStyledBox(panel, 616, 175)
    panel.profBox:SetPoint("TOPLEFT", 8, -8)

    panel.activeLbl = panel.profBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.activeLbl:SetPoint("TOPLEFT", 12, -16)

    panel.activeDD = CreateDropdown(panel.profBox, 240, function()
        local opts = {}
        for _, name in ipairs(Database.GetProfileNames()) do
            opts[#opts + 1] = { value = name, text = name }
        end
        return opts
    end, function()
        return Database.GetActiveProfileName()
    end, function(val)
        Database.SetActiveProfile(val)
        ns.RefreshAll(false)
    end)
    panel.activeDD:SetPoint("LEFT", panel.activeLbl, "RIGHT", 10, 0)

    panel.delProfBtn = CreateActionButton(panel.profBox, 115, 22, L.DELETE_PROFILE_BTN, function()
        Database.DeleteProfile(Database.GetActiveProfileName())
        ns.RefreshAll(false)
    end)
    panel.delProfBtn:SetPoint("LEFT", panel.activeDD, "RIGHT", 12, 0)

    panel.newLbl = panel.profBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.newLbl:SetPoint("TOPLEFT", 12, -52)

    panel.newEdit = CreateFrame("EditBox", nil, panel.profBox, "InputBoxTemplate")
    panel.newEdit:SetSize(200, 22)
    panel.newEdit:SetAutoFocus(false)
    panel.newEdit:SetPoint("LEFT", panel.newLbl, "RIGHT", 10, 0)

    panel.createBtn = CreateActionButton(panel.profBox, 90, 22, L.CREATE_BTN, function()
        local txt = (panel.newEdit:GetText() or ""):match("^%s*(.-)%s*$")
        if txt ~= "" then
            Database.CreateProfile(txt)
            panel.newEdit:SetText("")
            ns.RefreshAll(false)
        end
    end)
    panel.createBtn:SetPoint("LEFT", panel.newEdit, "RIGHT", 10, 0)

    panel.copyLbl = panel.profBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.copyLbl:SetPoint("TOPLEFT", 12, -90)

    local copySource = nil
    panel.copyDD = CreateDropdown(panel.profBox, 200, function()
        local opts = {}
        local cur = Database.GetActiveProfileName()
        for _, name in ipairs(Database.GetProfileNames()) do
            if name ~= cur then
                opts[#opts + 1] = { value = name, text = name }
            end
        end
        if #opts == 0 then
            opts[1] = { value = "", text = "-" }
        end
        return opts
    end, function()
        return copySource or ""
    end, function(val)
        copySource = val
    end)
    panel.copyDD:SetPoint("LEFT", panel.copyLbl, "RIGHT", 10, 0)

    panel.copyBtn = CreateActionButton(panel.profBox, 90, 22, L.COPY_BTN, function()
        if copySource and copySource ~= "" then
            Database.CopyProfile(copySource)
            ns.RefreshAll(false)
        end
    end)
    panel.copyBtn:SetPoint("LEFT", panel.copyDD, "RIGHT", 10, 0)

    panel.resetBtn = CreateActionButton(panel.profBox, 210, 24, L.RESET_PROFILE_BTN, function()
        Database.ResetActiveProfile()
        ns.RefreshAll(false)
        ns.Print(ns.L.RESET_DONE_MSG)
    end)
    panel.resetBtn:SetPoint("TOPLEFT", 12, -132)

    -- Settings box
    panel.setBox = CreateStyledBox(panel, 616, 232)
    panel.setBox:SetPoint("TOPLEFT", panel.profBox, "BOTTOMLEFT", 0, -10)

    panel.setTitle = panel.setBox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.setTitle:SetPoint("TOPLEFT", 12, -10)

    panel.langLbl = panel.setBox:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.langLbl:SetPoint("TOPLEFT", 12, -38)
    panel.langDD = CreateDropdown(panel.setBox, 200, function()
        local curL = ns.L
        return {
            { value = "auto", text = curL.LANG_AUTO },
            { value = "es", text = curL.LANG_ES },
            { value = "en", text = curL.LANG_EN },
        }
    end, function()
        return Database.GetProfile().language or "auto"
    end, function(val)
        Database.GetProfile().language = val
        ConfigFrame.RefreshAllTabs()
    end)
    panel.langDD:SetPoint("LEFT", panel.langLbl, "RIGHT", 10, 0)

    panel.minimapCheck = CreateCheckOption(panel.setBox, L.CHECK_MINIMAP, function(checked)
        Database.GetProfile().showMinimap = checked
        ns.MinimapButton.UpdateVisibility()
    end)
    panel.minimapCheck:SetPoint("TOPLEFT", 10, -72)

    panel.ttHintCheck = CreateCheckOption(panel.setBox, L.CHECK_TOOLTIP_HINT, function(checked)
        Database.GetProfile().showTooltipHint = checked
    end)
    panel.ttHintCheck:SetPoint("TOPLEFT", 10, -102)

    panel.ttBindsCheck = CreateCheckOption(panel.setBox, L.CHECK_TOOLTIP_BINDS, function(checked)
        Database.GetProfile().showTooltipBinds = checked
    end)
    panel.ttBindsCheck:SetPoint("TOPLEFT", 10, -132)

    panel.castDownCheck = CreateCheckOption(panel.setBox, L.CHECK_CAST_ON_DOWN, function(checked)
        Database.GetProfile().castOnDown = checked
        ns.ClickCast.Rebuild()
    end)
    panel.castDownCheck:SetPoint("TOPLEFT", 10, -162)

    function panel:Refresh()
        local curL = ns.L
        local prof = Database.GetProfile()

        panel.activeLbl:SetText(curL.PROFILE_ACTIVE_LABEL)
        panel.activeDD:RefreshText()
        panel.delProfBtn:SetText(curL.DELETE_PROFILE_BTN)
        panel.delProfBtn:SetEnabled(#Database.GetProfileNames() > 1)

        panel.newLbl:SetText(curL.PROFILE_NEW_LABEL)
        panel.createBtn:SetText(curL.CREATE_BTN)
        panel.copyLbl:SetText(curL.COPY_FROM_LABEL)
        panel.copyDD:RefreshText()
        panel.copyBtn:SetText(curL.COPY_BTN)
        panel.resetBtn:SetText(curL.RESET_PROFILE_BTN)

        panel.setTitle:SetText(curL.SETTINGS_TITLE)
        panel.langLbl:SetText(curL.LANGUAGE_LABEL)
        panel.langDD:RefreshText()

        panel.minimapCheck.label:SetText(curL.CHECK_MINIMAP)
        panel.minimapCheck:SetChecked(prof.showMinimap ~= false)

        panel.ttHintCheck.label:SetText(curL.CHECK_TOOLTIP_HINT)
        panel.ttHintCheck:SetChecked(prof.showTooltipHint ~= false)

        panel.ttBindsCheck.label:SetText(curL.CHECK_TOOLTIP_BINDS)
        panel.ttBindsCheck:SetChecked(prof.showTooltipBinds and true or false)

        panel.castDownCheck.label:SetText(curL.CHECK_CAST_ON_DOWN)
        panel.castDownCheck:SetChecked(prof.castOnDown ~= false)
    end
end

-- ============================================================
-- MAIN WINDOW (3 TABS)
-- ============================================================
local function SelectTab(idx)
    activeTab = idx
    CloseDropdownMenu()
    if tabPanels[1] and tabPanels[1].StopCapture then
        tabPanels[1].StopCapture()
    end
    for i = 1, #tabPanels do
        if i == idx then
            tabPanels[i]:Show()
            tabButtons[i]:SetBackdropColor(0.18, 0.28, 0.44, 0.98)
            tabButtons[i]:SetBackdropBorderColor(0.45, 0.72, 1.0, 1)
            if tabPanels[i].Refresh then
                tabPanels[i]:Refresh()
            end
        else
            tabPanels[i]:Hide()
            tabButtons[i]:SetBackdropColor(0.10, 0.11, 0.15, 0.9)
            tabButtons[i]:SetBackdropBorderColor(0.30, 0.34, 0.42, 0.9)
        end
    end
end

function ConfigFrame.RefreshAllTabs()
    if not mainFrame then
        return
    end
    local L = ns.L
    mainFrame.titleText:SetText(L.ADDON_TITLE)
    mainFrame.subtitleText:SetText(L.ADDON_SUBTITLE)

    local tabNames = { L.TAB_BINDINGS, L.TAB_DOWNRANK, L.TAB_PROFILES }
    for i = 1, #tabButtons do
        tabButtons[i].label:SetText(tabNames[i])
    end

    if tabPanels[activeTab] and tabPanels[activeTab].Refresh then
        tabPanels[activeTab]:Refresh()
    end
end

function ConfigFrame.RefreshIfShown()
    if mainFrame and mainFrame:IsShown() then
        ConfigFrame.RefreshAllTabs()
    end
end

local function CreateMainFrame()
    mainFrame = CreateFrame("Frame", "HeallyConfigFrame", UIParent, "BackdropTemplate")
    mainFrame:SetSize(652, 512)
    mainFrame:SetPoint("CENTER")
    mainFrame:SetFrameStrata("DIALOG")
    mainFrame:SetMovable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetClampedToScreen(true)
    mainFrame:SetBackdrop(BACKDROP_DARK)
    mainFrame:SetBackdropColor(0.06, 0.07, 0.10, 0.96)
    mainFrame:SetBackdropBorderColor(0.40, 0.46, 0.58, 1.0)
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", mainFrame.StopMovingOrSizing)
    mainFrame:SetScript("OnHide", function()
        CloseDropdownMenu()
        if tabPanels[1] and tabPanels[1].StopCapture then
            tabPanels[1].StopCapture()
        end
        if customDialog and customDialog:IsShown() then
            customDialog:Hide()
        end
    end)
    table.insert(UISpecialFrames, "HeallyConfigFrame")

    mainFrame.titleText = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    mainFrame.titleText:SetPoint("TOPLEFT", 14, -12)
    mainFrame.titleText:SetTextColor(0.35, 0.85, 1.0)

    mainFrame.subtitleText = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    mainFrame.subtitleText:SetPoint("LEFT", mainFrame.titleText, "RIGHT", 10, -1)
    mainFrame.subtitleText:SetTextColor(0.75, 0.78, 0.84)

    local closeBtn = CreateFrame("Button", nil, mainFrame, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -4, -4)

    local tabCount = 3
    local tabW = 206
    for i = 1, tabCount do
        local tb = CreateFrame("Button", nil, mainFrame, "BackdropTemplate")
        tb:SetSize(tabW, 24)
        tb:SetPoint("TOPLEFT", 10 + (i - 1) * (tabW + 7), -38)
        tb:SetBackdrop(BACKDROP_PANEL)
        tb.label = tb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        tb.label:SetPoint("CENTER")
        tb:SetScript("OnClick", function()
            SelectTab(i)
        end)
        tabButtons[i] = tb

        local panel = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
        panel:SetSize(632, 434)
        panel:SetPoint("TOPLEFT", 10, -68)
        panel:SetBackdrop(BACKDROP_PANEL)
        panel:SetBackdropColor(0.08, 0.09, 0.12, 0.75)
        panel:SetBackdropBorderColor(0.28, 0.32, 0.40, 0.9)
        panel:Hide()
        tabPanels[i] = panel
    end

    BuildBindingsTab(tabPanels[1])
    BuildDownrankTab(tabPanels[2])
    BuildProfilesTab(tabPanels[3])

    ConfigFrame.RefreshAllTabs()
    SelectTab(1)
    mainFrame:Hide()
end

function ConfigFrame.Toggle()
    if not mainFrame then
        CreateMainFrame()
    end
    if mainFrame:IsShown() then
        mainFrame:Hide()
    else
        mainFrame:Show()
        ConfigFrame.RefreshAllTabs()
    end
end

function ConfigFrame.RegisterBlizzardOptions()
    if ConfigFrame._optionsRegistered then
        return
    end
    ConfigFrame._optionsRegistered = true

    local L = ns.L
    local panel = CreateFrame("Frame", "HeallyBlizzardOptionsPanel", UIParent)
    panel.name = "Heally"

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText(L.ADDON_TITLE)
    title:SetTextColor(0.35, 0.85, 1.0)

    local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetWidth(540)
    desc:SetJustifyH("LEFT")
    desc:SetText(L.BLIZZ_OPT_DESC)

    local openBtn = CreateActionButton(panel, 220, 28, L.OPEN_CONFIG_BTN, function()
        ConfigFrame.Toggle()
    end)
    openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)

    local minimapCb = CreateCheckOption(panel, L.CHECK_MINIMAP, function(checked)
        ns.Database.GetProfile().showMinimap = checked
        if ns.MinimapButton and ns.MinimapButton.UpdateVisibility then
            ns.MinimapButton.UpdateVisibility()
        end
    end)
    minimapCb:SetPoint("TOPLEFT", openBtn, "BOTTOMLEFT", -2, -16)

    local ttHintCb = CreateCheckOption(panel, L.CHECK_TOOLTIP_HINT, function(checked)
        ns.Database.GetProfile().showTooltipHint = checked
    end)
    ttHintCb:SetPoint("TOPLEFT", minimapCb, "BOTTOMLEFT", 0, -6)

    local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", ttHintCb, "BOTTOMLEFT", 2, -16)
    hint:SetText(L.SLASH_HINT)

    panel:SetScript("OnShow", function()
        local curL = ns.L
        local prof = ns.Database.GetProfile()
        title:SetText(curL.ADDON_TITLE)
        desc:SetText(curL.BLIZZ_OPT_DESC)
        openBtn:SetText(curL.OPEN_CONFIG_BTN)
        minimapCb.label:SetText(curL.CHECK_MINIMAP)
        minimapCb:SetChecked(prof.showMinimap ~= false)
        ttHintCb.label:SetText(curL.CHECK_TOOLTIP_HINT)
        ttHintCb:SetChecked(prof.showTooltipHint ~= false)
        hint:SetText(curL.SLASH_HINT)
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, "Heally")
        category.ID = "Heally"
        Settings.RegisterAddOnCategory(category)
        ConfigFrame.settingsCategory = category
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end

function Heally_OnAddonCompartmentClick(_, buttonName)
    if buttonName == "RightButton" then
        ns.RefreshAll(true)
    else
        ConfigFrame.Toggle()
    end
end
