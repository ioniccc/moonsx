--[[ 1.5.x regression: 取色板 / 控件契约 / 新下拉 / VBox / 窗口位置 / 预览面板 / 分区恢复默认 / 四页骨架 ]]
local T = Test
local UI = moonsx.UI
local n = 0

local function ok()
    n = n + 1
end

local function FireTagged(kind)
    local snapshot = {}
    for _, t in ipairs(WoWMock.timers) do
        if t._moonsxKind == kind and not t._cancelled and not t._fired then
            table.insert(snapshot, t)
        end
    end
    for _, t in ipairs(snapshot) do
        t:Fire()
    end
end

local function CountAction(actionType)
    local c = 0
    for _, a in ipairs(WoWMock.actions) do
        if a.type == actionType then
            c = c + 1
        end
    end
    return c
end

local function Click(widget)
    local handler = widget:GetScript("OnClick")
    if handler then
        handler(widget)
    end
end

moonsxDB = {}
moonsx:InitDb()
moonsx:InitAnimationFrame()

-- ============ 全量构建冒烟：预览优先骨架 + 四页 + 预览面板 ============
moonsx:InitOptions()
T.assert_not_nil(moonsx.optionsFrame, "设置窗口应构建成功")
T.assert_not_nil(moonsx.previewPane, "预览面板应构建成功")
T.assert_not_nil(moonsx._pageControls.media, "素材页控件")
T.assert_not_nil(moonsx._pageControls.behavior, "行为页控件")
T.assert_true(moonsx._pageControls.play == nil, "播放页已并入行为页")
T.assert_true(moonsx._pageControls.trigger == nil, "触发页已并入行为页")
T.assert_not_nil(moonsx._pageControls.custom, "自定义素材页控件")
T.assert_not_nil(moonsx._pageControls.about, "关于页控件")
T.assert_eq(type(moonsx.UpdatePlaybackButton), "function", "试播按钮状态驱动应就绪")
ok()

-- ============ T1 控件创建即按取色板着色（单主题，无切换机制） ============
local probe = UI.CreateButton(UIParent, "probe", 100, 30)
T.assert_eq(probe._backdropColor[1], 0.118, "探针按钮底色应为取色板 button token")
T.assert_eq(probe._backdropColor[4], 0.96)
T.assert_true(UI.RegisterThemeable == nil, "主题注册机制已移除")
T.assert_true(UI.ApplyTheme == nil, "主题切换机制已移除")
T.assert_true(moonsx.db.theme == nil, "db.theme 字段已清理")
ok()

-- ============ T3 按钮五态与 SetEnabled 契约 ============
local b = UI.CreateButton(UIParent, "五态", 100, 30)
local idleBg = b._backdropColor[1]
b:GetScript("OnEnter")(b)
T.assert_true(b._hover == true, "OnEnter 应记录悬停态")
b:GetScript("OnMouseDown")(b)
T.assert_true(b._pressed == true, "OnMouseDown 应记录按压态")
b:GetScript("OnMouseUp")(b)
T.assert_true(b._pressed == false, "OnMouseUp 应解除按压")
b:GetScript("OnLeave")(b)
T.assert_eq(b._backdropColor[1], idleBg, "离开后应回到 idle 底色")
b:SetEnabled(false)
T.assert_true(b._widgetEnabled == false, "禁用标记")
T.assert_eq(b._backdropColor[4], 0.55, "禁用底色应降 alpha")
T.assert_eq(b.label._textcolor[1], 0.545, "禁用文字应为 muted 取色板值")
b:SetEnabled(true)
T.assert_eq(b._backdropColor[1], idleBg, "重新启用应恢复 idle")
ok()

