--[[
  Minimal WoW API stubs for offline moonsx development.
  Loaded only by dev/load_addon.lua / run_tests.lua — never by the .toc.
]]

local Mock = {
    time = 1000,
    wallTime = 1754000000,
    inInstance = false,
    instanceType = "none",
    inCombat = false,
    auras = {}, -- [spellID] = { expirationTime=, auraInstanceID= }
    playedSounds = {},
    actions = {}, -- ordered side-effect log: PlaySoundFile/StopMusic/StopSound/SetCVar
    cvars = { ["Sound_EnableMusic"] = "1" },
    timers = {},
    frames = {},
}

local function noop() end

local function makeTexture(parent)
    local tex = {
        _parent = parent,
        _path = nil,
        _coords = nil,
        _mask = nil,
        _rotation = 0,
        _w = 0,
        _h = 0,
    }
    function tex:SetTexture(path) self._path = path end
    function tex:SetTexCoord(l, r, t, b) self._coords = { l, r, t, b } end
    function tex:SetMask(mask) self._mask = mask end
    function tex:SetRotation(a) self._rotation = a end
    function tex:SetSize(w, h) self._w, self._h = w, h end
    function tex:SetWidth(w) self._w = w end
    function tex:SetHeight(h) self._h = h end
    function tex:SetPoint() end
    function tex:ClearAllPoints() end
    function tex:SetAllPoints() end
    function tex:GetParent() return self._parent end
    function tex:AddMaskTexture(mask) self._mask = mask end
    function tex:RemoveMaskTexture(mask) self._mask = nil end
    function tex:SetHorizTile() end
    function tex:SetVertTile() end
    function tex:SetColorTexture(r, g, b, a) self._color = { r, g, b, a } end
    -- 12.1 TextureBase:SetRadialProgressBarPercent 桩（预览径向进度扫描）
    function tex:SetRadialProgressBarPercent(p) self._radial = p end
    function tex:SetVertexColor(r, g, b, a) self._vertex = { r, g, b, a } end
    function tex:SetAlpha() end
    function tex:SetDrawLayer() end
    function tex:Show() end
    function tex:Hide() end
    function tex:GetWidth() return self._w end
    function tex:GetHeight() return self._h end
    setmetatable(tex, { __index = function()
        return noop
    end })
    return tex
end

local function makeFontString(parent)
    local fs = {
        _parent = parent,
        _text = "",
    }
    function fs:SetText(t) self._text = t or "" end
    function fs:GetText() return self._text end
    function fs:SetFontObject() end
    function fs:SetTextColor(r, g, b, a) self._textcolor = { r, g, b, a } end
    function fs:SetJustifyH() end
    function fs:SetJustifyV() end
    function fs:SetWidth() end
    function fs:SetHeight() end
    function fs:SetPoint() end
    function fs:SetAllPoints() end
    function fs:Show() end
    function fs:Hide() end
    function fs:SetWordWrap() end
    setmetatable(fs, { __index = function()
        return noop
    end })
    return fs
end

local frameMeta = {}
frameMeta.__index = function(self, key)
    if frameMeta[key] then
        return frameMeta[key]
    end
    if type(key) ~= "string" then
        return nil
    end
    -- 内部字段与业务小写字段：读到 nil（与真实 WoW 未赋值一致）
    -- 禁止缓存到 self，否则会污染 `if frame.backdrop then` 等判断
    local first = string.sub(key, 1, 1)
    if first == "_" or first < "A" or first > "Z" then
        return nil
    end
    -- PascalCase：未知 API 方法 → 临时 noop（不写入实例）
    return function(obj, ...)
        return obj
    end
end

function frameMeta:SetScript(handler, fn)
    self._scripts[handler] = fn
end

-- 12.1 Frame:SetOnUpdateMode 桩（记录 mode 供断言；OnUpdate 仍由 _scripts 承载）
function frameMeta:SetOnUpdateMode(mode)
    self._onUpdateMode = mode
end

function frameMeta:GetScript(handler)
    return self._scripts[handler]
end

function frameMeta:RegisterEvent(event)
    self._events[event] = true
end

function frameMeta:RegisterUnitEvent(event, unit)
    self._events[event] = unit or true
end

function frameMeta:UnregisterEvent(event)
    self._events[event] = nil
end

function frameMeta:CreateMaskTexture()
    return makeTexture(self)
end

function frameMeta:CreateTexture(...)
    local tex = makeTexture(self)
    table.insert(self._textures, tex)
    return tex
end

function frameMeta:CreateFontString(...)
    local fs = makeFontString(self)
    table.insert(self._fontstrings, fs)
    return fs
end

function frameMeta:SetParent(parent)
    self._parent = parent
end

function frameMeta:GetParent()
    return self._parent
end

