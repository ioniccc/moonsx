-- AdvanceFrameState 的常量 opts：避免 OnUpdate 每帧分配字面量表
local ADVANCE_OPTS = { applySpin = true }

local function IsPowerOfTwo(n)
    n = math.floor(tonumber(n) or 0)
    if n < 1 then
        return false
    end
    while n > 1 do
        if n % 2 ~= 0 then
            return false
        end
        n = n / 2
    end
    return true
end

function moonsx:WarnIfTextureNotPowerOfTwo(params)
    if not params or not params.displayName then
        return
    end
    if params.atlasWidth and not IsPowerOfTwo(params.atlasWidth) then
        self:Notify("图集「" .. params.displayName .. "」宽度 " .. params.atlasWidth .. " 非 2 的幂，WoW 可能无法加载", true)
    end
    if params.atlasHeight and not IsPowerOfTwo(params.atlasHeight) then
        self:Notify("图集「" .. params.displayName .. "」高度 " .. params.atlasHeight .. " 非 2 的幂，WoW 可能无法加载", true)
    end
end

function moonsx:StartAnimation(params)
    self:StopAnimation()

    local frame = self.AnimFrame
    if not params or not frame then
        return false, "动画参数无效"
    end

    if not params.path or params.path == "" then
        return false, "动画路径无效"
    end

    local fps = params.fps or 15
    if fps <= 0 then
        return false, "动画帧率须大于 0"
    end

    if not params.columns or not params.frameWidth or not params.frameHeight
        or not params.atlasWidth or not params.atlasHeight or not params.totalFrames then
        return false, "动画图集参数不完整"
    end

    if params.totalFrames < 1 then
        return false, "动画总帧数须 ≥ 1"
    end

    local texture = frame.Texture
    if params.circular then
        local size = self:ClampDisplaySize(self.db and self.db.displaySize)
        frame:SetSize(size, size)
    else
        self:ApplyDisplaySize(params)
    end

    -- 播放状态收编到动画框实例（替代文件级共享状态，预览/正式播放互不干扰）
    local state = { frameIndex = 0, accum = 0, spinAngle = 0 }
    frame._animState = state
    texture:SetTexture(params.path)
    self:SetCircularMaskEnabled(texture, params.circular and true or false)
    self:SetTextureRotation(texture, 0)
    self:SetAtlasFrame(texture, 0, params)
    -- 旋转时客户端会缩小贴图以保边框，圆形素材略放大以抵消
    if params.circular and params.spin then
        local size = self:ClampDisplaySize(self.db and self.db.displaySize)
        local boost = size * 1.42
        texture:ClearAllPoints()
        texture:SetSize(boost, boost)
        texture:SetPoint("CENTER")
    else
        texture:ClearAllPoints()
        texture:SetAllPoints()
    end
    frame:SetFrameStrata("HIGH")
    frame:SetFrameLevel(200)
    frame:Show()
    frame:SetScript("OnUpdate", function(_, elapsed)
        local changed
        state.frameIndex, state.accum, state.spinAngle, changed = moonsx.AdvanceFrameState(state, elapsed, params, ADVANCE_OPTS)
        if params.circular and params.spin then
            local period = params.spinPeriod or 30
            if period > 0 then
                moonsx:SetTextureRotation(texture, state.spinAngle)
            end
        end
        if changed then
            self:SetAtlasFrame(texture, state.frameIndex, params)
        end
    end)
    return true
end

function moonsx:StopAnimation()
    local frame = self.AnimFrame
    if not frame then
        return
    end

    frame:SetScript("OnUpdate", nil)
    frame._animState = nil
    if frame.Texture then
        self:SetTextureRotation(frame.Texture, 0)
        frame.Texture:ClearAllPoints()
        frame.Texture:SetAllPoints()
        self:ClearTexture(frame.Texture)
    end
    frame:Hide()
end
