function moonsx:CreateMinimapButton()
    local button = CreateFrame("Button", "moonsxMinimapButton", Minimap)

    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetMovable(true)
    button:SetNormalTexture("Interface\\AddOns\\moonsx\\moonsx.tga")

    local icon = button:GetNormalTexture()
    if icon then
        icon:ClearAllPoints()
        icon:SetSize(20, 20)
        icon:SetPoint("CENTER", button, "CENTER")
    end

    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local overlay = button:CreateTexture(nil, "OVERLAY")
    overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    overlay:SetSize(54, 54)
    overlay:SetPoint("TOPLEFT")

    button:SetScript("OnClick", function()
        moonsx:OpenOptions()
    end)

    self.minimapButton = button
    self.minimapButton:RegisterForDrag("LeftButton")

    self.minimapButton:SetScript("OnDragStart", function(btn)
        btn:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()

            cx = cx / scale
            cy = cy / scale

            local angle = math.deg(math.atan2(cy - my, cx - mx))
            moonsx.db.minimap.angle = angle
            moonsx:UpdateMinimapButtonPosition()
        end)
        moonsx:UpdateMinimapButtonPosition()
    end)

    self.minimapButton:SetScript("OnDragStop", function(btn)
        btn:SetScript("OnUpdate", nil)
    end)
end

function moonsx:UpdateMinimapButtonPosition()
    local angle = math.rad(self.db.minimap.angle or 45)
    local radius = 80

    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius

    self.minimapButton:ClearAllPoints()
    self.minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
    self.minimapButton:Show()
end

function moonsx:InitMinimap()
    local function TryMinimap()
        if not Minimap then
            return false, "Minimap 不可用"
        end
        if not self.minimapButton then
            self:CreateMinimapButton()
        end
        self:UpdateMinimapButtonPosition()
        return true
    end

    local ok, err = pcall(function()
        local ready, reason = TryMinimap()
        if not ready then
            error(reason or "unknown")
        end
    end)
    if ok then
        return
    end

    self:Notify("小地图按钮延后创建：" .. tostring(err), true)
    local retry = CreateFrame("Frame")
    retry:RegisterEvent("PLAYER_LOGIN")
    retry:SetScript("OnEvent", function(frame)
        frame:UnregisterAllEvents()
        local ok2, err2 = pcall(function()
            local ready, reason = TryMinimap()
            if not ready then
                error(reason or "unknown")
            end
        end)
        if not ok2 then
            moonsx:Notify("小地图按钮创建失败：" .. tostring(err2), true)
        end
    end)
end

-- 兼容旧名（若有外部调用）
function moonsx:InitCommands()
    if self.RegisterSlashCommands then
        self:RegisterSlashCommands()
    end
    self:InitMinimap()
end
