local TEX = moonsx.MEDIA_TEXTURE
local BGM = moonsx.MEDIA_MUSIC

--[[
播放规则（动画仅两套；新增素材只选其一复用，禁止另开第三套逻辑）

音乐统一：只播一遍，不循环补齐（与动画规则无关）。

1) playback = "loop"  —— 短循环精灵
   代表：pedro、sailormoon
   - 时长 = 触发器「播放时长」（默认 40s）；素材不写 duration
   - 图集按 fps 循环推进，直到会话结束

2) playback = "fixed" —— 固定片
   代表：supermarket（佐佐木）、wukong（黑神话）
   - 时长 = texture.duration（固定，不受触发器滑块影响）
   - 图集按 fps 推进；圆形烘焙用 circular = true

缺省 playback 按 "loop" 处理（自定义素材兼容）。
]]

moonsx.textures = {
    ["pedro"] = {
        path = TEX .. "pedro.tga",
        displayName = "Pedro",
        sound = "pedro",
        playback = "loop",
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
        playback = "loop",
        -- 内容区 1536x3072，文件已填充至 2 的幂以便 WoW 加载
        atlasWidth = 2048,
        atlasHeight = 4096,
        frameWidth = 192,
        frameHeight = 192,
        columns = 8,
        totalFrames = 121,
        fps = 20
    },
    -- B 站 BV16f7163EHm 截编 40s：4096² 图集 16 列，圆形烘焙
    ["supermarket"] = {
        path = TEX .. "supermarket.tga",
        displayName = "佐佐木和山田小姐",
        sound = "supermarket",
        playback = "fixed",
        atlasWidth = 4096,
        atlasHeight = 4096,
        frameWidth = 256,
        frameHeight = 256,
        columns = 16,
        totalFrames = 256,
        fps = 6.4,
        duration = 40,
        circular = true
    },
    -- Bloodlust Edition：圆形完整精灵（去片头 2s；与 wukong.ogg 约 40s 对齐）
    ["wukong"] = {
        path = TEX .. "wukong.tga",
        displayName = "黑神话·悟空",
        sound = "wukong",
        playback = "fixed",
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

-- duration 为实测秒长（ffmpeg 解码全长）；音乐一律只播一遍
moonsx.sounds = {
    ["pedro"] = {
        path = BGM .. "pedro.ogg",
        displayName = "Pedro",
        duration = 40.24
    },
    ["sailormoon"] = {
        path = BGM .. "sailormoon.ogg",
        displayName = "Sailor Moon",
        duration = 38.42
    },
    ["nightdance"] = {
        path = BGM .. "nightdance.ogg",
        displayName = "NIGHT DANCER (imase)",
        duration = 38.93 -- 原长+3s 淡出
    },
    ["supermarket"] = {
        path = BGM .. "supermarket.ogg",
        displayName = "佐佐木和山田小姐（配音）",
        duration = 40.0
    },
    ["wukong"] = {
        path = BGM .. "wukong.ogg",
        displayName = "黑神话·悟空",
        duration = 40
    }
}
