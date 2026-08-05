--[[
  Minimal WoW API stubs for offline moonsx development.
  Loaded only by dev/load_addon.lua / run_tests.lua — never by the .toc.
]]

local Mock = {
    time = 1000,
    inInstance = false,
    instanceType = "none",
    inCombat = false,
    auras = {}, -- [spellID] = { expirationTime=, auraInstanceID= }
    playedSounds = {},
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
    function tex:SetAllPoints() end
    function tex:SetHorizTile() end
    function tex:SetVertTile() end
    function tex:SetColorTexture() end
    function tex:SetVertexColor() end
    function tex:SetAlpha() end
    function tex:SetDrawLayer() end
    function tex:Show() end
    function tex:Hide() end
    function tex:GetWidth() return self._w end
    function tex:GetHeight() return self._h end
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
    function fs:SetTextColor() end
    function fs:SetJustifyH() end
    function fs:SetJustifyV() end
    function fs:SetWidth() end
    function fs:SetHeight() end
    function fs:SetPoint() end
    function fs:SetAllPoints() end
    function fs:Show() end
    function fs:Hide() end
    function fs:SetWordWrap() end
    return fs
end

local frameMeta = {}
frameMeta.__index = function(self, key)
    if frameMeta[key] then
        return frameMeta[key]
    end
    -- Unknown frame methods: no-op that returns self for chaining-ish APIs
    local fn = function(obj, ...)
        return obj
    end
    self[key] = fn
    return fn
end

function frameMeta:SetScript(handler, fn)
    self._scripts[handler] = fn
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

function frameMeta:SetPoint() end
function frameMeta:ClearAllPoints() end
function frameMeta:SetAllPoints() end
function frameMeta:SetSize(w, h) self._w, self._h = w, h end
function frameMeta:SetWidth(w) self._w = w end
function frameMeta:SetHeight(h) self._h = h end
function frameMeta:GetWidth() return self._w or 0 end
function frameMeta:GetHeight() return self._h or 0 end
function frameMeta:Show() self._shown = true end
function frameMeta:Hide() self._shown = false end
function frameMeta:IsShown() return self._shown end
function frameMeta:EnableMouse() end
function frameMeta:SetMovable() end
function frameMeta:RegisterForDrag() end
function frameMeta:SetClampedToScreen() end
function frameMeta:SetFrameStrata() end
function frameMeta:SetFrameLevel() end
function frameMeta:SetBackdrop() end
function frameMeta:SetBackdropColor() end
function frameMeta:SetBackdropBorderColor() end
function frameMeta:SetAlpha() end
function frameMeta:SetScale() end
function frameMeta:Raise() end
function frameMeta:Lower() end
function frameMeta:SetID() end
function frameMeta:EnableKeyboard() end
function frameMeta:SetPropagateKeyboardInput() end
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
    return true, 1
end

local function StopMusic() end
local function StopSound(handle) end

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
        if not self._cancelled and self._callback then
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

-- Install into global environment
_G.CreateFrame = CreateFrame
_G.GetTime = GetTime
_G.IsInInstance = IsInInstance
_G.UnitAffectingCombat = UnitAffectingCombat
_G.PlaySoundFile = PlaySoundFile
_G.StopMusic = StopMusic
_G.StopSound = StopSound
_G.issecretvalue = issecretvalue
_G.canaccessvalue = canaccessvalue
_G.C_Timer = C_Timer
_G.C_UnitAuras = C_UnitAuras
_G.UIErrorsFrame = UIErrorsFrame
_G.UIParent = UIParent
_G.Minimap = Minimap
_G.UISpecialFrames = UISpecialFrames
_G.GetCursorPosition = GetCursorPosition
_G.SlashCmdList = _G.SlashCmdList or {}
_G.tinsert = table.insert
_G.select = select
_G.print = print
_G.time = os.time

-- Test helpers
function Mock.reset()
    Mock.time = 1000
    Mock.inInstance = false
    Mock.instanceType = "none"
    Mock.inCombat = false
    Mock.auras = {}
    Mock.playedSounds = {}
    Mock.timers = {}
    UIErrorsFrame.messages = {}
end

function Mock.setTime(t)
    Mock.time = t
end

function Mock.advance(dt)
    Mock.time = Mock.time + (dt or 0)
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
