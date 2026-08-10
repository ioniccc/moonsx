-- 打断游戏音乐的两种方式：
--  Music 声道与游戏音乐同通道，StopMusic 须在「播放之前」调用，否则静音的是自己
--  其它声道用 Sound_EnableMusic 闪避游戏音乐，停止播放后还原原值
function moonsx:DuckGameMusic(channel)
    if not (self.db and self.db.stopGameMusic) then
        return
    end

    if channel == "Music" then
        StopMusic()
        self._musicDucked = "stopmusic"
        return
    end

    if not (GetCVar and SetCVar) then
        return
    end

    local prev = GetCVar("Sound_EnableMusic")
    self._musicDucked = prev or "1"
    SetCVar("Sound_EnableMusic", "0")
end

function moonsx:RestoreGameMusic()
    local ducked = self._musicDucked
    if not ducked then
        return
    end
    self._musicDucked = nil
    -- StopMusic 方式无需还原：游戏音乐会随场景自然恢复
    if ducked ~= "stopmusic" and SetCVar then
        SetCVar("Sound_EnableMusic", ducked)
    end
end

function moonsx:StopBLSound()
    if self.soundId ~= nil then
        StopSound(self.soundId)
        self.soundId = nil
    end
    self:RestoreGameMusic()
end

function moonsx:PlayBLSound(sound)
    self:StopBLSound()
    if not sound or not sound.path then
        return false, "未选择音乐"
    end

    local channel = (self.db and self.db.selectedChannel) or "Master"
    self:DuckGameMusic(channel)
    local willPlay, soundId = PlaySoundFile(sound.path, channel)
    if not willPlay then
        self:RestoreGameMusic()
        local label = sound.displayName or sound.path
        return false, "未找到音频或格式不可播放：" .. label
    end

    self.soundId = soundId
    return true
end
