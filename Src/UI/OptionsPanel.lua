local UI = moonsx.UI

local optionsFrame
local previewFrame
local previewTexture
local summaryText

local previewFrameIndex = 0
local previewAccum = 0
local previewSpinAngle = 0
local previewParams = nil

local soundChannels = {
    { key = "Master", name = "主音量" },
    { key = "SFX", name = "音效 (SFX)" },
    { key = "Music", name = "音乐" },
    { key = "Ambience", name = "环境音" },
    { key = "Dialog", name = "对话" }
}

local function MediaName(collection, key)
    local data = collection and collection[key]
    if data and data.displayName then
        return data.displayName
    end
    return key or "—"
end

local function ChannelName(key)
    for _, item in ipairs(soundChannels) do
        if item.key == key then
            return item.name
        end
    end
    return key or "—"
end

local function FitPreviewTexture(params)
    if not previewTexture then
        return
    end

    local maxSide = 220
    if params and params.circular then
        local side = (params.spin and (maxSide * 1.42)) or maxSide
        previewTexture:ClearAllPoints()
        previewTexture:SetSize(side, side)
        previewTexture:SetPoint("CENTER")
        return
    end

    local dw, dh = moonsx:GetDisplayDimensions(params)
    local scale = maxSide / math.max(dw, dh, 1)
    previewTexture:ClearAllPoints()
    previewTexture:SetSize(
        math.max(1, math.floor(dw * scale + 0.5)),
        math.max(1, math.floor(dh * scale + 0.5))
    )
    previewTexture:SetPoint("CENTER")
end

local function RefreshSummary()
    if not summaryText or not moonsx.db then
        return
    end
    local anim = MediaName(moonsx.textures, moonsx.db.selectedTexture)
    local sound = MediaName(moonsx.sounds, moonsx.db.selectedSound)
    local channel = ChannelName(moonsx.db.selectedChannel)
    summaryText:SetText(anim .. "  ·  " .. sound .. "  ·  " .. channel)
end

local function UpdatePreview()
    if not previewTexture or not moonsx.db or not moonsx.textures then
        return
    end

    local params = moonsx.textures[moonsx.db.selectedTexture]
    if not params then
        moonsx:ClearTexture(previewTexture)
        previewParams = nil
        RefreshSummary()
        return
    end

    previewParams = params
    previewFrameIndex = 0
    previewAccum = 0
    previewSpinAngle = 0
    previewTexture:SetTexture(params.path)
    moonsx:SetCircularMaskEnabled(previewTexture, params.circular and true or false)
    moonsx:SetTextureRotation(previewTexture, 0)
    FitPreviewTexture(params)
    moonsx:SetAtlasFrame(previewTexture, 0, params)
    RefreshSummary()
end

local function StartPreviewAnimation()
    if not previewFrame then
        return
    end

    previewFrame:SetScript("OnUpdate", function(_, elapsed)
        if not previewParams then
            return
        end

        local state = {
            frameIndex = previewFrameIndex,
            accum = previewAccum,
            spinAngle = previewSpinAngle
        }
        local frameIndex, accum, spinAngle, changed = moonsx.AdvanceFrameState(
            state,
            elapsed,
            previewParams,
            { applySpin = true }
        )
        previewFrameIndex = frameIndex
        previewAccum = accum
        previewSpinAngle = spinAngle
        if previewParams.circular and previewParams.spin then
            moonsx:SetTextureRotation(previewTexture, previewSpinAngle)
        else
            moonsx:SetTextureRotation(previewTexture, 0)
        end
        if changed then
            moonsx:SetAtlasFrame(previewTexture, previewFrameIndex, previewParams)
        end
    end)
end

local function MakePage(parent)
    local page = CreateFrame("Frame", nil, parent)
    page:SetAllPoints()
    page:Hide()
    return page
end

