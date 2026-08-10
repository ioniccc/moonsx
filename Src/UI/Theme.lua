-- 取色板：月紫月光。单主题，控件创建时经 UI.C() 取色。
-- WoW 约束（相对网页预览）：
--   · Backdrop 无真实圆角/模糊；WHITE8X8 + edgeSize1 是硬边
--   · 极低 alpha（<0.15）在 UI Scale≠1 时常不可见 → 描边/分割线保持可读
--   · 无 CSS box-shadow；矩形“外扩光”只会糊成脏边，勿当柔光用
--   · 字体用 FontObject，勿随意 SetFont 自定义路径（12.0 校验更严）
moonsx.UI = moonsx.UI or {}
local UI = moonsx.UI

local PALETTE = {
    bg = { 0.051, 0.063, 0.086, 0.97 }, -- #0D1016
    panel = { 0.086, 0.106, 0.133, 0.96 }, -- #161B22
    panelInner = { 0.118, 0.145, 0.188, 0.92 }, -- #1E2530
    border = { 0.659, 0.580, 0.824, 0.40 }, -- 可读描边（非网页级隐线）
    borderStrong = { 0.659, 0.580, 0.824, 0.75 },
    accent = { 0.655, 0.545, 0.980, 1 }, -- #A78BFA
    accentFill = { 0.420, 0.330, 0.720, 0.96 },
    accentHover = { 0.655, 0.545, 0.980, 0.42 },
    button = { 0.118, 0.145, 0.188, 0.96 },
    buttonIdleBorder = { 0.788, 0.816, 0.863, 0.35 },
    text = { 0.910, 0.918, 0.941, 1 }, -- #E8EAF0
    muted = { 0.545, 0.576, 0.655, 1 }, -- #8B93A7
    title = { 0.953, 0.941, 1.000, 1 }, -- #F3F0FF
    silver = { 0.788, 0.816, 0.863, 1 }, -- #C8D0DC
    hairline = { 0.655, 0.545, 0.980, 0.35 },
    ok = { 0.357, 0.659, 0.541, 1 },
    warn = { 0.788, 0.651, 0.420, 1 },
    err = { 0.722, 0.361, 0.416, 1 }
}

function UI.C(token, alpha)
    local c = PALETTE[token] or { 1, 1, 1, 1 }
    return c[1], c[2], c[3], alpha or c[4] or 1
end