-- ============ T4 Slider：步进取整 / Refresh 不回写 / SetEnabled ============
local sliderHost = CreateFrame("Frame", nil, UIParent)
local setLog = {}
local current = 64
local srow = UI.CreateSliderRow(sliderHost, "尺寸", 400, {
    min = 64,
    max = 512,
    step = 32,
    get = function()
        return current
    end,
    set = function(v)
        current = v
        table.insert(setLog, v)
    end,
    format = function(v)
        return v .. " 像素"
    end
})
T.assert_eq(#setLog, 0, "构建期 Refresh 不应回写 set")
srow.slider:SetValue(100)
T.assert_eq(current, 96, "拖动值应按 step=32 取整为 96")
T.assert_eq(srow.valueText:GetText(), "96 像素", "值文本应同步")
current = 256
srow.Refresh()
T.assert_eq(srow.slider:GetValue(), 256, "Refresh 应回显当前值")
T.assert_eq(#setLog, 1, "Refresh 仍不应回写 set")
srow:SetEnabled(false)
T.assert_true(srow.slider:IsEnabled() == false, "禁用应传到原生滑块")
T.assert_eq(srow._alpha, 0.55, "禁用降透明")
ok()

-- ============ T5 下拉：打开 / 捕手 / 当前项标记 / 选择 / 互斥 / ESC ============
local ddHost = CreateFrame("Frame", nil, UIParent)
local items = {
    { key = "a", name = "甲" },
    { key = "b", name = "乙" },
    { key = "c", name = "丙" }
}
local sel = "a"
local dd = UI.CreateDropdown(ddHost, "测试", 300, function()
    return items
end, function()
    return sel
end, function(v)
    sel = v
end)
T.assert_eq(dd._button.label:GetText(), "甲", "初始应显示当前项")
Click(dd._button)
T.assert_true(dd._menu:IsShown(), "点击后菜单应展开")
T.assert_true(dd._catcher:IsShown(), "展开时全屏捕手应就位")
T.assert_eq(dd._items[1].text:GetText(), "» 甲", "当前项应有 » 标记")
T.assert_eq(dd._items[2].text:GetText(), "乙", "非当前项无标记")
local escRegistered = false
for _, fname in ipairs(UISpecialFrames) do
    if fname == dd._menu._name then
        escRegistered = true
        break
    end
end
T.assert_true(escRegistered, "菜单应注册进 UISpecialFrames 以支持 ESC 逐层关闭")
Click(dd._items[2])
T.assert_eq(sel, "b", "选择应回调 onSelect")
T.assert_true(not dd._menu:IsShown(), "选择后菜单应关闭")
T.assert_true(not dd._catcher:IsShown(), "关闭后捕手应撤掉")
T.assert_eq(dd._button.label:GetText(), "乙", "按钮文本应更新")

-- ESC 路径：引擎直接 Hide 菜单时 OnHide 必须同步撤掉捕手（模拟 UISpecialFrames 行为）
Click(dd._button)
T.assert_true(dd._catcher:IsShown(), "重开后捕手就位")
dd._menu:Hide()
dd._menu:GetScript("OnHide")(dd._menu)
T.assert_true(not dd._catcher:IsShown(), "ESC 直隐菜单后捕手必须同步撤掉，否则挡住全屏")

local dd2 = UI.CreateDropdown(ddHost, "测试2", 300, function()
    return items
end, function()
    return sel
end, function(v)
    sel = v
end)
Click(dd._button)
Click(dd2._button)
T.assert_true(not dd._menu:IsShown(), "打开第二个下拉应关掉第一个")
T.assert_true(dd2._menu:IsShown(), "第二个下拉应展开")
dd2.HideMenu()
ok()

-- ============ T6 VBox 布局游标 ============
local layHost = CreateFrame("Frame", nil, UIParent)
local vbox = UI.VBox(layHost, { x = 10, y = -20, gap = 5 })
local c1 = CreateFrame("Frame", nil, layHost)
local c2 = CreateFrame("Frame", nil, layHost)
vbox:Add(c1, 30)
vbox:Add(c2, 30)
T.assert_eq(vbox:Cursor(), -90, "两个 30 高控件 + 间距后游标应为 -90")
T.assert_eq(c1._points[1].y, -20, "第一个控件 TOPLEFT y=-20")
T.assert_eq(c2._points[1].y, -55, "第二个控件应排在 -55")
ok()

-- ============ T7 窗口位置持久化恢复 ============
moonsx.db.windowPos = { point = "CENTER", x = 120, y = -40 }
moonsx.optionsFrame:GetScript("OnShow")(moonsx.optionsFrame)
local p, _, rp, x, y = moonsx.optionsFrame:GetPoint(1)
T.assert_eq(p, "CENTER")
T.assert_eq(x, 120, "窗口应恢复到持久化的 x")
T.assert_eq(y, -40, "窗口应恢复到持久化的 y")
moonsx.db.windowPos = nil
ok()

-- ============ T8 预览面板：暂停/试听已移除，试播前保持静态 ============
T.assert_true(moonsx.previewPane.pauseButton == nil, "暂停按钮已移除")
T.assert_true(moonsx.previewPane.auditionButton == nil, "试听按钮已移除")
T.assert_true(moonsx.previewPane.StopAudition == nil, "StopAudition 已移除")
ok()

-- ============ T9 分区恢复默认 ============
moonsx.db.displaySize = 320
moonsx.db.keepAspect = false
Click(moonsx._pageControls.media.displayReset)
T.assert_eq(moonsx.db.displaySize, 256, "显示恢复默认：尺寸 256")
T.assert_true(moonsx.db.keepAspect == true, "显示恢复默认：保持比例")

moonsx.db.trigger.duration = 99
moonsx.db.trigger.onlyInCombat = true
moonsx.db.trigger.enableSound = false
Click(moonsx._pageControls.behavior.triggerReset)
T.assert_eq(moonsx.db.trigger.duration, 40, "触发恢复默认：时长 40")
T.assert_true(moonsx.db.trigger.onlyInCombat == false, "触发恢复默认：仅战斗关")
T.assert_true(moonsx.db.trigger.enableSound == true, "触发恢复默认：音乐开")

moonsx.db.randomize = true
moonsx.db.selectedChannel = "SFX"
Click(moonsx._pageControls.behavior.playReset)
T.assert_true(moonsx.db.randomize == false, "播放行为恢复默认：随机关")
T.assert_eq(moonsx.db.selectedChannel, "Master", "播放行为恢复默认：声道主音量")
ok()

print(string.format("test_v150: %d 组断言通过", n))