function moonsx:InitOptions()
    if optionsFrame then
        return
    end

    local T = UI.Theme
    local WIN_W, WIN_H = 820, 560
    local PAGE_W = 400

    optionsFrame = UI.CreateWindow("moonsxOptionsFrame", WIN_W, WIN_H, "MOONSX", "设置")
    local contentTop = optionsFrame.contentTop

    local leftPanel = UI.CreatePanel(optionsFrame)
    leftPanel:SetPoint("TOPLEFT", 18, contentTop)
    leftPanel:SetPoint("BOTTOMLEFT", 18, 18)
    leftPanel:SetWidth(PAGE_W)

    local rightPanel = UI.CreatePanel(optionsFrame)
    rightPanel:SetPoint("TOPRIGHT", -18, contentTop)
    rightPanel:SetPoint("BOTTOMRIGHT", -18, 18)
    rightPanel:SetWidth(360)

    local pages = {
        media = MakePage(leftPanel),
        play = MakePage(leftPanel),
        trigger = MakePage(leftPanel)
    }

    local tabBar = UI.CreateTabBar(leftPanel, {
        { key = "media", label = "素材" },
        { key = "play", label = "播放" },
        { key = "trigger", label = "触发" }
    }, function(key)
        for id, page in pairs(pages) do
            if id == key then
                page:Show()
            else
                page:Hide()
            end
        end
        if UI.activeDropdown then
            UI.activeDropdown()
        end
    end)
    tabBar:SetPoint("TOPLEFT", 14, -12)

    -- ========== 素材页 ==========
    local mediaPage = pages.media
    local mediaTitle = UI.CreateSectionTitle(mediaPage, "素材")
    mediaTitle:SetPoint("TOPLEFT", 16, -52)

    local textureDropdown = UI.CreateDropdown(mediaPage, "动画", 368, function()
        return moonsx:GetMediaItems(moonsx.textures, true)
    end, function()
        return self.db.selectedTexture
    end, function(value)
        self.db.selectedTexture = value
        local ok, err = pcall(UpdatePreview)
        if not ok then
            moonsx:Notify("预览更新失败：" .. tostring(err), true)
        end
    end)
    textureDropdown:SetPoint("TOPLEFT", 16, -82)

    local soundDropdown = UI.CreateDropdown(mediaPage, "音乐", 368, function()
        return moonsx:GetMediaItems(moonsx.sounds, true)
    end, function()
        return self.db.selectedSound
    end, function(value)
        self.db.selectedSound = value
        RefreshSummary()
    end)
    soundDropdown:SetPoint("TOPLEFT", 16, -138)

    local channelDropdown = UI.CreateDropdown(mediaPage, "声道", 368, function()
        return soundChannels
    end, function()
        return self.db.selectedChannel
    end, function(value)
        self.db.selectedChannel = value
        RefreshSummary()
    end)
    channelDropdown:SetPoint("TOPLEFT", 16, -194)

    local displayTitle = UI.CreateSectionTitle(mediaPage, "显示")
    displayTitle:SetPoint("TOPLEFT", 16, -258)

    local sizeLabel = UI.CreateText(mediaPage, "显示尺寸", "small")
    sizeLabel:SetPoint("TOPLEFT", 18, -290)
    sizeLabel:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    local sizeMinus = UI.CreateButton(mediaPage, "−", 34, 26)
    sizeMinus:SetPoint("TOPLEFT", 16, -310)

    local sizeValue = UI.CreateText(mediaPage, "256 像素", "small")
    sizeValue:SetPoint("LEFT", sizeMinus, "RIGHT", 8, 0)
    sizeValue:SetWidth(72)
    sizeValue:SetJustifyH("CENTER")
    sizeValue:SetTextColor(T.title[1], T.title[2], T.title[3])

    local sizePlus = UI.CreateButton(mediaPage, "+", 34, 26)
    sizePlus:SetPoint("LEFT", sizeValue, "RIGHT", 8, 0)

    local aspectRow = UI.CreateToggleRow(mediaPage, "保持比例", 368, function()
        return self.db.keepAspect ~= false
    end, function(value)
        self.db.keepAspect = value
    end, UpdatePreview)
    aspectRow:SetPoint("TOPLEFT", 16, -350)

    local function RefreshDisplayControls()
        sizeValue:SetText(tostring(self.db.displaySize or 256) .. " 像素")
    end

    local function ChangeDisplaySize(delta)
        self.db.displaySize = self:ClampDisplaySize((self.db.displaySize or 256) + delta)
        RefreshDisplayControls()
        UpdatePreview()
    end

    sizeMinus:SetScript("OnClick", function()
        ChangeDisplaySize(-32)
    end)
    sizePlus:SetScript("OnClick", function()
        ChangeDisplaySize(32)
    end)
    RefreshDisplayControls()

    local customMediaButton = UI.CreateButton(mediaPage, "管理自定义素材…", 368, 30)
    customMediaButton:SetPoint("TOPLEFT", 16, -400)
    customMediaButton:SetScript("OnClick", function()
        self:OpenCustomMedia()
    end)

    -- ========== 播放页 ==========
    local playPage = pages.play
    local playTitle = UI.CreateSectionTitle(playPage, "播放")
    playTitle:SetPoint("TOPLEFT", 16, -52)

    local randomMixRow
    local randomRow = UI.CreateToggleRow(playPage, "随机动画（绑定音乐）", 368, function()
        return self.db.randomize
    end, function(value)
        self.db.randomize = value
        if randomMixRow then
            if value then
                randomMixRow:Show()
            else
                randomMixRow:Hide()
            end
        end
    end)
    randomRow:SetPoint("TOPLEFT", 16, -90)

    randomMixRow = UI.CreateToggleRow(playPage, "随机混搭（动画与音乐分别随机）", 368, function()
        return self.db.randomMix
    end, function(value)
        self.db.randomMix = value
    end)
    randomMixRow:SetPoint("TOPLEFT", 16, -128)
    if not self.db.randomize then
        randomMixRow:Hide()
    end

    local stopMusicRow = UI.CreateToggleRow(playPage, "打断游戏音乐", 368, function()
        return self.db.stopGameMusic
    end, function(value)
        self.db.stopGameMusic = value
    end)
    stopMusicRow:SetPoint("TOPLEFT", 16, -166)

    local unlockRow = UI.CreateToggleRow(playPage, "解锁位置（可拖动动画框）", 368, function()
        return self.db.moveMode
    end, function(value)
        self.db.moveMode = value
        if value then
            self:EnableMoveMode()
        else
            self:DisableMoveMode()
        end
    end)
    unlockRow:SetPoint("TOPLEFT", 16, -204)

    local playTip = UI.CreateText(playPage, "提示：试播在右侧随时可用；关闭设置会停止试播；解锁位置后可拖动动画框。", "small")
    playTip:SetPoint("TOPLEFT", 18, -260)
    playTip:SetWidth(360)
    playTip:SetJustifyH("LEFT")
    playTip:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    -- ========== 触发页 ==========
    local triggerPage = pages.trigger
    local function TriggerDb()
        self.db.trigger = self.db.trigger or {}
        return self.db.trigger
    end

    local triggerTitle = UI.CreateSectionTitle(triggerPage, "触发")
    triggerTitle:SetPoint("TOPLEFT", 16, -52)

    local durationLabel = UI.CreateText(triggerPage, "播放时长", "small")
    durationLabel:SetPoint("TOPLEFT", 18, -90)
    durationLabel:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    local durationMinus = UI.CreateButton(triggerPage, "−", 34, 26)
    durationMinus:SetPoint("TOPLEFT", 16, -110)
    local durationValue = UI.CreateText(triggerPage, "40 秒", "small")
    durationValue:SetPoint("LEFT", durationMinus, "RIGHT", 8, 0)
    durationValue:SetWidth(72)
    durationValue:SetJustifyH("CENTER")
    durationValue:SetTextColor(T.title[1], T.title[2], T.title[3])
    local durationPlus = UI.CreateButton(triggerPage, "+", 34, 26)
    durationPlus:SetPoint("LEFT", durationValue, "RIGHT", 8, 0)

    local cooldownLabel = UI.CreateText(triggerPage, "触发冷却", "small")
    cooldownLabel:SetPoint("TOPLEFT", 200, -90)
    cooldownLabel:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    local cooldownMinus = UI.CreateButton(triggerPage, "−", 34, 26)
    cooldownMinus:SetPoint("TOPLEFT", 198, -110)
    local cooldownValue = UI.CreateText(triggerPage, "0 秒", "small")
    cooldownValue:SetPoint("LEFT", cooldownMinus, "RIGHT", 8, 0)
    cooldownValue:SetWidth(72)
    cooldownValue:SetJustifyH("CENTER")
    cooldownValue:SetTextColor(T.title[1], T.title[2], T.title[3])
    local cooldownPlus = UI.CreateButton(triggerPage, "+", 34, 26)
    cooldownPlus:SetPoint("LEFT", cooldownValue, "RIGHT", 8, 0)

    local function RefreshTriggerControls()
        local trig = TriggerDb()
        durationValue:SetText(tostring(trig.duration or 40) .. " 秒")
        cooldownValue:SetText(tostring(trig.cooldown or 0) .. " 秒")
    end

    local function ChangeDuration(delta)
        local trig = TriggerDb()
        trig.duration = math.max(5, math.min(120, (trig.duration or 40) + delta))
        RefreshTriggerControls()
    end

    local function ChangeCooldown(delta)
        local trig = TriggerDb()
        trig.cooldown = math.max(0, math.min(600, (trig.cooldown or 0) + delta))
        RefreshTriggerControls()
    end

    durationMinus:SetScript("OnClick", function()
        ChangeDuration(-5)
    end)
    durationPlus:SetScript("OnClick", function()
        ChangeDuration(5)
    end)
    cooldownMinus:SetScript("OnClick", function()
        ChangeCooldown(-10)
    end)
    cooldownPlus:SetScript("OnClick", function()
        ChangeCooldown(10)
    end)
    RefreshTriggerControls()

    local instanceRow = UI.CreateToggleRow(triggerPage, "仅副本/地下城", 368, function()
        return TriggerDb().onlyInInstance
    end, function(value)
        TriggerDb().onlyInInstance = value
    end)
    instanceRow:SetPoint("TOPLEFT", 16, -158)

    local combatRow = UI.CreateToggleRow(triggerPage, "仅战斗中", 368, function()
        return TriggerDb().onlyInCombat
    end, function(value)
        TriggerDb().onlyInCombat = value
    end)
    combatRow:SetPoint("TOPLEFT", 16, -196)

    local enableAnimRow = UI.CreateToggleRow(triggerPage, "播放动画", 368, function()
        return TriggerDb().enableAnimation ~= false
    end, function(value)
        TriggerDb().enableAnimation = value
    end)
    enableAnimRow:SetPoint("TOPLEFT", 16, -234)

    local enableSoundRow = UI.CreateToggleRow(triggerPage, "播放音乐", 368, function()
        return TriggerDb().enableSound ~= false
    end, function(value)
        TriggerDb().enableSound = value
    end)
    enableSoundRow:SetPoint("TOPLEFT", 16, -272)

    local triggerTip = UI.CreateText(triggerPage, "完整精灵动画会按帧数播完一遍；圆形慢旋素材使用上方播放时长。", "small")
    triggerTip:SetPoint("TOPLEFT", 18, -320)
    triggerTip:SetWidth(360)
    triggerTip:SetJustifyH("LEFT")
    triggerTip:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    -- ========== 右侧预览（固定） ==========
    local previewTitle = UI.CreateSectionTitle(rightPanel, "预览")
    previewTitle:SetPoint("TOPLEFT", 16, -12)

    summaryText = UI.CreateText(rightPanel, "", "small")
    summaryText:SetPoint("TOPLEFT", 18, -42)
    summaryText:SetWidth(320)
    summaryText:SetJustifyH("LEFT")
    summaryText:SetTextColor(T.muted[1], T.muted[2], T.muted[3])

    previewFrame = CreateFrame("Frame", nil, rightPanel, "BackdropTemplate")
    previewFrame:SetPoint("TOPLEFT", 24, -70)
    previewFrame:SetPoint("BOTTOMRIGHT", -24, 78)
    previewFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })
    previewFrame:SetBackdropColor(T.panelInner[1], T.panelInner[2], T.panelInner[3], T.panelInner[4])
    previewFrame:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], 0.55)

    local previewGlow = previewFrame:CreateTexture(nil, "BACKGROUND", nil, 1)
    previewGlow:SetColorTexture(T.accent[1], T.accent[2], T.accent[3], 0.06)
    previewGlow:SetAllPoints()

    previewTexture = previewFrame:CreateTexture(nil, "ARTWORK")
    previewTexture:SetSize(220, 220)
    previewTexture:SetPoint("CENTER")
    previewTexture:SetHorizTile(false)
    previewTexture:SetVertTile(false)

    local testButton = UI.CreateButton(rightPanel, "试播", 150, 34)
    UI.StylePrimaryButton(testButton)
    testButton:SetPoint("BOTTOMLEFT", 16, 22)
    testButton:SetScript("OnClick", function()
        self:Trigger(true)
    end)

    local stopButton = UI.CreateButton(rightPanel, "停止", 140, 34)
    stopButton:SetPoint("BOTTOMRIGHT", -16, 22)
    stopButton:SetScript("OnClick", function()
        self:StopTrigger()
    end)

    pages.media:Show()
    local okPrev, errPrev = pcall(UpdatePreview)
    if not okPrev then
        self:Notify("预览初始化失败：" .. tostring(errPrev), true)
    end
    StartPreviewAnimation()

    self.RefreshMediaUI = function()
        UpdatePreview()
        textureDropdown.Refresh()
        soundDropdown.Refresh()
    end

    optionsFrame:SetScript("OnShow", function()
        UpdatePreview()
        textureDropdown.Refresh()
        soundDropdown.Refresh()
        channelDropdown.Refresh()
        RefreshDisplayControls()
        aspectRow.Refresh()
        RefreshTriggerControls()
        instanceRow.Refresh()
        combatRow.Refresh()
        enableAnimRow.Refresh()
        enableSoundRow.Refresh()
        randomRow.Refresh()
        if self.db.randomize then
            randomMixRow:Show()
        else
            randomMixRow:Hide()
        end
        randomMixRow.Refresh()
        stopMusicRow.Refresh()
        unlockRow.Refresh()
        RefreshSummary()
    end)

    optionsFrame:SetScript("OnHide", function()
        if UI.activeDropdown then
            UI.activeDropdown()
        end
        -- 关闭设置时停止试播（游戏内动画 + 音乐）
        self:StopTrigger()
    end)

    self.optionsFrame = optionsFrame
    self:InitCustomMediaFrame()
end

function moonsx:OpenOptions()
    if not optionsFrame then
        -- 初始化失败时再试一次，避免 /moonsx 完全不可用
        if self.InitOptions then
            local ok, err = pcall(function()
                self:InitOptions()
            end)
            if not ok then
                self:Notify("设置界面初始化失败：" .. tostring(err), true)
                return
            end
        end
    end
    if not optionsFrame then
        self:Notify("设置界面未初始化，请 /reload 后查看聊天框报错", true)
        return
    end
    if optionsFrame:IsShown() then
        optionsFrame:Hide()
    else
        optionsFrame:Show()
    end
end
