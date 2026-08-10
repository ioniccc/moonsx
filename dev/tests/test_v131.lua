--[[ 1.3.1 regression: music duck timing / random pair consistency / lust dedup semantics
     1.4.0 适配：触发改走 TriggerBus 闸门 + PlaybackSession，UNIT_AURA 有 0.1s 合并调度 ]]
local T = Test
local n = 0

local function ok()
    n = n + 1
end

-- 只数「真实播放会话」计时器，忽略 0.1s 事件合并的尾随计时器
local function SessionTimers()
    local c = 0
    for _, t in ipairs(WoWMock.timers) do
        if t._moonsxKind == "session" and not t._cancelled and not t._fired then
            c = c + 1
        end
    end
    return c
end

local function FireCoalesce()
    local snapshot = {}
    for _, t in ipairs(WoWMock.timers) do
        if t._moonsxKind == "coalesce" and not t._cancelled and not t._fired then
            table.insert(snapshot, t)
        end
    end
    for _, t in ipairs(snapshot) do
        t:Fire()
    end
end

moonsxDB = {}
moonsx:InitDb()
moonsx:InitAnimationFrame()

-- A1: Master 声道 + 打断游戏音乐 → SetCVar 闪避须在 PlaySoundFile 之前，停止后还原
moonsx.db.stopGameMusic = true
moonsx.db.selectedChannel = "Master"
moonsx.db.trigger.enableAnimation = false
WoWMock.actions = {}
T.assert_true(moonsx:RunPlayback())
local idxDuck, idxPlay
for i, a in ipairs(WoWMock.actions) do
    if a.type == "SetCVar" and a.name == "Sound_EnableMusic" and a.value == "0" and not idxDuck then
        idxDuck = i
    end
    if a.type == "PlaySoundFile" and not idxPlay then
        idxPlay = i
    end
end
T.assert_not_nil(idxDuck)
T.assert_not_nil(idxPlay)
T.assert_true(idxDuck < idxPlay, "SetCVar 闪避须在 PlaySoundFile 之前")
moonsx:StopTrigger()
T.assert_eq(WoWMock.cvars["Sound_EnableMusic"], "1")
ok()

-- A2: Music 声道回退 StopMusic（播放前调用），且不动 Sound_EnableMusic
WoWMock.actions = {}
moonsx.db.selectedChannel = "Music"
T.assert_true(moonsx:RunPlayback())
local idxStop, idxPlay2, sawDuck
for i, a in ipairs(WoWMock.actions) do
    if a.type == "StopMusic" and not idxStop then
        idxStop = i
    end
    if a.type == "PlaySoundFile" and not idxPlay2 then
        idxPlay2 = i
    end
    if a.type == "SetCVar" and a.name == "Sound_EnableMusic" and a.value == "0" then
        sawDuck = true
    end
end
T.assert_not_nil(idxStop)
T.assert_not_nil(idxPlay2)
T.assert_true(idxStop < idxPlay2, "Music 声道：StopMusic 须在播放之前")
T.assert_true(not sawDuck, "Music 声道不应动 Sound_EnableMusic")
moonsx:StopTrigger()
moonsx.db.selectedChannel = "Master"
moonsx.db.stopGameMusic = false
moonsx.db.trigger.enableAnimation = true
ok()

-- B1: 随机模式下停止定时器的时长必须对应「实际播放的」素材（无二次抽样）
moonsx.db.randomize = true
moonsx.db.trigger.duration = 20
local origRandom = math.random
local call = 0
math.random = function(m)
    call = call + 1
    return ((call - 1) % m) + 1
end
moonsx:Trigger(false)
math.random = origRandom
T.assert_not_nil(moonsx.session)
T.assert_not_nil(moonsx.session.timer)
local startedPath = moonsx.AnimFrame.Texture._path
local started
for _, tex in pairs(moonsx.textures) do
    if tex.path == startedPath then
        started = tex
        break
    end
end
T.assert_not_nil(started)
T.assert_eq(moonsx.session.timer._duration, moonsx:GetTriggerDuration(started))
moonsx:StopTrigger()

-- B2: RunPlayback 直接返回实际使用的素材
call = 0
math.random = function(m)
    call = call + 1
    return ((call - 1) % m) + 1
end
local okPlay, _, used = moonsx:RunPlayback()
math.random = origRandom
T.assert_true(okPlay == true)
T.assert_not_nil(used)
T.assert_eq(used.path, moonsx.AnimFrame.Texture._path)
moonsx:StopTrigger()
moonsx.db.randomize = false
moonsx.db.trigger.duration = 40
ok()

-- C1: 新鲜嗜血触发一次
WoWMock.setAura(57723, GetTime() + 600, 101)
local before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player")
FireCoalesce()
T.assert_true(SessionTimers() > before, "新鲜嗜血应触发")
ok()

-- C2: 会话级去重（墙钟已过期、播放已停止，只剩会话守卫生效）
moonsx:StopTrigger()
WoWMock.advanceWall(601)
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player")
FireCoalesce()
T.assert_eq(SessionTimers(), before)
ok()

-- C3: /reload 后全新一轮嗜血正常触发并写入墙钟
WoWMock.setTime(3000)
WoWMock.setAura(57723, GetTime() + 600, 202)
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player")
FireCoalesce()
T.assert_true(SessionTimers() > before, "新一轮嗜血应触发")
ok()

-- C4: 再次 /reload：会话清空 + GetTime 基准变化 + auraInstanceID 变化，
-- 只剩墙钟守卫：到期时间未过则不误触发
moonsx:StopTrigger()
moonsx.TriggerBus._session = nil
WoWMock.setTime(6000)
WoWMock.setAura(57723, GetTime() + 590, 303)
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player")
FireCoalesce()
T.assert_eq(SessionTimers(), before, "/reload 后同一嗜血不应误触发")
ok()

-- C5: 墙钟到期后的嗜血正常触发
WoWMock.advanceWall(601)
WoWMock.setAura(57723, GetTime() + 600, 404)
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "player")
FireCoalesce()
T.assert_true(SessionTimers() > before, "墙钟到期后新嗜血应触发")
moonsx:StopTrigger()
ok()

-- C6: 12.1 secret payload（注册已按 player 过滤，secret unit 视为 player 放行）
WoWMock.advanceWall(601)
WoWMock.setAura(57723, GetTime() + 600, 505)
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", { __secret = true })
FireCoalesce()
T.assert_true(SessionTimers() > before, "secret unit payload 不应阻断触发")
moonsx:StopTrigger()
ok()

-- C7: 非 secret 的非 player unit 仍被忽略
before = SessionTimers()
moonsx:UNIT_AURA("UNIT_AURA", "party1")
FireCoalesce()
T.assert_eq(SessionTimers(), before)
ok()

return n
