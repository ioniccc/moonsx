std = "lua51"
codes = true
max_line_length = false

-- Only lint addon sources; exclude offline tooling.
include_files = {
    "Src",
}

exclude_files = {
    "dev",
    "tools",
    "preview",
}

-- Colon-method `self` often unused; SetScript handlers commonly shadow outer self.
ignore = {
    "212", -- unused argument
    "432", -- shadowing upvalue argument
    "512", -- loop is executed at most once (intentional early-return scans)
}

globals = {
    "moonsx",
    "moonsxDB",
    "SLASH_MOONSX1",
    "SlashCmdList",
}

read_globals = {
    -- Core / time
    "GetTime",
    "CreateFrame",
    "print",
    "select",
    "time",
    "tinsert",
    "hooksecurefunc",

    -- Namespaces
    "C_Timer",
    "C_UnitAuras",

    -- Midnight secret values
    "issecretvalue",
    "canaccessvalue",

    -- Unit / instance
    "IsInInstance",
    "UnitAffectingCombat",

    -- Audio
    "PlaySoundFile",
    "StopMusic",
    "StopSound",

    -- Frames / fonts
    "UIParent",
    "UIErrorsFrame",
    "Minimap",
    "UISpecialFrames",
    "GameFontNormal",
    "GameFontNormalLarge",
    "GameFontNormalHuge",
    "GameFontHighlight",
    "GameFontDisableSmall",
    "ChatFontNormal",
    "GetCursorPosition",

    -- Template name (string arg to CreateFrame)
    "BackdropTemplate",
}
