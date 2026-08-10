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

    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnClick", function(_, mouseButton)
        -- 拖拽结束的抬起会跟一次 OnClick：吞掉，避免拖完误开设置
        if button._suppressClick then
            button._suppressClick = nil
            return
        end
        if mouseButton == "RightButton" then
            moonsx:Trigger(true)
        else
            moonsx:OpenOptions()
        end
    end)

    button:SetScript("OnEnter", function(self)
        if not GameTooltip then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("moonsx")
        GameTooltip:AddLine("左键：设置", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("右键：试播", 0.85, 0.85, 0.85)
        GameTooltip:AddLine("拖动：移动位置", 0.85, 0.85, 0.85)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        if GameTooltip then
            GameTooltip:Hide()
        end
    end)

    self.minimapButton = button
    self.minimapButton:RegisterForDrag("LeftButton")

    self.minimapButton:SetScript("OnDragStart", function(btn)
        btn._dragged = nil
        btn:SetScript("OnUpdate", function()
            btn._dragged = true
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local scale = UIParent:GetEffectiveScale()

            cx = cx / scale
            cy = cy / scale

            -- Lua 5.3+ 语义的 atan(y, x)；atan2 已从客户端移除
            local angle = math.deg(math.atan(cy - my, cx - mx))
            moonsx.db.minimap.angle = angle
            moonsx:UpdateMinimapButtonPosition()
        end)
        moonsx:UpdateMinimapButtonPosition()
    end)

    self.minimapButton:SetScript("OnDragStop", function(btn)
        btn:SetScript("OnUpdate", nil)
        if btn._dragged then
            btn._dragged = nil
            btn._suppressClick = true
        end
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
