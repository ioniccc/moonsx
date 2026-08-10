-- 播放核心：PlaybackSession 为单一事实源。
-- 配对 / 时长 / 计时 / 来源在 StartPlaybackSession 一次决策，
-- 停止、试播占用、UI 状态、实时刷新全部围绕 moonsx.session。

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

-- 洗牌队列：每个素材池轮流出队，一轮内不重复；抽空后重新洗牌
function moonsx:_NextShuffleKey(poolName, sourceTable)
    self._shufflePools = self._shufflePools or {}
    local pool = self._shufflePools[poolName]
    if not pool or #pool == 0 then
        pool = {}
        for key in pairs(sourceTable) do
            table.insert(pool, key)
        end
        for i = #pool, 2, -1 do
            local j = math.random(i)
            pool[i], pool[j] = pool[j], pool[i]
        end
        self._shufflePools[poolName] = pool
    end
    while #pool > 0 do
        local key = table.remove(pool)
        if sourceTable[key] then
            return key
        end
    end
    return nil
end

-- 素材增删后洗牌池作废，下一轮按最新集合重洗
function moonsx:ResetShufflePools()
    self._shufflePools = nil
end

-- 返回 textureKey, texture, soundKey, sound
function moonsx:GetPlaybackPair()
    if self.db.randomize then
        local textureKey = self:_NextShuffleKey("texture", self.textures)
        if not textureKey then
            return nil, nil
        end
        local texture = self.textures[textureKey]

        if self.db.randomMix then
            local soundKey = self:_NextShuffleKey("sound", self.sounds)
            if not soundKey then
                return textureKey, texture, nil, nil
            end
            return textureKey, texture, soundKey, self.sounds[soundKey]
        end

        local soundKey, sound = self:FindSoundForTexture(textureKey, texture)
        return textureKey, texture, soundKey, sound
    end

    local textureKey = self.db.selectedTexture
    local soundKey = self.db.selectedSound
    return textureKey, textureKey and self.textures[textureKey],
        soundKey, soundKey and self.sounds[soundKey]
end

function moonsx:GetConfiguredTriggerDuration()
    local configured = self.db and self.db.trigger and tonumber(self.db.trigger.duration)
    if not configured or configured <= 0 then
        return 40
    end
    return configured
end

-- 解析播放策略：仅识别 loop / fixed 两套动画规则（见 MediaCatalog 头部契约）
-- 音乐不参与规则分支：一律只播一遍
function moonsx:ResolvePlaybackPolicy(texture)
    local rule = texture and texture.playback
    if rule ~= "fixed" then
        rule = "loop"
    end

    local configured = self:GetConfiguredTriggerDuration()
    local duration
    if rule == "fixed" then
        duration = tonumber(texture and texture.duration) or configured
    else
        duration = configured
    end

    return {
        rule = rule,
        duration = duration,
    }
end

function moonsx:GetTriggerDuration(texture)
    return self:ResolvePlaybackPolicy(texture).duration
end

-- 一次决策：配对 + 规则时长
function moonsx:PlanPlayback()
    local textureKey, texture, soundKey, sound = self:GetPlaybackPair()
    local policy = self:ResolvePlaybackPolicy(texture)
    return {
        textureKey = textureKey,
        texture = texture,
        soundKey = soundKey,
        sound = sound,
        duration = policy.duration,
        playback = policy.rule,
    }
end

function moonsx:_NotifyPlaybackState()
    if self.UpdatePlaybackButton then
        self.UpdatePlaybackButton()
    end
end

-- 执行播放计划：启动声画、建立 session 计时。返回 ok, err, session
function moonsx:StartPlaybackSession(plan, origin)
    local trig = self.db and self.db.trigger or {}
    local enableAnim = trig.enableAnimation ~= false
    local enableSound = trig.enableSound ~= false

    if not enableAnim and not enableSound then
        return false, "动画与音乐均已关闭", nil
    end

    local errors = {}
    local animOk = false
    local soundOk = false

    if enableSound then
        if plan.sound then
            local okS, errS = self:PlayBLSound(plan.sound)
            soundOk = okS
            if not okS and errS then
                table.insert(errors, errS)
            end
        else
            table.insert(errors, "未选择音乐")
        end
    end

    if enableAnim then
        if plan.texture then
            local callOk, retOk, retErr = pcall(function()
                return self:StartAnimation(plan.texture)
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

    if not (animOk or soundOk) then
        self:StopBLSound()
        self:StopAnimation()
        if #errors == 0 then
            return false, "没有可播放的素材", nil
        end
        return false, table.concat(errors, "；"), nil
    end

    local session = {
        texture = plan.texture,
        textureKey = plan.textureKey,
        sound = plan.sound,
        soundKey = plan.soundKey,
        duration = plan.duration,
        origin = origin,
        startedAt = GetTime(),
        animPlaying = animOk,
        soundPlaying = soundOk,
    }
    session.timer = C_Timer.NewTimer(plan.duration, function()
        moonsx:StopTrigger()
    end)
    session.timer._moonsxKind = "session"
    self.session = session

    self._lastTriggerTime = session.startedAt
    -- 成功后复位：下次自动触发失败重新获得一次提示机会
    self._autoPlayNotified = nil
    self:_NotifyPlaybackState()
    return true, nil, session
end

-- 兼容入口：无占用守卫的直接播放（测试与内部用）
function moonsx:RunPlayback()
    local ok, err, session = self:StartPlaybackSession(self:PlanPlayback(), "user")
    return ok, err, session and session.texture
end

function moonsx:Trigger(fromUser)
    if self.session then
        -- 试播/庆祝进行中：用户手动触发时给出占用提示
        if fromUser then
            self:Notify("正在播放中，请先停止再试播", true)
        end
        return
    end

    local ok, err = self:StartPlaybackSession(self:PlanPlayback(), fromUser and "user" or "auto")
    if not ok then
        if fromUser then
            self:Notify(err, true)
        elseif not self._autoPlayNotified then
            self._autoPlayNotified = true
            self:Notify(err, true)
        end
        return
    end
end

function moonsx:StopTrigger()
    local session = self.session
    if session then
        if session.timer then
            session.timer:Cancel()
        end
        self.session = nil
    end

    self:StopBLSound()
    self:StopAnimation()
    self:_NotifyPlaybackState()
end

-- 播放中改设置实时生效：换素材重启动画，改尺寸只重排不打断
function moonsx:RefreshActivePlayback()
    local session = self.session
    if not session or not session.animPlaying then
        return
    end

    if not self.db.randomize and self.db.selectedTexture ~= session.textureKey then
        local texture = self.textures[self.db.selectedTexture]
        if texture then
            session.texture = texture
            session.textureKey = self.db.selectedTexture
            self:StartAnimation(texture)
        end
        return
    end

    local texture = session.texture
    local frame = self.AnimFrame
    if not texture or not frame then
        return
    end

    if texture.circular then
        local size = self:ClampDisplaySize(self.db.displaySize)
        frame:SetSize(size, size)
        if texture.spin and frame.Texture then
            local boost = size * 1.42
            frame.Texture:ClearAllPoints()
            frame.Texture:SetSize(boost, boost)
            frame.Texture:SetPoint("CENTER")
        end
    else
        self:ApplyDisplaySize(texture)
    end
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
