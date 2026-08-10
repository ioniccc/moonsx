-- 触发总线：嗜血信号统一入口（LustTrigger / 手动触发共用）。
-- 所有信号过同一道闸门：触发开关与冷却过滤 → 会话级去重 → 墙钟持久去重 → Trigger。
local bus = {}
moonsx.TriggerBus = bus

-- Midnight secret 值安全读取（供检测器复用）
function bus.CanReadNumber(value)
    if value == nil then
        return false
    end
    if issecretvalue and issecretvalue(value) then
        return false
    end
    if canaccessvalue and not canaccessvalue(value) then
        return false
    end
    return type(value) == "number"
end

function bus.IsSecret(value)
    return value ~= nil and issecretvalue ~= nil and issecretvalue(value)
end

local function SameSignature(a, b)
    if not a or not b then
        return false
    end
    if a.spellID ~= b.spellID then
        return false
    end
    if a.auraInstanceID ~= nil and b.auraInstanceID ~= nil then
        return a.auraInstanceID == b.auraInstanceID
    end
    if bus.CanReadNumber(a.expirationTime) and bus.CanReadNumber(b.expirationTime) then
        return math.abs(a.expirationTime - b.expirationTime) < 1
    end
    -- 存在性信号没有精确到期：同 spellID 且时间接近视为同一次（合并余波）
    if a.at and b.at then
        return math.abs(a.at - b.at) < 2
    end
    return false
end

local function WallExpiresAt(sig)
    if bus.CanReadNumber(sig.remaining) then
        return time() + math.floor(sig.remaining + 0.5)
    end
    -- 存在性信号按疲劳类 debuff 满时长估计（期间本来也无法再开嗜血）
    return time() + 600
end

-- signature: { spellID, auraInstanceID?, expirationTime?, remaining?, vague? }
function bus:Signal(sig)
    local m = moonsx
    if not m.db or type(sig) ~= "table" or not sig.spellID then
        return false
    end

    if not m:ShouldAutoTrigger() then
        return false
    end

    sig.at = sig.at or GetTime()

    -- 会话级：同一 application 的重复信号只庆祝一次
    if SameSignature(self._session, sig) then
        return false
    end
    self._session = sig

    -- 墙钟：/reload 后会话清空，用持久化的到期时间挡住同一嗜血
    local wall = m.db.lastLustWall
    if wall and wall.spellID == sig.spellID then
        local expiresAt = tonumber(wall.expiresAt)
        if expiresAt and time() < expiresAt then
            return false
        end
    end

    m.db.lastLustWall = {
        spellID = sig.spellID,
        expiresAt = WallExpiresAt(sig),
    }

    m:Trigger(false)
    return true
end
