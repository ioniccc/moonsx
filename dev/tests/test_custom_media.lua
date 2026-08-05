--[[ CustomMedia parse / validate ]]
local T = Test
local n = 0

local function ok()
    n = n + 1
end

-- Valid sailormoon-style params (121 frames fits 8x16)
local v, err = moonsx:ValidateAtlasParams(1536, 3072, 192, 192, 8, 121, 24)
T.assert_not_nil(v, err)
T.assert_eq(v.columns, 8)
T.assert_eq(v.totalFrames, 121)
ok()

-- Reject totalFrames beyond grid
local bad, badErr = moonsx:ValidateAtlasParams(1536, 3072, 192, 192, 8, 129, 20)
T.assert_true(bad == nil, "expected reject f129")
T.assert_true(type(badErr) == "string")
ok()

-- Filename encoding: columns from W/w, clamp frames to grid capacity
local parsed, perr = moonsx:ParseAtlasFilename("Sailor Moon.x16y8f129w192h192W1536H3072.tga")
T.assert_not_nil(parsed, perr)
T.assert_eq(parsed.displayName, "Sailor Moon")
T.assert_eq(parsed.atlasWidth, 1536)
T.assert_eq(parsed.atlasHeight, 3072)
T.assert_eq(parsed.frameWidth, 192)
T.assert_eq(parsed.frameHeight, 192)
T.assert_eq(parsed.columns, 8)
T.assert_true(parsed.totalFrames <= 128, "clamped to grid")
T.assert_true(parsed.totalFrames >= 1)
ok()

local p2, e2 = moonsx:ParseAtlasFilename("badname.tga")
T.assert_true(p2 == nil)
T.assert_true(type(e2) == "string")
ok()

return n
