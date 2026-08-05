local TEX = moonsx.MEDIA_TEXTURE
local BGM = moonsx.MEDIA_MUSIC

moonsx.textures = {
    -- 完整精灵；帧内已烘焙圆形透明，无黑角（不旋转）
    ["pedro"] = {
        path = TEX .. "pedro.tga",
        displayName = "Pedro",
        sound = "pedro",
        atlasWidth = 4096,
        atlasHeight = 4096,
        frameWidth = 341,
        frameHeight = 341,
        columns = 12,
        totalFrames = 138,
        fps = 24
    },
    ["sailormoon"] = {
        path = TEX .. "sailormoon.tga",
        displayName = "Sailor Moon",
        sound = "sailormoon",
        -- 内容区 1536x3072，文件已填充至 2 的幂以便 WoW 加载
        atlasWidth = 2048,
        atlasHeight = 4096,
        frameWidth = 192,
        frameHeight = 192,
        columns = 8,
        totalFrames = 121,
        fps = 24
    },
    ["supermarket"] = {
        path = TEX .. "supermarket.tga",
        displayName = "在超市后门邂逅的两人",
        sound = "nightdance",
        -- 单帧 448，9 列；图集 4096x1024（2 的幂，且不超过常见纹理上限）
        atlasWidth = 4096,
        atlasHeight = 1024,
        frameWidth = 448,
        frameHeight = 448,
        columns = 9,
        totalFrames = 18,
        fps = 0.5,
        circular = true,
        spin = true,
        spinPeriod = 12
    },
    -- Bloodlust Edition：圆形完整精灵（去片头 2s；与 wukong.ogg 约 40s 对齐）
    ["wukong"] = {
        path = TEX .. "wukong.tga",
        displayName = "黑神话·悟空",
        sound = "wukong",
        atlasWidth = 4096,
        atlasHeight = 4096,
        frameWidth = 256,
        frameHeight = 256,
        columns = 16,
        totalFrames = 256,
        fps = 6.4,
        duration = 40,
        circular = true
    }
}

moonsx.sounds = {
    ["pedro"] = {
        path = BGM .. "pedro.ogg",
        displayName = "Pedro"
    },
    ["sailormoon"] = {
        path = BGM .. "sailormoon.ogg",
        displayName = "Sailor Moon"
    },
    ["nightdance"] = {
        path = BGM .. "nightdance.ogg",
        displayName = "NIGHT DANCER (imase)"
    },
    ["wukong"] = {
        path = BGM .. "wukong.ogg",
        displayName = "黑神话·悟空"
    }
}
