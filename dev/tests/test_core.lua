--[[ Core media pairing and trigger duration ]]
local T = Test
local n = 0

local function ok()
    n = n + 1
end

moonsxDB = {}
moonsx:InitDb()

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

-- supermarket binds nightdance
key, data = moonsx:FindSoundForTexture("supermarket", moonsx.textures.supermarket)
T.assert_eq(key, "nightdance")
ok()

-- Short-loop sprites use trigger duration (loop for full Bloodlust window)
moonsx.db.trigger.duration = 40
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.sailormoon), 40)
ok()

local pedro = moonsx.textures.pedro
T.assert_true(not pedro.circular and not pedro.spin, "pedro must match sailormoon mode")
T.assert_eq(pedro.fps, 24)
T.assert_eq(moonsx:GetTriggerDuration(pedro), 40)
ok()

local spinDur = moonsx:GetTriggerDuration(moonsx.textures.supermarket)
T.assert_eq(spinDur, 40)
ok()

-- Explicit texture.duration overrides configured trigger duration
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.wukong), 40)
moonsx.db.trigger.duration = 20
T.assert_eq(moonsx:GetTriggerDuration(moonsx.textures.wukong), 40)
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