function frameMeta:SetPoint(point, relativeTo, relativePoint, x, y)
    self._points = self._points or {}
    table.insert(self._points, {
        point = point,
        relativeTo = relativeTo,
        relativePoint = relativePoint or point,
        x = x or 0,
        y = y or 0,
    })
end
function frameMeta:GetPoint(index)
    local p = self._points and self._points[index or 1]
    if not p then
        return nil
    end
    return p.point, p.relativeTo, p.relativePoint, p.x, p.y
end
function frameMeta:ClearAllPoints() self._points = {} end
function frameMeta:SetAllPoints() end
function frameMeta:SetSize(w, h) self._w, self._h = w, h end
function frameMeta:SetWidth(w) self._w = w end
function frameMeta:SetHeight(h) self._h = h end
function frameMeta:GetWidth() return self._w or 0 end
function frameMeta:GetHeight() return self._h or 0 end
function frameMeta:Show() self._shown = true end
function frameMeta:Hide() self._shown = false end
function frameMeta:IsShown() return self._shown end
function frameMeta:SetShown(on) self._shown = on and true or false end
function frameMeta:EnableMouse() end
function frameMeta:EnableMouseWheel() end
function frameMeta:SetMovable() end
function frameMeta:RegisterForDrag() end
function frameMeta:RegisterForClicks() end
function frameMeta:SetClampedToScreen() end
function frameMeta:SetFrameStrata() end
function frameMeta:SetFrameLevel() end
function frameMeta:SetBackdrop() end
function frameMeta:SetBackdropColor(r, g, b, a) self._backdropColor = { r, g, b, a } end
function frameMeta:SetBackdropBorderColor(r, g, b, a) self._backdropBorderColor = { r, g, b, a } end
function frameMeta:SetAlpha(a) self._alpha = a end
function frameMeta:GetAlpha() return self._alpha or 1 end
function frameMeta:SetScale() end
function frameMeta:Raise() end
function frameMeta:Lower() end
function frameMeta:SetID() end
function frameMeta:EnableKeyboard() end
function frameMeta:SetPropagateKeyboardInput() end
function frameMeta:StartMoving() end
function frameMeta:StopMovingOrSizing() end

-- Slider / EditBox 值存储与事件回放（1.5 UI 测试需要）
function frameMeta:SetOrientation() end
function frameMeta:SetMinMaxValues(minV, maxV) self._min, self._max = minV, maxV end
function frameMeta:GetMinMaxValues() return self._min or 0, self._max or 0 end
function frameMeta:SetValueStep(step) self._step = step end
function frameMeta:SetObeyStepOnDrag() end
function frameMeta:SetValue(v)
    self._value = v
    local handler = self._scripts and self._scripts.OnValueChanged
    if handler then
        handler(self, v)
    end
end
function frameMeta:GetValue() return self._value or 0 end
function frameMeta:SetThumbTexture() end
function frameMeta:GetThumbTexture() return makeTexture(self) end
function frameMeta:SetVerticalScroll(v) self._vscroll = v end
function frameMeta:GetVerticalScroll() return self._vscroll or 0 end
function frameMeta:SetScrollChild() end
function frameMeta:SetEnabled(on) self._nativeEnabled = on and true or false end
function frameMeta:IsEnabled() return self._nativeEnabled ~= false end
function frameMeta:SetAutoFocus() end
function frameMeta:SetTextInsets() end
function frameMeta:ClearFocus() end
function frameMeta:SetText(t) self._text = t or "" end
function frameMeta:GetText() return self._text or "" end
function frameMeta:CreateAnimationGroup()
    local ag = { _anims = {} }
    function ag:CreateAnimation()
        local a = {}
        setmetatable(a, { __index = function() return noop end })
        return a
    end
    function ag:Play() end
    function ag:Stop() end
    function ag:SetScript() end
    return ag
end

local function CreateFrame(frameType, name, parent, template)
    local frame = {
        _type = frameType or "Frame",
        _name = name,
        _parent = parent,
        _template = template,
        _scripts = {},
        _events = {},
        _textures = {},
        _fontstrings = {},
        _shown = true,
        _w = 0,
        _h = 0,
    }
    setmetatable(frame, frameMeta)
    if name and type(name) == "string" then
        _G[name] = frame
    end
    table.insert(Mock.frames, frame)
    return frame
end

local function GetTime()
    return Mock.time
end

local function IsInInstance()
    return Mock.inInstance, Mock.instanceType
end

local function UnitAffectingCombat(unit)
    return Mock.inCombat
end

local function PlaySoundFile(path, channel)
    table.insert(Mock.playedSounds, { path = path, channel = channel })
    table.insert(Mock.actions, { type = "PlaySoundFile", path = path, channel = channel })
    return true, 1
end

local function StopMusic()
    table.insert(Mock.actions, { type = "StopMusic" })
end

local function StopSound(handle)
    table.insert(Mock.actions, { type = "StopSound", handle = handle })
