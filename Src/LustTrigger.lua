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

eventFrame:RegisterUnitEvent("UNIT_AURA", "player")

eventFrame:SetScript("OnEvent", function(_, event, ...)
    if moonsx[event] then
        moonsx[event](moonsx, event, ...)
    end
end)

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

local function IsSameLustApplication(last, current)
    if not last or not current then
        return false
    end
    if last.spellID ~= current.spellID then
        return false
    end
    if last.auraInstanceID ~= nil and current.auraInstanceID ~= nil then
        return last.auraInstanceID == current.auraInstanceID
    end
    if CanReadNumber(last.expirationTime) and CanReadNumber(current.expirationTime) then
        return math.abs(last.expirationTime - current.expirationTime) < 1
    end
    return false
end

function moonsx:UNIT_AURA(_, unit)
    if unit ~= "player" then
        return
    end

    if not self:ShouldAutoTrigger() then
        return
    end

    for spellID in pairs(lustDebuffs) do
        local ok, result = pcall(EvaluateLustAura, spellID)
        if ok and result then
            local last = self.db and self.db.lastLustTrigger
            if IsSameLustApplication(last, result) then
                return
            end

            if self.db then
                self.db.lastLustTrigger = {
                    spellID = result.spellID,
                    expirationTime = result.expirationTime,
                    auraInstanceID = result.auraInstanceID
                }
            end

            self:Trigger(false)
            return
        end
    end
end
