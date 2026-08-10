-- 预览面板：静态首帧预览 / 帧计数 / 元数据摘要。
-- Moonlit Studio：右侧英雄区（58% 宽）；试播前静态，停止同时停画停声。
-- 功能契约不变。
local UI = moonsx.UI

local BACKDROP_FLAT = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1
}

local function MediaName(collection, key)
    local data = collection and collection[key]
    if data and data.displayName then
        return data.displayName
    end
    return key or "—"
end

local function ChannelName(key)
    local names = {
        Master = "主音量",
        SFX = "音效 (SFX)",
        Music = "音乐",
        Ambience = "环境音",
        Dialog = "对话"
    }
    return names[key] or key or "—"
end

local function HexColor(token)
    local r, g, b = UI.C(token)
    return string.format("|cff%02x%02x%02x", r * 255, g * 255, b * 255)
end

local function BuildMetaText(params, sound)
    if not params then
        return ""
    end
    local frames = tonumber(params.totalFrames) or 0
    local fps = tonumber(params.fps) or 0
    local round = (fps > 0) and (frames / fps) or 0
    local lab, val = HexColor("muted"), HexColor("accent")
    local fpsText = string.format("%d fps", fps)
    if params.circular then
        fpsText = fpsText .. " · 圆形" .. (params.spin and "旋转" or "")
    end
    local music = "时长未知"
    if sound then
        local dur = tonumber(sound.duration)
        music = dur and string.format("%.1f 秒", dur) or "时长未知"
    end
    return string.format("%s帧数|r %s%d|r    %s帧率|r %s%s|r\n%s一轮|r %s%.1f 秒|r    %s音乐|r %s%s|r",
        lab, val, frames, lab, val, fpsText,
        lab, val, round, lab, val, music)
end

