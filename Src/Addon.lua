moonsx = {
    MEDIA_TEXTURE = "Interface\\AddOns\\moonsx\\Media\\Textures\\",
    MEDIA_MUSIC = "Interface\\AddOns\\moonsx\\Media\\Music\\"
}

function moonsx:RegisterSlashCommands()
    -- 全局赋值，避免仅写 SlashCmdList 在部分客户端未挂上
    _G.SLASH_MOONSX1 = "/moonsx"
    _G.SLASH_MOONSX2 = "/msx"
    SlashCmdList["MOONSX"] = function()
        local ok, err = pcall(function()
            moonsx:OpenOptions()
        end)
        if not ok then
            moonsx:Notify("打开设置失败：" .. tostring(err), true)
        end
    end
end

function moonsx:OnInitialize()
    -- 最先注册：后续任一步失败都不能让 /moonsx 消失
    self:RegisterSlashCommands()

    local okInit, errInit = pcall(function()
        self:InitDb()
        for key, data in pairs(self.textures) do
            if self.builtInTextureKeys[key] then
                self:WarnIfTextureNotPowerOfTwo(data)
            end
        end

        local okAnim, errAnim = pcall(function()
            self:InitAnimationFrame()
        end)
        if not okAnim then
            self:Notify("动画框初始化失败：" .. tostring(errAnim), true)
        end

        -- 设置窗懒创建：首次 /moonsx、小地图或插件栏打开时由 OpenOptions 兜底构建，
        -- 加载期不建四页控件与主题注册（约 120 个重绘闭包）

        if self.InitMinimap then
            self:InitMinimap()
        end

        if self.UpdateLustWatch then
            self:UpdateLustWatch()
        end
    end)

    if not okInit then
        self:Notify("插件初始化异常：" .. tostring(errInit), true)
    end

    -- 再写一次，防止被其它逻辑覆盖；进游戏后再确认一次
    self:RegisterSlashCommands()
    if not self._slashLoginHooked then
        self._slashLoginHooked = true
        local login = CreateFrame("Frame")
        login:RegisterEvent("PLAYER_LOGIN")
        login:SetScript("OnEvent", function(frame)
            frame:UnregisterAllEvents()
            moonsx:RegisterSlashCommands()
        end)
    end
end

function moonsx:Notify(message, isError)
    if not message or message == "" then
        return
    end
    print("|cff55aaffmoonsx|r: " .. message)
    if UIErrorsFrame and UIErrorsFrame.AddMessage then
        if isError then
            UIErrorsFrame:AddMessage(message, 1.0, 0.35, 0.35, 1.0)
        else
            UIErrorsFrame:AddMessage(message, 0.55, 0.82, 1.0, 1.0)
        end
    end
end

function moonsx:GetMediaItems(collection, markCustom)
    local items = {}
    if type(collection) ~= "table" then
        return items
    end

    for key, data in pairs(collection) do
        if type(data) == "table" then
            local name = data.displayName or key
            if markCustom and data.custom then
                name = name .. "（自定义）"
            end
            table.insert(items, {
                key = key,
                name = name
            })
        end
    end

    table.sort(items, function(a, b)
        return a.name < b.name
    end)
    return items
end

-- 插件栏（Addon Compartment）入口：与小地图按钮一致，左键设置 / 右键试播
function moonsx_OnAddonCompartmentClick(_, mouseButton)
    if mouseButton == "RightButton" then
        moonsx:Trigger(true)
    else
        moonsx:OpenOptions()
    end
end

function moonsx_OnAddonCompartmentEnter(_, menuButton)
    if not GameTooltip then
        return
    end
    GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
    GameTooltip:SetText("moonsx")
    GameTooltip:AddLine("左键：设置", 0.85, 0.85, 0.85)
    GameTooltip:AddLine("右键：试播", 0.85, 0.85, 0.85)
    GameTooltip:Show()
end

function moonsx_OnAddonCompartmentLeave()
    if GameTooltip then
        GameTooltip:Hide()
    end
end
