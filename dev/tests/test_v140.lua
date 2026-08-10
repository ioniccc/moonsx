--[[ 1.4.0 regression: Secret 降级链三场景 / 洗牌队列 / 音乐只播一遍 / 播放中实时生效 / 提示复位 ]]
local T = Test
local n = 0

local function ok()
    n = n + 1
end

local function LiveTimers(kind)
    local c = 0
    for _, t in ipairs(WoWMock.timers) do
        if t._moonsxKind == kind and not t._cancelled and not t._fired then
            c = c + 1
        end
    end
    return c
end

local function SessionTimers()
    return LiveTimers("session")
end

-- 先快照再触发：回调可能排新计时器，遍历时插入会导致无限循环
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

local function FireCoalesce()
    FireTagged("coalesce")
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

moonsxDB = {}
moonsx:InitDb()
moonsx:InitAnimationFrame()
moonsx:ResetShufflePools()
moonsx.TriggerBus._session = nil

-- S1: Secret 场景一「可读」——精确扫描触发
WoWMock.setAura(80354, GetTime() + 600, 11)
local before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player", { isFullUpdate = true })
FireCoalesce()
T.assert_true(SessionTimers() > before, "可读数据应走精确路径触发")
T.assert_not_nil(moonsx.session)
T.assert_eq(moonsx.session.origin, "auto")
moonsx:StopTrigger()
WoWMock.advanceWall(601)
ok()

-- S2: Secret 场景二「仅存在性」——精确受限，凭 updateInfo.addedAuras 出现信号触发
WoWMock.auras = {}
local vagueInfo = { isFullUpdate = false, addedAuras = { { spellId = 80354, auraInstanceID = 77 } } }
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player", vagueInfo)
FireCoalesce()
T.assert_true(SessionTimers() > before, "存在性信号应触发")
T.assert_not_nil(moonsx.db.lastLustWall)
T.assert_eq(moonsx.db.lastLustWall.spellID, 80354)

-- 同一 application 再次出现（auraInstanceID 相同）→ 会话去重
moonsx:StopTrigger()
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player", vagueInfo)
FireCoalesce()
T.assert_eq(SessionTimers(), before, "同一 application 的重复存在性信号应去重")

-- /reload：会话清空，墙钟未到期 → 仍去重
moonsx.TriggerBus._session = nil
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player", vagueInfo)
FireCoalesce()
T.assert_eq(SessionTimers(), before, "墙钟未到期应继续去重")

-- 墙钟到期后允许新一轮
WoWMock.advanceWall(601)
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player", { isFullUpdate = false, addedAuras = { { spellId = 80354, auraInstanceID = 88 } } })
FireCoalesce()
T.assert_true(SessionTimers() > before, "墙钟到期后应可再次触发")
moonsx:StopTrigger()
ok()

