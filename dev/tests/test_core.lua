--[[ Core media pairing and trigger duration ]]
local T = Test
local n = 0

local function ok()
    n = n + 1
end

moonsxDB = {}
moonsx:InitDb()

-- 批次3 P7：设置窗懒创建——未 InitOptions 时手动触发不应报错，也不应隐式建窗
T.assert_true(moonsx.optionsFrame == nil, "加载后设置窗不应已创建")
moonsx:Trigger(true)
moonsx:StopTrigger()
T.assert_true(moonsx.optionsFrame == nil, "触发不应隐式创建设置窗")
ok()

local items = moonsx:GetMediaItems(moonsx.textures, true)
T.assert_true(#items >= 3)
local names = {}
for _, it in ipairs(items) do
    names[it.key] = it.name
end
T.assert_not_nil(names.sailormoon)
T.assert_not_nil(names.pedro)
ok()

-- Explicit sound binding
local key, data = moonsx:FindSoundForTexture("pedro", moonsx.textures.pedro)
T.assert_eq(key, "pedro")
T.assert_not_nil(data)
ok()

-- supermarket binds its own soundtrack
key, data = moonsx:FindSoundForTexture("supermarket", moonsx.textures.supermarket)
T.assert_eq(key, "supermarket")
ok()

-- 两套播放规则挂载（四套内置均须落在 loop / fixed）
local loopKeys = { "pedro", "sailormoon" }
local fixedKeys = { "supermarket", "wukong" }
for _, k in ipairs(loopKeys) do
    T.assert_eq(moonsx.textures[k].playback, "loop", k .. " 应为 loop 规则")
end
for _, k in ipairs(fixedKeys) do
    T.assert_eq(moonsx.textures[k].playback, "fixed", k .. " 应为 fixed 规则")
    T.assert_true(tonumber(moonsx.textures[k].duration) > 0, k .. " fixed 须有 duration")
end
ok()

-- loop：时长跟触发器；图集循环（音乐统一不循环）
moonsx.db.trigger.duration = 40
local pedro = moonsx.textures.pedro
local sm = moonsx.textures.sailormoon
T.assert_eq(moonsx:GetTriggerDuration(sm), 40)
T.assert_eq(moonsx:GetTriggerDuration(pedro), 40)
T.assert_eq(pedro.fps, 24)
T.assert_true(not pedro.circular and not pedro.spin)
local pPedro = moonsx:ResolvePlaybackPolicy(pedro)
T.assert_eq(pPedro.rule, "loop")
T.assert_eq(pPedro.duration, 40)
local pMoon = moonsx:ResolvePlaybackPolicy(sm)
T.assert_eq(pMoon.rule, "loop")
ok()

-- fixed：时长锁定 texture.duration
local pShop = moonsx:ResolvePlaybackPolicy(moonsx.textures.supermarket)
T.assert_eq(pShop.rule, "fixed")
T.assert_eq(pShop.duration, 40)
local pWk = moonsx:ResolvePlaybackPolicy(moonsx.textures.wukong)
T.assert_eq(pWk.rule, "fixed")
T.assert_eq(pWk.duration, 40)
ok()

-- fixed 不受触发器滑块影响；loop 跟随滑块
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.wukong), 40)
moonsx.db.trigger.duration = 20
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.wukong), 40)
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.supermarket), 40)
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.pedro), 20)
moonsx.db.trigger.duration = 40
ok()

-- ShouldAutoTrigger respects instance filter
moonsx.db.trigger.onlyInInstance = true
WoWMock.inInstance = false
T.assert_true(moonsx:ShouldAutoTrigger() == false)
WoWMock.inInstance = true
WoWMock.instanceType = "party"
T.assert_true(moonsx:ShouldAutoTrigger() == true)
moonsx.db.trigger.onlyInInstance = false
ok()

return n