function UI.CreatePreviewPane(parent)
    local pane = {}
    local previewParams
    -- 常驻帧状态：避免播放期间每帧分配临时表
    local previewState = { frameIndex = 0, accum = 0, spinAngle = 0 }
    local ADVANCE_OPTS = { applySpin = true }
    local lastShownSec = -1
    local maxSide = 340

    local panel = UI.CreatePanel(parent)
    pane.frame = panel

    local title = UI.CreateSectionTitle(panel, "预览", { width = 48, noLine = true })
    title:SetPoint("TOP", 0, -6)

    local summaryText = UI.CreateText(panel, "", "small", "muted")
    summaryText:SetPoint("TOP", title, "BOTTOM", 0, -3)
    summaryText:SetJustifyH("CENTER")

    -- 底栏先占位：试播/停止/状态，元数据与舞台再相对其上方排布，避免重叠
    local testButton = UI.CreateButton(panel, "试播", 150, 32, "按当前设置完整试播一次")
    UI.StylePrimaryButton(testButton)
    testButton:SetPoint("BOTTOM", -79, 12)

    local stopButton = UI.CreateButton(panel, "停止", 150, 32, "同时停止动画与音乐")
    stopButton:SetPoint("LEFT", testButton, "RIGHT", 8, 0)

    local statusChip = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    statusChip:SetSize(64, 18)
    statusChip:SetBackdrop(BACKDROP_FLAT)
    statusChip:SetPoint("BOTTOMRIGHT", -12, 19)
    local statusText = UI.CreateText(statusChip, "就绪", "small", "muted")
    statusText:SetPoint("CENTER")
    statusChip:SetBackdropColor(UI.C("panelInner"))
    statusChip:SetBackdropBorderColor(UI.C("border"))

    -- 时间轴栈：锚在按钮上方（自下而上），不跟舞台抢垂直空间
    local timeline = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    timeline:SetSize(300, 3)
    timeline:SetPoint("BOTTOM", testButton, "TOP", 79, 16)
    timeline:SetBackdrop(BACKDROP_FLAT)
    local tlFill = timeline:CreateTexture(nil, "ARTWORK")
    tlFill:SetPoint("TOPLEFT")
    tlFill:SetPoint("BOTTOMLEFT")
    tlFill:SetWidth(1)
    local tlNow = UI.CreateText(panel, "0:00", "small", "muted")
    tlNow:SetPoint("TOPLEFT", timeline, "BOTTOMLEFT", 0, -3)
    local tlEnd = UI.CreateText(panel, "0:00", "small", "muted")
    tlEnd:SetPoint("TOPRIGHT", timeline, "BOTTOMRIGHT", 0, -3)
    tlEnd:SetJustifyH("RIGHT")

    local metaText = UI.CreateText(panel, "", "small", "muted")
    metaText:SetPoint("BOTTOM", timeline, "TOP", 0, 8)
    metaText:SetJustifyH("CENTER")

    local counterText = UI.CreateText(panel, "", "small", "muted")
    counterText:SetPoint("BOTTOM", metaText, "TOP", 0, 2)
    counterText:SetJustifyH("CENTER")

    timeline:SetBackdropColor(UI.C("panelInner"))
    timeline:SetBackdropBorderColor(0, 0, 0, 0)
    tlFill:SetColorTexture(UI.C("accent", 0.9))

    -- 舞台：摘要与帧计数之间；裁剪子区域，保证纹理不偏出圆框
    local stage = CreateFrame("Frame", nil, panel)
    stage:SetPoint("TOP", summaryText, "BOTTOM", 0, -8)
    stage:SetSize(300, 300)
    if stage.SetClipsChildren then
        stage:SetClipsChildren(true)
    end

    local stageGlow = stage:CreateTexture(nil, "BACKGROUND", nil, -1)
    stageGlow:SetAllPoints()
    if moonsx.SetCircularMaskEnabled then
        moonsx:SetCircularMaskEnabled(stageGlow, true)
    end

    local stageBg = stage:CreateTexture(nil, "BACKGROUND")
    stageBg:SetAllPoints()
    if moonsx.SetCircularMaskEnabled then
        moonsx:SetCircularMaskEnabled(stageBg, true)
    end

    stageBg:SetColorTexture(UI.C("panelInner", 0.95))
    stageGlow:SetColorTexture(UI.C("accent", 0.12))

    local previewTexture = stage:CreateTexture(nil, "ARTWORK")
    previewTexture:SetSize(maxSide, maxSide)
    previewTexture:ClearAllPoints()
    previewTexture:SetPoint("CENTER", stage, "CENTER", 0, 0)
    previewTexture:SetHorizTile(false)
    previewTexture:SetVertTile(false)

    -- 径向进度扫描（12.1 原生 radial mask；旧端隐藏，横条时间轴兜底）
    local sweep = stage:CreateTexture(nil, "OVERLAY", nil, 1)
    sweep:SetAllPoints()
    moonsx:SetCircularMaskEnabled(sweep, true)
    local sweepSupported = sweep.SetRadialProgressBarPercent ~= nil
    sweep:SetColorTexture(UI.C("accent", 0.10))
    if sweepSupported then
        sweep:SetRadialProgressBarPercent(0)
        sweep:Show()
    else
        sweep:Hide()
    end

    local FitTexture
    local function LayoutStage()
        local pw = panel:GetWidth()
        local ph = panel:GetHeight()
        if not pw or pw < 1 then pw = 497 end
        if not ph or ph < 1 then ph = 530 end
        -- 顶栏(摘要)≈40 + 元数据栈≈78 + 底栏按钮≈56；舞台上限对齐网页 ~330
        local side = math.floor(math.min(pw - 40, ph - 180, 330))
        side = math.max(220, side)
        maxSide = math.floor(side * 0.92)
        stage:ClearAllPoints()
        stage:SetSize(side, side)
        stage:SetPoint("TOP", summaryText, "BOTTOM", 0, -8)
        local w = math.max(180, pw - 36)
        summaryText:SetWidth(w)
        metaText:SetWidth(w)
        timeline:SetWidth(math.min(side * 0.92, w * 0.85))
        if previewParams and FitTexture then
            FitTexture(previewParams)
        end
    end

    local function FitTextWidths()
        LayoutStage()
    end
    panel:SetScript("OnSizeChanged", FitTextWidths)

    local function FmtTime(sec)
        sec = math.max(0, math.floor(sec + 0.5))
        return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
    end

    local function SetStatus(playing)
        if playing then
            statusText:SetText("播放中")
            statusText:SetTextColor(UI.C("ok"))
            statusChip:SetBackdropColor(UI.C("ok", 0.22))
            stageGlow:SetColorTexture(UI.C("accent", 0.35))
        else
            statusText:SetText("就绪")
            statusText:SetTextColor(UI.C("muted"))
            statusChip:SetBackdropColor(UI.C("panelInner"))
            stageGlow:SetColorTexture(UI.C("accent", 0.18))
            tlFill:SetWidth(1)
            tlNow:SetText("0:00")
        end
    end

    FitTexture = function(params)
        -- 始终锚在舞台正中，避免旋转放大时视觉偏移
        previewTexture:ClearAllPoints()
        previewTexture:SetPoint("CENTER", stage, "CENTER", 0, 0)
        if params and params.circular then
            -- 静止预览贴合圆框；播放中旋转才略放大，由 ClipsChildren 裁切
            local side = maxSide
            if params.spin and moonsx.session then
                side = maxSide * 1.42
            end
            previewTexture:SetSize(side, side)
            return
        end
        local dw, dh = moonsx:GetDisplayDimensions(params)
        local scale = maxSide / math.max(dw, dh, 1)
        previewTexture:SetSize(
            math.max(1, math.floor(dw * scale + 0.5)),
            math.max(1, math.floor(dh * scale + 0.5))
        )
    end

    local function RefreshSummary()
        if not moonsx.db then
            return
        end
        local anim = MediaName(moonsx.textures, moonsx.db.selectedTexture)
        local sound = MediaName(moonsx.sounds, moonsx.db.selectedSound)
        summaryText:SetText(anim .. " · " .. sound .. " · " .. ChannelName(moonsx.db.selectedChannel))
    end

    function pane.Refresh()
        FitTextWidths()
        if not moonsx.db or not moonsx.textures then
            return
        end
        local params = moonsx.textures[moonsx.db.selectedTexture]
        if not params then
            moonsx:ClearTexture(previewTexture)
            previewParams = nil
            counterText:SetText("")
            metaText:SetText("")
            RefreshSummary()
            return
        end
        -- 同一素材正在会话中：保持当前帧与旋转，只重排尺寸与元数据，
        -- 避免试播中改设置/重开窗时画面跳回帧 1
        local keepPlayingFrame = moonsx.session and previewParams == params
        previewParams = params
        if keepPlayingFrame then
            FitTexture(params)
        else
            previewState.frameIndex, previewState.accum, previewState.spinAngle = 0, 0, 0
            previewTexture:SetTexture(params.path)
            moonsx:SetCircularMaskEnabled(previewTexture, params.circular and true or false)
            moonsx:SetTextureRotation(previewTexture, 0)
            FitTexture(params)
            moonsx:SetAtlasFrame(previewTexture, 0, params)
            counterText:SetText(string.format("帧 1 / %d", tonumber(params.totalFrames) or 0))
        end
        metaText:SetText(BuildMetaText(params, moonsx.sounds[moonsx.db.selectedSound]))
        local dur = tonumber(params.duration)
            or (moonsx.db.trigger and moonsx.db.trigger.duration)
            or 40
        tlEnd:SetText(FmtTime(dur))
        RefreshSummary()
        if not moonsx.session then
            SetStatus(false)
        end
    end

    local function UpdatePreview(_, elapsed)
        local session = moonsx.session
        if not previewParams or not session then
            return
        end
        -- 试播（user）时预览正常播放；真实嗜血（auto）时只跟进度条，
        -- 避免与屏幕上的主动画双路推进图集/旋转
        if session.origin == "user" then
            local changed
            previewState.frameIndex, previewState.accum, previewState.spinAngle, changed =
                moonsx.AdvanceFrameState(previewState, elapsed, previewParams, ADVANCE_OPTS)
            -- 仅旋转素材每帧 SetRotation；非 spin 在 Refresh/停止时已归零
            if previewParams.circular and previewParams.spin then
                moonsx:SetTextureRotation(previewTexture, previewState.spinAngle)
            end
            if changed then
                moonsx:SetAtlasFrame(previewTexture, previewState.frameIndex, previewParams)
                counterText:SetText(string.format("帧 %d / %d",
                    previewState.frameIndex + 1, tonumber(previewParams.totalFrames) or 0))
            end
        end
        -- 会话进度（GetTime 对齐 Playback）；文字秒级节流，进度条/扫描每帧顺滑
        local started = session.startedAt or session.startTime
        local duration = session.duration
        if started and duration and duration > 0 then
            local elapsedSec = math.max(0, GetTime() - started)
            local p = math.min(1, elapsedSec / duration)
            local barW = timeline:GetWidth() or 280
            tlFill:SetWidth(math.max(1, barW * p))
            if sweepSupported then
                sweep:SetRadialProgressBarPercent(p)
            end
            local wholeSec = math.floor(elapsedSec + 0.5)
            if wholeSec ~= lastShownSec then
                lastShownSec = wholeSec
                tlNow:SetText(FmtTime(elapsedSec))
                tlEnd:SetText(FmtTime(duration))
            end
        end
    end

    -- OnUpdate 按需开关：12.1 起用引擎级 SetOnUpdateMode，旧端回退挂/卸脚本
    local function SetPreviewUpdating(on)
        if stage.SetOnUpdateMode then
            stage:SetOnUpdateMode(on and "RunWhenVisible" or "Disabled")
        else
            stage:SetScript("OnUpdate", on and UpdatePreview or nil)
        end
    end

    stage:SetScript("OnUpdate", UpdatePreview)
    SetPreviewUpdating(false)

    testButton:SetScript("OnClick", function()
        moonsx:Trigger(true)
    end)

    moonsx.UpdatePlaybackButton = function()
        if moonsx.session then
            testButton:SetEnabled(false)
            testButton.label:SetText("播放中…")
            SetStatus(true)
            SetPreviewUpdating(true)
            if previewParams then
                FitTexture(previewParams)
            end
        else
            testButton:SetEnabled(true)
            testButton.label:SetText("试播")
            SetStatus(false)
            SetPreviewUpdating(false)
            lastShownSec = -1
            if sweepSupported then
                sweep:SetRadialProgressBarPercent(0)
            end
            if previewParams then
                previewState.frameIndex, previewState.accum, previewState.spinAngle = 0, 0, 0
                moonsx:SetTextureRotation(previewTexture, 0)
                FitTexture(previewParams)
                moonsx:SetAtlasFrame(previewTexture, 0, previewParams)
                counterText:SetText(string.format("帧 1 / %d", tonumber(previewParams.totalFrames) or 0))
            end
        end
    end

    stopButton:SetScript("OnClick", function()
        moonsx:StopTrigger()
    end)

    LayoutStage()

    pane.RefreshSummary = RefreshSummary
    return pane
end
