-- 嗜血检测器：Secret 降级链三路信号统一交 TriggerBus 过闸门。
--  路径 1 精确扫描：疲劳 debuff 标记 Never Secret 时按 spellID 读取精确到期
--  路径 2 存在性：精确受限但 UNIT_AURA payload 可读，凭 addedAuras 出现信号
--  路径 3 全受限：无法自动检测，一次性提示手动兜底
local eventFrame = CreateFrame("Frame")

-- 疲劳类 debuff：多数被标记为 Never Secret，可用 spellID 查询
-- https://warcraft.wiki.gg/wiki/API_C_UnitAuras.GetPlayerAuraBySpellID
local lustDebuffs = {
    [57723] = true, -- Exhaustion
    [57724] = true, -- Sated
    [80354] = true, -- Temporal Displacement
    [95809] = true, -- Insanity (Hunter Pet)
    [160455] = true, -- Fatigued
    [264689] = true, -- Fatigued
    [390435] = true -- Exhaustion
}

local FRESH_REMAINING = 560 -- 满时长约 600s，≥560 视为刚获得

local function CanReadNumber(value)
    return moonsx.TriggerBus.CanReadNumber(value)
end

local function IsSecret(value)
    return moonsx.TriggerBus.IsSecret(value)
end

local function EvaluateLustAura(spellID)
    local aura = C_UnitAuras.GetPlayerAuraBySpellID(spellID)
    if not aura then
        return nil
    end

    local expiration = aura.expirationTime
    -- Midnight：受限时 expirationTime 可能为 secret；无法判断「刚获得」则跳过，避免误触
    if not CanReadNumber(expiration) then
        return nil
    end

    local remaining = expiration - GetTime()
    if remaining < FRESH_REMAINING then
        return nil
    end

    return {
        spellID = spellID,
        expirationTime = expiration,
        auraInstanceID = aura.auraInstanceID
    }
end

-- 全受限环境的一次性提示（每会话一次，且只在战斗中提示）
function moonsx:HintManualLustFallback()
    if self._lustFallbackHinted then
        return
    end
    if not UnitAffectingCombat("player") then
        return
    end
    self._lustFallbackHinted = true
    self:Notify("当前环境光环数据受限，嗜血可能无法自动检测；需要时可右键小地图按钮手动试播", true)
end

-- 单次 UNIT_AURA 事件的评估（由 0.1s 合并调度驱动）
function moonsx:EvaluateLustEvent(updateInfo)
    if not self.db then
        return false
    end

    -- updateInfo 预过滤：非全量且无新增 → 与「获得嗜血」无关，直接跳过
    if type(updateInfo) == "table" and not IsSecret(updateInfo) and not updateInfo.isFullUpdate then
        local added = updateInfo.addedAuras
        if added == nil or (type(added) == "table" and #added == 0) then
            return false
        end
    end

    -- 路径 1：精确扫描（外层单次 pcall；12.1 起按 spellID 查询在 secret 时不抛错，pcall 仅防御）
    local scanOk, scanResult = pcall(function()
        for spellID in pairs(lustDebuffs) do
            local r = EvaluateLustAura(spellID)
            if r then
                return r
            end
        end
        return nil
    end)
    if scanOk and scanResult then
        return self.TriggerBus:Signal({
            spellID = scanResult.spellID,
            auraInstanceID = scanResult.auraInstanceID,
            expirationTime = scanResult.expirationTime,
            remaining = scanResult.expirationTime - GetTime(),
        })
    end

    -- 路径 2：仅存在性（精确查询受限，但事件 payload 可读）
    if type(updateInfo) == "table" and not IsSecret(updateInfo) and type(updateInfo.addedAuras) == "table" then
        for _, aura in ipairs(updateInfo.addedAuras) do
            local spellId = aura and aura.spellId
            if CanReadNumber(spellId) and lustDebuffs[spellId] then
                local iid = aura.auraInstanceID
                if IsSecret(iid) then
                    iid = nil
                end
                return self.TriggerBus:Signal({
                    spellID = spellId,
                    auraInstanceID = iid,
                    vague = true,
                })
            end
        end
    end

    -- 路径 3：全受限
    self:HintManualLustFallback()
    return false
end

-- 0.1s 事件合并：前缘立即评估，窗口内的后续事件合并为一次尾随评估
local lastEvalAt = 0
local trailingTimer = nil
local latestUnit, latestInfo

local function DispatchLustEvent(unit, updateInfo)
    lastEvalAt = GetTime()
    moonsx:EvaluateLustEvent(updateInfo)
end

function moonsx:UNIT_AURA(_, unit, updateInfo)
    -- 12.1：限制期间事件 payload 为完全 secret。本事件已按 player 过滤注册，
    -- 收到的事件必然属于 player，secret unit 直接放行，避免静默失效
    if not IsSecret(unit) and unit ~= "player" then
        return
    end

    latestUnit = unit
    latestInfo = updateInfo

    if GetTime() - lastEvalAt >= 0.1 then
        DispatchLustEvent(unit, updateInfo)
        return
    end

    if trailingTimer then
        return
    end
    trailingTimer = C_Timer.After(0.1, function()
        trailingTimer = nil
        DispatchLustEvent(latestUnit, latestInfo)
    end)
    trailingTimer._moonsxKind = "coalesce"
end

-- 自动检测开关：动画与音乐全关时注销 UNIT_AURA，任一开启即恢复监听
function moonsx:UpdateLustWatch()
    local trig = self.db and self.db.trigger or {}
    local watch = (trig.enableAnimation ~= false) or (trig.enableSound ~= false)
    if watch and not self._lustWatching then
        self._lustWatching = true
        eventFrame:RegisterUnitEvent("UNIT_AURA", "player")
    elseif not watch and self._lustWatching then
        self._lustWatching = nil
        eventFrame:UnregisterEvent("UNIT_AURA")
    end
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if moonsx[event] then
        moonsx[event](moonsx, event, ...)
    end
end)
