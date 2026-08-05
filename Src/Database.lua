local DEFAULT_TEXTURE_KEY = "supermarket"
local DEFAULT_SOUND_KEY = "nightdance"

local defaults = {
    selectedTexture = DEFAULT_TEXTURE_KEY,
    selectedSound = DEFAULT_SOUND_KEY,
    selectedChannel = "Master",
    randomize = false,
    randomMix = false,
    pos = {
        x = 0,
        y = 0
    },
    minimap = {
        angle = 45
    },
    moveMode = false,
    displaySize = 256,
    keepAspect = true,
    stopGameMusic = false,
    trigger = {
        duration = 40,
        cooldown = 0,
        onlyInInstance = false,
        onlyInCombat = false,
        enableAnimation = true,
        enableSound = true
    },
    customTextures = {},
    customSounds = {}
}

local function ApplyDefaults(target, defaultsTable)
    for key, value in pairs(defaultsTable) do
        if target[key] == nil then
            if type(value) == "table" then
                target[key] = {}
                ApplyDefaults(target[key], value)
            else
                target[key] = value
            end
        elseif type(value) == "table" and type(target[key]) == "table" then
            ApplyDefaults(target[key], value)
        end
    end
end

function moonsx:GetFirstBuiltInTextureKey()
    for key in pairs(self.textures) do
        if self.builtInTextureKeys and self.builtInTextureKeys[key] then
            return key
        end
    end
    return DEFAULT_TEXTURE_KEY
end

function moonsx:GetFirstBuiltInSoundKey()
    for key in pairs(self.sounds) do
        if self.builtInSoundKeys and self.builtInSoundKeys[key] then
            return key
        end
    end
    return DEFAULT_SOUND_KEY
end

function moonsx:GetDefaultTextureKey()
    if self.textures[DEFAULT_TEXTURE_KEY] then
        return DEFAULT_TEXTURE_KEY
    end
    return self:GetFirstBuiltInTextureKey()
end

function moonsx:GetDefaultSoundKey()
    if self.sounds[DEFAULT_SOUND_KEY] then
        return DEFAULT_SOUND_KEY
    end
    return self:GetFirstBuiltInSoundKey()
end

function moonsx:EnsureSelectedMedia()
    if not self.db then
        return
    end
    if not self.textures[self.db.selectedTexture] then
        self.db.selectedTexture = self:GetDefaultTextureKey()
    end
    if not self.sounds[self.db.selectedSound] then
        self.db.selectedSound = self:GetDefaultSoundKey()
    end
end

function moonsx:InitDb()
    moonsxDB = moonsxDB or {}
    ApplyDefaults(moonsxDB, defaults)
    self.db = moonsxDB
    if self.db.minimap then
        self.db.minimap.hide = nil
    end
    self.builtInTextureKeys = {}
    for key in pairs(self.textures) do
        self.builtInTextureKeys[key] = true
    end
    self.builtInSoundKeys = {}
    for key in pairs(self.sounds) do
        self.builtInSoundKeys[key] = true
    end
    self:MergeCustomMedia()
    self:EnsureSelectedMedia()
end
