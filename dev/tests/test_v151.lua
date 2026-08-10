--[[ 1.5.1 regression: Moonlit Studio 顶栏四页 / 左42%右58% / 行为页双分区 / 预览舞台防重叠 ]]
local T = Test
local n = 0
local function ok()
    n = n + 1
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
moonsx:InitOptions()

-- ============ T1 窗口与预览栏尺寸（Moonlit Studio） ============
T.assert_eq(moonsx.optionsFrame:GetWidth(), 880, "窗口宽 880")
T.assert_eq(moonsx.optionsFrame:GetHeight(), 600, "窗口高 600")
local previewW = moonsx.previewPane.frame:GetWidth()
T.assert_true(previewW >= 470 and previewW <= 520, "预览栏约 58%（470–520）")
T.assert_not_nil(moonsx.optionsFrame.tabAnchor, "顶栏页签锚点")
-- 舞台须为面板直接子级且边长 ≤330，避免压到元数据/试播按钮
local stageH
for _, f in ipairs(WoWMock.frames) do
    if f:GetParent() == moonsx.previewPane.frame and f.SetOnUpdateMode then
        stageH = f:GetHeight()
        break
    end
end
T.assert_not_nil(stageH, "应找到预览舞台")
T.assert_true(stageH <= 330, "预览舞台边长应 ≤330（实际 " .. tostring(stageH) .. "）")
ok()

-- ============ T2 四页齐全、旧页不存在 ============
T.assert_not_nil(moonsx._pageControls.media)
T.assert_not_nil(moonsx._pageControls.behavior)
T.assert_not_nil(moonsx._pageControls.custom)
T.assert_not_nil(moonsx._pageControls.about)
T.assert_true(moonsx._pageControls.play == nil)
T.assert_true(moonsx._pageControls.trigger == nil)
T.assert_not_nil(moonsx._pageControls.behavior.playReset, "播放行为恢复默认按钮")
T.assert_not_nil(moonsx._pageControls.behavior.triggerReset, "触发恢复默认按钮")
ok()

-- ============ T3 行为页双分区互不覆盖 ============
moonsx.db.randomize = true
moonsx.db.trigger.duration = 80
Click(moonsx._pageControls.behavior.playReset)
T.assert_true(moonsx.db.randomize == false, "仅复位播放分区后随机应关")
T.assert_eq(moonsx.db.trigger.duration, 80, "复位播放分区不应改触发时长")

moonsx.db.randomize = true
Click(moonsx._pageControls.behavior.triggerReset)
T.assert_true(moonsx.db.randomize == true, "复位触发分区不应改随机开关")
T.assert_eq(moonsx.db.trigger.duration, 40, "复位触发分区后时长 40")
ok()

-- ============ T4 BuildPlay / BuildTrigger 入口已移除 ============
T.assert_true(moonsx.UI.Pages.BuildPlay == nil, "BuildPlay 已移除")
T.assert_true(moonsx.UI.Pages.BuildTrigger == nil, "BuildTrigger 已移除")
T.assert_eq(type(moonsx.UI.Pages.BuildBehavior), "function", "BuildBehavior 应存在")
ok()

-- ============ T5 取色板为月紫月光 ============
local ar, _, ab = moonsx.UI.C("accent")
T.assert_true(ar > 0.5 and ab > 0.8, "强调色应为月紫（高 B）")
T.assert_true(moonsx.UI.Themes == nil, "主题表已扁平化（无切换机制）")
ok()

-- ============ T6 预览 OnUpdate 按需开关（批次1 P2） ============
-- mock 提供 SetOnUpdateMode 桩：初始应为 Disabled；试播会话起 → RunWhenVisible；停 → Disabled
local stageFrame
for _, f in ipairs(WoWMock.frames) do
    if rawget(f, "_onUpdateMode") then
        stageFrame = f
        break
    end
end
T.assert_not_nil(stageFrame, "应找到设置了 OnUpdateMode 的预览舞台")
T.assert_eq(stageFrame._onUpdateMode, "Disabled", "初始预览 OnUpdate 应为 Disabled")
moonsx:Trigger(true)
T.assert_eq(stageFrame._onUpdateMode, "RunWhenVisible", "试播开播后应为 RunWhenVisible")
moonsx:StopTrigger()
T.assert_eq(stageFrame._onUpdateMode, "Disabled", "停止后应回到 Disabled")
ok()

-- ============ T7 试播中同素材 Refresh 不复位帧（批次2 U2） ============
local function FindCounterText()
    for _, f in ipairs(WoWMock.frames) do
        for _, fs in ipairs(f._fontstrings or {}) do
            local t = fs:GetText()
            if type(t) == "string" and t:match("^帧 %d+ / %d+$") then
                return fs
            end
        end
    end
end
local counter = FindCounterText()
T.assert_not_nil(counter, "应找到预览帧计数文本")
local onUpdate = stageFrame:GetScript("OnUpdate")
T.assert_not_nil(onUpdate, "预览 OnUpdate 已挂载")
moonsx:Trigger(true)
-- 默认素材 fps 可能很低（佐佐木 0.5fps = 2s/帧），用大步长确保推进
for _ = 1, 4 do
    onUpdate(stageFrame, 1)
end
local progressed = counter:GetText()
T.assert_true(type(progressed) == "string" and progressed:match("^帧 [2-9]%d* / ") ~= nil,
    "试播推进后帧计数应大于 1（实际：" .. tostring(progressed) .. "）")
moonsx.previewPane.Refresh()
T.assert_eq(counter:GetText(), progressed, "同素材 Refresh 不应复位帧")
moonsx.db.selectedTexture = "sailormoon"
moonsx.previewPane.Refresh()
T.assert_true(counter:GetText():match("^帧 1 / ") ~= nil, "换素材 Refresh 应复位到帧 1")
moonsx:StopTrigger()
moonsx.db.selectedTexture = "pedro"
moonsx.previewPane.Refresh()
ok()

-- ============ T8 行为页布局不溢出（批次2 U1） ============
-- 页可用高约 524px（600 - 顶栏 58 - 底 12 - 页首 6）；VBox 游标终值须高于 -524
local behaviorBox = moonsx._pageControls.behavior._box
T.assert_not_nil(behaviorBox, "行为页暴露布局游标")
T.assert_true(behaviorBox:Cursor() > -524, "行为页内容不应溢出（cursor=" .. tostring(behaviorBox:Cursor()) .. "）")
ok()

print(string.format("test_v151: %d 组断言通过", n))
