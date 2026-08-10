--[[ Db defaults and EnsureSelectedMedia ]]
local T = Test
local n = 0

local function ok()
    n = n + 1
end

moonsxDB = {}
moonsx:InitDb()

T.assert_eq(moonsx.db.selectedTexture, "supermarket")
T.assert_eq(moonsx.db.selectedSound, "supermarket")
T.assert_eq(moonsx:GetDefaultTextureKey(), "supermarket")
T.assert_eq(moonsx:GetDefaultSoundKey(), "supermarket")
T.assert_true(moonsx.builtInTextureKeys.sailormoon == true)
T.assert_true(moonsx.builtInSoundKeys.pedro == true)
ok()

-- Invalid selection falls back
moonsx.db.selectedTexture = "missing_tex"
moonsx.db.selectedSound = "missing_snd"
moonsx:EnsureSelectedMedia()
T.assert_eq(moonsx.db.selectedTexture, "supermarket")
T.assert_eq(moonsx.db.selectedSound, "supermarket")
ok()

-- Custom texture merge then ensure keeps valid custom
moonsx.db.customTextures["demo"] = {
    path = moonsx.MEDIA_TEXTURE .. "demo.tga",
    displayName = "Demo",
    atlasWidth = 512,
    atlasHeight = 512,
    frameWidth = 256,
    frameHeight = 256,
    columns = 2,
    totalFrames = 4,
    fps = 10,
}
moonsx:MergeCustomMedia()
T.assert_not_nil(moonsx.textures.demo)
moonsx.db.selectedTexture = "demo"
moonsx:EnsureSelectedMedia()
T.assert_eq(moonsx.db.selectedTexture, "demo")
ok()

return n
