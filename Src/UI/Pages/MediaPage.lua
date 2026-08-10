-- 素材页：动画/音乐选择 + 显示（尺寸/比例）。分区「恢复默认」只复位显示键。
local UI = moonsx.UI
UI.Pages = UI.Pages or {}

function UI.Pages.BuildMedia(page, ctx)
    local W = ctx.contentWidth
    local box = UI.VBox(page, { x = 16, y = -8, gap = 12 })
    local controls = {}

    -- 页签已标示当前页，直接从「动画」下拉开始

    local textureDropdown = UI.CreateDropdown(page, "动画", W, function()
        return moonsx:GetMediaItems(moonsx.textures, true)
    end, function()
        return moonsx.db.selectedTexture
    end, function(value)
        moonsx.db.selectedTexture = value
        ctx.preview.Refresh()
        moonsx:RefreshActivePlayback()
    end, "选择嗜血期间播放的动画")
    box:Add(textureDropdown, 50)
    controls.textureDropdown = textureDropdown

    local soundDropdown = UI.CreateDropdown(page, "音乐", W, function()
        return moonsx:GetMediaItems(moonsx.sounds, true)
    end, function()
        return moonsx.db.selectedSound
    end, function(value)
        moonsx.db.selectedSound = value
        ctx.preview.Refresh()
    end, "选择嗜血期间播放的音乐")
    box:Add(soundDropdown, 50)
    controls.soundDropdown = soundDropdown

    box:Gap(12)
    local displayTitle = UI.CreateSectionTitle(page, "显示", {
        width = W,
        onReset = function()
            moonsx.db.displaySize = 256
            moonsx.db.keepAspect = true
            controls.sizeRow.Refresh()
            controls.aspectRow.Refresh()
            ctx.preview.Refresh()
            moonsx:RefreshActivePlayback()
            moonsx:Notify("已恢复默认：显示")
        end
    })
    box:Add(displayTitle, 22)
    controls.displayReset = displayTitle.resetButton

    local sizeRow = UI.CreateSliderRow(page, "显示尺寸", W, {
        min = 64,
        max = 512,
        step = 32,
        get = function()
            return moonsx.db.displaySize or 256
        end,
        set = function(v)
            moonsx.db.displaySize = moonsx:ClampDisplaySize(v)
            ctx.preview.Refresh()
            moonsx:RefreshActivePlayback()
        end,
        format = function(v)
            return tostring(v) .. " 像素"
        end,
        tooltip = "动画框边长（64–512 像素）"
    })
    box:Add(sizeRow, 50)
    controls.sizeRow = sizeRow

    local aspectRow = UI.CreateToggleRow(page, "保持比例", W, function()
        return moonsx.db.keepAspect ~= false
    end, function(value)
        moonsx.db.keepAspect = value
        ctx.preview.Refresh()
        moonsx:RefreshActivePlayback()
    end, ctx.preview.Refresh, "关闭后动画按正方形拉伸")
    box:Add(aspectRow, 30)
    controls.aspectRow = aspectRow

    function controls.Refresh()
        textureDropdown.Refresh()
        soundDropdown.Refresh()
        sizeRow.Refresh()
        aspectRow.Refresh()
    end

    return controls
end
