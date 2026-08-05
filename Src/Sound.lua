function moonsx:StopBLSound()
    if self.soundId == nil then
        return
    end

    if self.db and self.db.stopGameMusic then
        StopMusic()
    end

    StopSound(self.soundId)
    self.soundId = nil
end

function moonsx:PlayBLSound(sound)
    self:StopBLSound()
    if not sound or not sound.path then
        return false, "未选择音乐"
    end

    local channel = (self.db and self.db.selectedChannel) or "Master"
    local willPlay, soundId = PlaySoundFile(sound.path, channel)
    if not willPlay then
        local label = sound.displayName or sound.path
        return false, "未找到音频或格式不可播放：" .. label
    end

    self.soundId = soundId
    return true
end
