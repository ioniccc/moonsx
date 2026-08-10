-- 关于页：版本 / 使用 / 素材出处 / 版权。精简排版，无占位。
local UI = moonsx.UI
UI.Pages = UI.Pages or {}

local function AddonVersion()
    if C_AddOns and C_AddOns.GetAddOnMetadata then
        local ok, v = pcall(C_AddOns.GetAddOnMetadata, "moonsx", "Version")
        if ok and v and v ~= "" then
            return v
        end
    end
    return "1.6"
end

function UI.Pages.BuildAbout(page, ctx)
    local W = ctx.contentWidth
    local box = UI.VBox(page, { x = 16, y = -4, gap = 5 })

    local version = UI.CreateText(page, "版本 " .. AddonVersion() .. " · Midnight（12.x）", "small", "muted")
    version:SetJustifyH("LEFT")
    box:Add(version, 16)

    box:Gap(6)
    box:Add(UI.CreateSectionTitle(page, "使用", { width = W }), 20)

    local usage = UI.CreateText(page,
        "· /moonsx 或 /msx 打开设置\n· 检测到嗜血类 debuff 时自动播放\n· 右侧预览静态展示首帧；「试播」完整播放，「停止」同时停画停声",
        "small", "text")
    usage:SetWidth(W - 4)
    usage:SetJustifyH("LEFT")
    box:Add(usage, 54)

    box:Gap(6)
    box:Add(UI.CreateSectionTitle(page, "内置素材", { width = W }), 20)

    local credits = UI.CreateText(page,
        "· 佐佐木和山田小姐（配音）\n· Pedro · Sailor Moon · 黑神话·悟空\n· NIGHT DANCER（imase）可选手动配对",
        "small", "text")
    credits:SetWidth(W - 4)
    credits:SetJustifyH("LEFT")
    box:Add(credits, 40)

    box:Gap(8)
    box:Add(UI.CreateSectionTitle(page, "版权", { width = W }), 20)

    local copyright = UI.CreateText(page,
        "内置动画与音乐的著作权归原作者及权利人所有。本插件仅供个人娱乐与非商业展示，不主张版权；权利人可联系移除。",
        "small", "muted")
    copyright:SetWidth(W - 4)
    copyright:SetJustifyH("LEFT")
    box:Add(copyright, 48)

    return {
        Refresh = function()
        end
    }
end