end

local function GetCVar(name)
    return Mock.cvars[name]
end

local function SetCVar(name, value)
    Mock.cvars[name] = tostring(value)
    table.insert(Mock.actions, { type = "SetCVar", name = name, value = Mock.cvars[name] })
end

local function WallTime()
    return Mock.wallTime
end

local function CreateVector2D(x, y)
    return { x = x, y = y }
end

local GameTooltip = { _text = nil, _lines = {} }
function GameTooltip:SetOwner() end
function GameTooltip:SetText(text) self._text = text end
function GameTooltip:AddLine(text) table.insert(self._lines, text) end
function GameTooltip:Show() end
function GameTooltip:Hide() self._lines = {} end

local function issecretvalue(value)
    return type(value) == "table" and value.__secret == true
end

local function canaccessvalue(value)
    if issecretvalue(value) then
        return false
    end
    return true
end

local C_Timer = {}
function C_Timer.NewTimer(duration, callback)
    local timer = {
        _duration = duration,
        _callback = callback,
        _cancelled = false,
    }
    function timer:Cancel()
        self._cancelled = true
    end
    function timer:Fire()
        if not self._cancelled and not self._fired and self._callback then
            self._fired = true
            self._callback()
        end
    end
    table.insert(Mock.timers, timer)
    return timer
end

function C_Timer.After(duration, callback)
    return C_Timer.NewTimer(duration, callback)
end

local C_UnitAuras = {}
function C_UnitAuras.GetPlayerAuraBySpellID(spellID)
    return Mock.auras[spellID]
end

local UIErrorsFrame = {
    messages = {},
}
function UIErrorsFrame:AddMessage(msg, r, g, b, a)
    table.insert(self.messages, { msg = msg, r = r, g = g, b = b, a = a })
end

local UIParent = CreateFrame("Frame", "UIParent")
local Minimap = CreateFrame("Minimap", "Minimap", UIParent)
local UISpecialFrames = {}

local function fontStub(name)
    local f = {}
    _G[name] = f
    return f
end

fontStub("GameFontNormal")
fontStub("GameFontNormalLarge")
fontStub("GameFontNormalHuge")
fontStub("GameFontHighlight")
fontStub("GameFontDisableSmall")
fontStub("ChatFontNormal")

local function GetCursorPosition()
    return 0, 0
end

local function InCombatLockdown()
    return Mock.inCombat
end

local C_AddOns = {}
function C_AddOns.GetAddOnMetadata(_, field)
    if field == "Version" then
        return "1.6"
    end
    return nil
end

-- Install into global environment
_G.CreateFrame = CreateFrame
_G.GetTime = GetTime
_G.IsInInstance = IsInInstance
_G.UnitAffectingCombat = UnitAffectingCombat
_G.PlaySoundFile = PlaySoundFile
_G.StopMusic = StopMusic
_G.StopSound = StopSound
_G.GetCVar = GetCVar
_G.SetCVar = SetCVar
_G.CreateVector2D = CreateVector2D
_G.GameTooltip = GameTooltip
_G.issecretvalue = issecretvalue
_G.canaccessvalue = canaccessvalue
_G.C_Timer = C_Timer
_G.C_UnitAuras = C_UnitAuras
_G.UIErrorsFrame = UIErrorsFrame
_G.UIParent = UIParent
_G.Minimap = Minimap
_G.UISpecialFrames = UISpecialFrames
_G.GetCursorPosition = GetCursorPosition
_G.InCombatLockdown = InCombatLockdown
_G.C_AddOns = C_AddOns
_G.SlashCmdList = _G.SlashCmdList or {}
_G.tinsert = table.insert
_G.select = select
_G.print = print
_G.time = WallTime

-- Test helpers
function Mock.reset()
    Mock.time = 1000
    Mock.wallTime = 1754000000
    Mock.inInstance = false
    Mock.instanceType = "none"
    Mock.inCombat = false
    Mock.auras = {}
    Mock.playedSounds = {}
    Mock.actions = {}
    Mock.cvars = { ["Sound_EnableMusic"] = "1" }
    Mock.timers = {}
    UIErrorsFrame.messages = {}
end

function Mock.setTime(t)
    Mock.time = t
end

function Mock.advance(dt)
    Mock.time = Mock.time + (dt or 0)
end

function Mock.setWallTime(t)
    Mock.wallTime = t
end

function Mock.advanceWall(dt)
    Mock.wallTime = Mock.wallTime + (dt or 0)
end

function Mock.setAura(spellID, expirationTime, auraInstanceID)
    Mock.auras[spellID] = {
        expirationTime = expirationTime,
        auraInstanceID = auraInstanceID,
        spellId = spellID,
    }
end

function Mock.clearAura(spellID)
    Mock.auras[spellID] = nil
end

_G.WoWMock = Mock
return Mock
