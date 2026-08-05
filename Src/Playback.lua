-- 动画 -> 配对音乐：显式 sound > 同名 key > 当前所选 > 任意一首
function moonsx:FindSoundForTexture(textureKey, textureData)
    local preferred = textureData and textureData.sound
    if preferred and self.sounds[preferred] then
        return preferred, self.sounds[preferred]
    end

    if textureKey and self.sounds[textureKey] then
        return textureKey, self.sounds[textureKey]
    end

    local fallbackKey = self.db and self.db.selectedSound
    if fallbackKey and self.sounds[fallbackKey] then
        return fallbackKey, self.sounds[fallbackKey]
    end

    for key, data in pairs(self.sounds) do
        return key, data
    end

    return nil, nil
end

function moonsx:GetPlaybackPair()
    if self.db.randomize then
        local keys = {}
        for key in pairs(self.textures) do
            table.insert(keys, key)
        end

        if #keys == 0 then
            return nil, nil
        end

        local textureKey = keys[math.random(#keys)]
        local texture = self.textures[textureKey]

        if self.db.randomMix then
            local soundKeys = {}
            for key in pairs(self.sounds) do
                table.insert(soundKeys, key)
            end
            if #soundKeys == 0 then
                return texture, nil
            end
            local soundKey = soundKeys[math.random(#soundKeys)]
            return texture, self.sounds[soundKey]
        end

        local _, sound = self:FindSoundForTexture(textureKey, texture)
        return texture, sound
    end

    local textureKey = self.db.selectedTexture
    local soundKey = self.db.selectedSound
    return textureKey and self.textures[textureKey], soundKey and self.sounds[soundKey]
end

function moonsx:GetTriggerDuration(texture)
    local configured = self.db and self.db.trigger and tonumber(self.db.trigger.duration)
    if not configured or configured <= 0 then
        configured = 40
    end
    -- 素材可指定固定时长（如悟空 Bloodlust Edition）
    if texture and texture.duration and texture.duration > 0 then
        return texture.duration
    end
    -- 其余素材（Pedro / Sailor Moon / 超市旋转等）按触发器时长播放；
    -- 短循环精灵会在期间反复循环，不再按「播完一轮」提前停掉
    return configured
end

function moonsx:RunPlayback()
    local texture, sound = self:GetPlaybackPair()
    local trig = self.db and self.db.trigger or {}
    local enableAnim = trig.enableAnimation ~= false
    local enableSound = trig.enableSound ~= false
    local errors = {}
    local animOk = false
    local soundOk = false

    if not enableAnim and not enableSound then
        return false, "动画与音乐均已关闭"
    end

    if enableSound then
        if sound then
            local ok, err = self:PlayBLSound(sound)
            soundOk = ok
            if not ok and err then
                table.insert(errors, err)
            end
        else
            table.insert(errors, "未选择音乐")
        end
    end

    if enableAnim then
        if texture then
            local callOk, retOk, retErr = pcall(function()
                return self:StartAnimation(texture)
            end)
            if not callOk then
                table.insert(errors, "动画播放异常：" .. tostring(retOk))
            elseif retOk then
                animOk = true
            elseif retErr then
                table.insert(errors, retErr)
            else
                table.insert(errors, "动画启动失败")
            end
        else
            table.insert(errors, "未选择动画")
        end
    end

    if animOk or soundOk then
        return true
    end

    if #errors == 0 then
        return false, "没有可播放的素材"
    end
    return false, table.concat(errors, "；")
end

function moonsx:Trigger(fromUser)
    if self._triggerTimer then
        return
    end

    local ok, err = self:RunPlayback()
    if not ok then
        if fromUser then
            self:Notify(err, true)
        elseif not self._autoPlayNotified then
            self._autoPlayNotified = true
            self:Notify(err, true)
        end
        return
    end

    local texture = select(1, self:GetPlaybackPair())
    self._lastTriggerTime = GetTime()
    self._triggerTimer = C_Timer.NewTimer(self:GetTriggerDuration(texture), function()
        self:StopTrigger()
    end)
end

function moonsx:StopTrigger()
    if self._triggerTimer then
        self._triggerTimer:Cancel()
        self._triggerTimer = nil
    end

    self:StopBLSound()
    self:StopAnimation()
end

function moonsx:ShouldAutoTrigger()
    if not self.db then
        return true
    end

    local trig = self.db.trigger or {}
    if trig.onlyInInstance then
        local inInstance, instanceType = IsInInstance()
        if not inInstance or (instanceType ~= "party" and instanceType ~= "raid" and instanceType ~= "scenario") then
            return false
        end
    end

    if trig.onlyInCombat and not UnitAffectingCombat("player") then
        return false
    end

    local cooldown = tonumber(trig.cooldown) or 0
    if cooldown > 0 and self._lastTriggerTime then
        if GetTime() - self._lastTriggerTime < cooldown then
            return false
        end
    end

    return true
end
