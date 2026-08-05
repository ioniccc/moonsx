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

        local okOpt, errOpt = pcall(function()
            self:InitOptions()
        end)
        if not okOpt then
            self:Notify("设置界面初始化失败：" .. tostring(errOpt), true)
        end

        if self.InitMinimap then
            self:InitMinimap()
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
