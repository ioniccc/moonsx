local moving
local MIN_DISPLAY = 64
local MAX_DISPLAY = 512

local function ApplySavedPosition(frame)
    local p = moonsx.db.pos
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", p.x or 0, p.y or 0)
end

function moonsx:ClampDisplaySize(size)
    size = tonumber(size) or 256
    if size < MIN_DISPLAY then
        return MIN_DISPLAY
    end
    if size > MAX_DISPLAY then
        return MAX_DISPLAY
    end
    return math.floor(size + 0.5)
end

function moonsx:GetDisplayDimensions(params)
    local size = self:ClampDisplaySize(self.db and self.db.displaySize)
    local keepAspect = not self.db or self.db.keepAspect ~= false

    if not keepAspect or not params or not params.frameWidth or not params.frameHeight then
        return size, size
    end

    local fw = params.frameWidth
    local fh = params.frameHeight
    if fw <= 0 or fh <= 0 then
        return size, size
    end

    if fw >= fh then
        return size, math.max(1, math.floor(size * fh / fw + 0.5))
    end
    return math.max(1, math.floor(size * fw / fh + 0.5)), size
end

function moonsx:ApplyDisplaySize(params)
    local frame = self.AnimFrame
    if not frame then
        return
    end

    if not params and self.db and self.textures then
        params = self.textures[self.db.selectedTexture]
    end

    local w, h = self:GetDisplayDimensions(params)
    frame:SetSize(w, h)
end

local function SavePosition(frame)
    local cx, cy = frame:GetCenter()
    local ux, uy = UIParent:GetCenter()

    if not cx or not cy or not ux or not uy then
        return
    end

    local p = moonsx.db.pos
    p.x = cx - ux
    p.y = cy - uy
end

function moonsx:InitAnimationFrame()
    if self.AnimFrame then
        return
    end

    local frame = CreateFrame("Frame", "moonsxAnimFrame", UIParent)
    local w, h = self:GetDisplayDimensions(self.textures and self.db and self.textures[self.db.selectedTexture])
    frame:SetSize(w, h)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame.dragEnabled = false
    frame:EnableMouse(false)
    frame:Hide()
    ApplySavedPosition(frame)
    frame.Texture = frame:CreateTexture(nil, "OVERLAY")
    frame.Texture:SetAllPoints()

    frame:SetScript("OnDragStart", function(self)
        if not self.dragEnabled then
            return
        end
        moving = true
        self:StartMoving()
    end)

    frame:SetScript("OnDragStop", function(self)
        if not moving then
            return
        end
        moving = nil
        self:StopMovingOrSizing()
        SavePosition(self)
    end)

    self.AnimFrame = frame
end

function moonsx:EnableMoveMode()
    local frame = self.AnimFrame

    if not frame then
        return
    end

    self:ApplyDisplaySize()
    frame.dragEnabled = true
    frame:EnableMouse(true)

    if not frame.backdrop then
        frame.backdrop = frame:CreateTexture(nil, "BACKGROUND")
        frame.backdrop:SetAllPoints()
        frame.backdrop:SetColorTexture(0.25, 0.41, 0.88, 0.25)
    end

    if not frame.text then
        frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        frame.text:SetPoint("CENTER")
        frame.text:SetText("moonsx 动画框")
    end

    frame.backdrop:Show()
    frame.text:Show()
    frame:Show()
end

function moonsx:DisableMoveMode()
    local frame = self.AnimFrame

    if not frame then
        return
    end

    frame.dragEnabled = false
    frame:EnableMouse(false)

    if frame.backdrop then
        frame.backdrop:Hide()
    end

    if frame.text then
        frame.text:Hide()
    end
end

function moonsx:ResetAnimationPosition()
    if self.db and self.db.pos then
        self.db.pos.x = 0
        self.db.pos.y = 0
    end
    if self.AnimFrame then
        ApplySavedPosition(self.AnimFrame)
    end
    self:Notify("动画框位置已重置")
end
