moonsx.CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- Midnight：SetRotation 第二参须为 vector2，不能传 "CENTER" 字符串。
-- 中心向量不可变，模块级缓存一份，避免旋转素材每帧分配。
local CENTER_VECTOR = CreateVector2D and CreateVector2D(0.5, 0.5) or nil

function moonsx:SetTextureRotation(texture, radians)
    if not texture then
        return
    end
    radians = tonumber(radians) or 0
    if CENTER_VECTOR then
        texture:SetRotation(radians, CENTER_VECTOR)
    else
        texture:SetRotation(radians)
    end
end

-- Midnight 起 Texture:SetMask(nil) 会报错；改用 MaskTexture 区域开关圆形遮罩。
function moonsx:SetCircularMaskEnabled(texture, enabled)
    if not texture then
        return
    end

    enabled = enabled and true or false
    local mask = texture._moonsxCircleMask
    if not mask then
        local parent = texture:GetParent()
        if not parent or not parent.CreateMaskTexture then
            return
        end
        mask = parent:CreateMaskTexture()
        mask:SetTexture(self.CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        mask:SetAllPoints(texture)
        texture._moonsxCircleMask = mask
        texture._moonsxCircleMaskOn = false
    end

    if texture._moonsxCircleMaskOn == enabled then
        return
    end

    if enabled then
        texture:AddMaskTexture(mask)
    else
        texture:RemoveMaskTexture(mask)
    end
    texture._moonsxCircleMaskOn = enabled
end

function moonsx:ClearTexture(texture)
    if not texture then
        return
    end
    self:SetCircularMaskEnabled(texture, false)
    -- Midnight 上 SetTexture(nil) 也可能不稳，用空串清空
    texture:SetTexture("")
    texture:SetTexCoord(0, 1, 0, 1)
end

function moonsx:SetAtlasFrame(texture, index, params)
    if not texture or not params then
        return
    end
    if not params.columns or not params.frameWidth or not params.frameHeight then
        return
    end
    if not params.atlasWidth or not params.atlasHeight or params.atlasWidth <= 0 or params.atlasHeight <= 0 then
        return
    end

    local col = index % params.columns
    local row = math.floor(index / params.columns)
    texture:SetTexCoord(
        (col * params.frameWidth) / params.atlasWidth,
        ((col + 1) * params.frameWidth) / params.atlasWidth,
        (row * params.frameHeight) / params.atlasHeight,
        ((row + 1) * params.frameHeight) / params.atlasHeight
    )
end

-- Pure frame/spin stepper shared by playback and options preview.
-- state: { frameIndex, accum, spinAngle }
-- opts.applySpin: update spinAngle when params.circular and params.spin (playback only)
-- returns: frameIndex, accum, spinAngle, frameChanged
function moonsx.AdvanceFrameState(state, elapsed, params, opts)
    opts = opts or {}
    local frameIndex = state.frameIndex or 0
    local accum = state.accum or 0
    local spinAngle = state.spinAngle or 0

    if not params then
        return frameIndex, accum, spinAngle, false
    end

    if opts.applySpin and params.circular and params.spin then
        local period = params.spinPeriod or 30
        if period > 0 then
            spinAngle = spinAngle + elapsed * (2 * math.pi / period)
        end
    end

    local fps = params.fps or 15
    local totalFrames = params.totalFrames or 1
    if totalFrames <= 0 or fps <= 0 then
        return frameIndex, accum, spinAngle, false
    end

    accum = accum + elapsed
    local step = 1 / fps
    if accum < step then
        return frameIndex, accum, spinAngle, false
    end

    local n = math.floor(accum / step)
    accum = accum - n * step
    frameIndex = (frameIndex + n) % totalFrames
    return frameIndex, accum, spinAngle, true
end
