-- 行为页：合并原「播放」+「触发」。两区块各自「恢复默认」，互不覆盖。
local UI = moonsx.UI
UI.Pages = UI.Pages or {}

local soundChannels = {
    { key = "Master", name = "主音量" },
    { key = "SFX", name = "音效 (SFX)" },
    { key = "Music", name = "音乐" },
    { key = "Ambience", name = "环境音" },
    { key = "Dialog", name = "对话" }
}

function UI.Pages.BuildBehavior(page, ctx)
    local W = ctx.contentWidth
    -- 紧凑排布：展开「随机混搭」时全页约 500px，须低于页可用高 524px
    local box = UI.VBox(page, { x = 16, y = -2, gap = 4 })
    local controls = {}

    local function TriggerDb()
        moonsx.db.trigger = moonsx.db.trigger or {}
        return moonsx.db.trigger
    end

    -- ---------- 播放行为 ----------
    local playTitle = UI.CreateSectionTitle(page, "播放行为", {
        width = W,
        onReset = function()
            moonsx.db.randomize = false
            moonsx.db.randomMix = false
            moonsx.db.selectedChannel = "Master"
            moonsx.db.stopGameMusic = false
            moonsx.db.moveMode = false
            moonsx:DisableMoveMode()
            controls.RefreshPlay()
            moonsx:Notify("已恢复默认：播放行为")
        end
    })
    box:Add(playTitle, 18)
    controls.playReset = playTitle.resetButton

    local randomMixRow
    local randomRow = UI.CreateToggleRow(page, "随机动画（绑定音乐）", W, function()
        return moonsx.db.randomize
    end, function(value)
        moonsx.db.randomize = value
        if value then
            randomMixRow:Show()
        else
            randomMixRow:Hide()
        end
    end, nil, "每次触发从素材库随机抽选，一轮内不重复")
    box:Add(randomRow, 26)
    controls.randomRow = randomRow

    randomMixRow = UI.CreateToggleRow(page, "随机混搭（动画与音乐分别随机）", W, function()
        return moonsx.db.randomMix
    end, function(value)
        moonsx.db.randomMix = value
    end, nil, "动画、音乐各自独立随机抽选")
    box:Add(randomMixRow, 26)
    if not moonsx.db.randomize then
        randomMixRow:Hide()
    end
    controls.randomMixRow = randomMixRow

    local channelDropdown = UI.CreateDropdown(page, "声道", W, function()
        return soundChannels
    end, function()
        return moonsx.db.selectedChannel
    end, function(value)
        moonsx.db.selectedChannel = value
        ctx.preview.RefreshSummary()
    end, "音乐使用的游戏声道")
    box:Add(channelDropdown, 50)
    controls.channelDropdown = channelDropdown

    local stopMusicRow = UI.CreateToggleRow(page, "打断游戏音乐", W, function()
        return moonsx.db.stopGameMusic
    end, function(value)
        moonsx.db.stopGameMusic = value
    end, nil, "触发时压低游戏音乐，播放结束后恢复")
    box:Add(stopMusicRow, 26)
    controls.stopMusicRow = stopMusicRow

    local unlockRow = UI.CreateToggleRow(page, "解锁位置（可拖动动画框）", W, function()
        return moonsx.db.moveMode
    end, function(value)
        moonsx.db.moveMode = value
        if value then
            moonsx:EnableMoveMode()
        else
            moonsx:DisableMoveMode()
        end
    end, nil, "开启后直接拖动游戏里的动画框")
    box:Add(unlockRow, 26)
    controls.unlockRow = unlockRow

    local resetPosButton = UI.CreateButton(page, "重置动画框位置", W, 30, "动画框回到屏幕中央")
    box:Add(resetPosButton, 30)
    resetPosButton:SetScript("OnClick", function()
        moonsx:ResetAnimationPosition()
    end)

    -- ---------- 触发 ----------
    box:Gap(4)
    local triggerTitle = UI.CreateSectionTitle(page, "触发", {
        width = W,
        onReset = function()
            local trig = TriggerDb()
            trig.duration = 40
            trig.cooldown = 0
            trig.onlyInInstance = false
            trig.onlyInCombat = false
            trig.enableAnimation = true
            trig.enableSound = true
            moonsx:UpdateLustWatch()
            controls.RefreshTrigger()
            moonsx:Notify("已恢复默认：触发")
        end
    })
    box:Add(triggerTitle, 18)
    controls.triggerReset = triggerTitle.resetButton

    local durationRow = UI.CreateSliderRow(page, "播放时长", W, {
        min = 5,
        max = 120,
        step = 5,
        get = function()
            return TriggerDb().duration or 40
        end,
        set = function(v)
            TriggerDb().duration = v
        end,
        format = function(v)
            return tostring(v) .. " 秒"
        end,
        tooltip = "嗜血期间动画/音乐的总时长（5–120 秒）"
    })
    box:Add(durationRow, 40) -- 控件高 44 但底部留白，声明 40 防溢出
    controls.durationRow = durationRow

    local cooldownRow = UI.CreateSliderRow(page, "触发冷却", W, {
        min = 0,
        max = 600,
        step = 10,
        get = function()
            return TriggerDb().cooldown or 0
        end,
        set = function(v)
            TriggerDb().cooldown = v
        end,
        format = function(v)
            return v == 0 and "关闭" or (tostring(v) .. " 秒")
        end,
        tooltip = "两次自动触发之间的最小间隔，0 为不限制"
    })
    box:Add(cooldownRow, 40)
    controls.cooldownRow = cooldownRow

    local instanceRow = UI.CreateToggleRow(page, "仅副本/地下城", W, function()
        return TriggerDb().onlyInInstance
    end, function(value)
        TriggerDb().onlyInInstance = value
    end, nil, "只在副本、团队本、地下城内自动触发")
    box:Add(instanceRow, 26)
    controls.instanceRow = instanceRow

    local combatRow = UI.CreateToggleRow(page, "仅战斗中", W, function()
        return TriggerDb().onlyInCombat
    end, function(value)
        TriggerDb().onlyInCombat = value
    end, nil, "只在战斗状态中自动触发")
    box:Add(combatRow, 26)
    controls.combatRow = combatRow

    local enableAnimRow = UI.CreateToggleRow(page, "播放动画", W, function()
        return TriggerDb().enableAnimation ~= false
    end, function(value)
        TriggerDb().enableAnimation = value
        moonsx:UpdateLustWatch()
    end, nil, "关闭后触发时只放音乐")
    box:Add(enableAnimRow, 26)
    controls.enableAnimRow = enableAnimRow

    local enableSoundRow = UI.CreateToggleRow(page, "播放音乐", W, function()
        return TriggerDb().enableSound ~= false
    end, function(value)
        TriggerDb().enableSound = value
        moonsx:UpdateLustWatch()
    end, nil, "关闭后触发时只放动画")
    box:Add(enableSoundRow, 26)
    controls.enableSoundRow = enableSoundRow

    function controls.RefreshPlay()
        randomRow.Refresh()
        if moonsx.db.randomize then
            randomMixRow:Show()
        else
            randomMixRow:Hide()
        end
        randomMixRow.Refresh()
        channelDropdown.Refresh()
        stopMusicRow.Refresh()
        unlockRow.Refresh()
    end

    function controls.RefreshTrigger()
        durationRow.Refresh()
        cooldownRow.Refresh()
        instanceRow.Refresh()
        combatRow.Refresh()
        enableAnimRow.Refresh()
        enableSoundRow.Refresh()
    end

    function controls.Refresh()
        controls.RefreshPlay()
        controls.RefreshTrigger()
    end

    controls._box = box -- 供回归断言布局终值
    return controls
end
