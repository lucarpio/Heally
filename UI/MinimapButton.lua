local _, ns = ...

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local button = nil

local function UpdatePosition()
    if not button or not Minimap then
        return
    end
    local angle = math.rad((HeallyDB and HeallyDB.minimapAngle) or 220)
    local radius = 80
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function MinimapButton.UpdateVisibility()
    if not button then
        return
    end
    local prof = ns.Database.GetProfile()
    if prof.showMinimap ~= false then
        button:Show()
        UpdatePosition()
    else
        button:Hide()
    end
end

function MinimapButton.Init()
    if button then
        MinimapButton.UpdateVisibility()
        return
    end

    button = CreateFrame("Button", "HeallyMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = button:CreateTexture(nil, "OVERLAY")
    overlay:SetSize(53, 53)
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetPoint("TOPLEFT")

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20)
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    bg:SetPoint("CENTER", 0, 1)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetTexture("Interface\\Icons\\Spell_Holy_Heal")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("CENTER", 0, 1)

    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "LeftButton" then
            ns.ConfigFrame.Toggle()
        elseif mouseButton == "RightButton" then
            ns.RefreshAll(true)
        end
    end)

    button:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = Minimap:GetEffectiveScale()
            cx, cy = cx / scale, cy / scale
            local angle = math.deg(math.atan2(cy - my, cx - mx))
            HeallyDB.minimapAngle = angle
            UpdatePosition()
        end)
    end)

    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
    end)

    button:SetScript("OnEnter", function(self)
        local L = ns.L
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.MINIMAP_TT_TITLE, 0.35, 0.85, 1.0)
        GameTooltip:AddLine(L.MINIMAP_TT_LEFT, 1, 1, 1)
        GameTooltip:AddLine(L.MINIMAP_TT_RIGHT, 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)

    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    MinimapButton.UpdateVisibility()
end