-- S3: Secret 场景三「全受限」——无法自动检测，一次性提示手动兜底
WoWMock.auras = {}
WoWMock.inCombat = true
local secretInfo = { __secret = true }
local msgBefore = #UIErrorsFrame.messages
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player", secretInfo)
FireCoalesce()
T.assert_eq(SessionTimers(), before, "全受限不应触发")
T.assert_eq(#UIErrorsFrame.messages, msgBefore + 1, "全受限应给出一次性兜底提示")
msgBefore = #UIErrorsFrame.messages
moonsx:UNIT_AURA("UNIT_AURA", "player", secretInfo)
FireCoalesce()
T.assert_eq(#UIErrorsFrame.messages, msgBefore, "兜底提示每会话只出现一次")
WoWMock.inCombat = false
ok()

-- updateInfo 预过滤：非全量且无新增 → 完全跳过（不评估、不提示）
before = SessionTimers()
msgBefore = #UIErrorsFrame.messages
moonsx:UNIT_AURA("UNIT_AURA", "player", { isFullUpdate = false, addedAuras = {} })
FireCoalesce()
T.assert_eq(SessionTimers(), before)
T.assert_eq(#UIErrorsFrame.messages, msgBefore, "无新增事件应被预过滤")
ok()

-- T1: 洗牌队列一轮内不重复
moonsx.db.randomize = true
moonsx.db.trigger.duration = 40
moonsx:ResetShufflePools()
local seen = {}
local seenCount = 0
for _ = 1, 4 do
    moonsx:Trigger(false)
    T.assert_not_nil(moonsx.session)
    local key = moonsx.session.textureKey
    T.assert_not_nil(key)
    T.assert_true(not seen[key], "一轮洗牌内不应重复：" .. tostring(key))
    T.assert_eq(moonsx.session.texture.path, moonsx.textures[key].path, "播放素材须与抽样一致")
    seen[key] = true
    seenCount = seenCount + 1
    moonsx:StopTrigger()
end
T.assert_eq(seenCount, 4, "四个内置素材应各出现一次")
-- 抽空后重新洗牌，仍可正常播放
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_not_nil(moonsx.session.textureKey)
moonsx:StopTrigger()
ok()

-- T2: randomMix 使用独立音乐池且配对生效
moonsx.db.randomMix = true
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_not_nil(moonsx.session.textureKey)
T.assert_not_nil(moonsx.session.soundKey)
T.assert_eq(moonsx.session.sound.path, moonsx.sounds[moonsx.session.soundKey].path)
moonsx:StopTrigger()
moonsx.db.randomMix = false
moonsx.db.randomize = false
ok()

-- T3: 音乐统一只播一遍（短于会话也不循环补齐）
moonsx.db.selectedTexture = "pedro"
moonsx.db.selectedSound = "sailormoon" -- 38.42s < 40s 触发时长
moonsx.db.stopGameMusic = true
moonsx.db.selectedChannel = "Master"
WoWMock.actions = {}
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_true(moonsx.session.soundLoopTimer == nil, "不应存在音乐循环计时器")
T.assert_eq(CountAction("PlaySoundFile"), 1)
local duckCount = 0
for _, a in ipairs(WoWMock.actions) do
    if a.type == "SetCVar" and a.name == "Sound_EnableMusic" and a.value == "0" then
        duckCount = duckCount + 1
    end
end
T.assert_eq(duckCount, 1, "播放时应闪避游戏音乐一次")
moonsx:StopTrigger()
T.assert_eq(LiveTimers("soundloop"), 0, "停止后无残留循环计时器")
T.assert_eq(WoWMock.cvars["Sound_EnableMusic"], "1")

moonsx.db.selectedSound = "wukong"
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_true(moonsx.session.soundLoopTimer == nil, "足长音乐亦不循环")
moonsx:StopTrigger()

moonsx.db.selectedSound = "nightdance"
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_true(moonsx.session.soundLoopTimer == nil, "nightdance 只播一遍")
moonsx:StopTrigger()
moonsx.db.stopGameMusic = false
ok()

-- T4: 自动触发失败提示成功后复位
moonsx.db.trigger.enableAnimation = false
moonsx.db.trigger.enableSound = false
moonsx:Trigger(false)
T.assert_true(moonsx._autoPlayNotified == true, "首次失败应记录已提示")
moonsx:Trigger(false)
T.assert_true(moonsx._autoPlayNotified == true, "重复失败不重复提示")
moonsx.db.trigger.enableAnimation = true
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_true(moonsx._autoPlayNotified == nil, "成功后应复位提示状态")
moonsx:StopTrigger()
moonsx.db.trigger.enableAnimation = false
moonsx:Trigger(false)
T.assert_true(moonsx._autoPlayNotified == true, "复位后再次失败应重新提示")
moonsx.db.trigger.enableAnimation = true
moonsx.db.trigger.enableSound = true
ok()

-- T5: 播放中改尺寸/素材实时生效
moonsx.db.selectedTexture = "pedro"
moonsx.db.selectedSound = "pedro"
moonsx.db.displaySize = 256
moonsx:Trigger(false)
T.assert_not_nil(moonsx.session)
T.assert_eq(moonsx.AnimFrame._w, 256)
moonsx.db.displaySize = 128
moonsx:RefreshActivePlayback()
T.assert_eq(moonsx.AnimFrame._w, 128, "播放中改尺寸应实时缩放")
moonsx.db.selectedTexture = "supermarket"
moonsx:RefreshActivePlayback()
T.assert_eq(moonsx.session.textureKey, "supermarket", "播放中换素材应实时切换")
T.assert_eq(moonsx.AnimFrame.Texture._path, moonsx.textures.supermarket.path)
moonsx:StopTrigger()
-- 未播放时刷新无副作用
moonsx.db.displaySize = 256
moonsx:RefreshActivePlayback()
T.assert_true(moonsx.session == nil)
ok()

return n
