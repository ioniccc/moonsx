-- 设置窗口（Moonlit Studio）：顶栏页签 + 左 42% 设置 + 右 58% 英雄预览。
-- 四页与业务逻辑不变：素材 / 行为（播放+触发） / 自定义 / 关于。
local UI = moonsx.UI

local optionsFrame
local previewPane

local NAV_ITEMS = {
    { key = "media", label = "素材" },
    { key = "behavior", label = "行为" },
    { key = "custom", label = "自定义" },
    { key = "about", label = "关于" }
}

local function SaveWindowPos(frame)
    if not moonsx.db then
        return
    end
    local point, _, _, x, y = frame:GetPoint(1)
    moonsx.db.windowPos = { point = point or "CENTER", x = x or 0, y = y or 0 }
end

local function RestoreWindowPos(frame)
    local saved = moonsx.db and moonsx.db.windowPos
    frame:ClearAllPoints()
    if saved and saved.point then
        frame:SetPoint(saved.point, UIParent, saved.point, saved.x or 0, saved.y or 0)
    else
        frame:SetPoint("CENTER")
    end
end

function moonsx:InitOptions()
    if optionsFrame then
        return
    end

    -- Moonlit Studio：880×600 · 左 42% / 右 58%（避免左稀右空）
    local WIN_W, WIN_H = 880, 600
    local PAD = 12
    local GAP = 0
    local INNER_W = WIN_W - PAD * 2
    local SETTINGS_W = math.floor(INNER_W * 0.42)
    local PREVIEW_W = INNER_W - SETTINGS_W - GAP
    local PAGE_W = SETTINGS_W - 32

    optionsFrame = UI.CreateWindow("moonsxOptionsFrame", WIN_W, WIN_H, "MOONSX", nil)
    local contentTop = optionsFrame.contentTop

    do
        local v = "1.6"
        if C_AddOns and C_AddOns.GetAddOnMetadata then
            local ok, ver = pcall(C_AddOns.GetAddOnMetadata, "moonsx", "Version")
            if ok and ver and ver ~= "" then
                v = ver
            end
        end
        optionsFrame.versionText:SetText("v" .. v)
        optionsFrame.versionBadge:Show()
    end

    optionsFrame.onMoved = function(self)
        SaveWindowPos(self)
    end
    RestoreWindowPos(optionsFrame)

    -- 左：设置栏（软表面，右侧发丝分割）
    local contentPanel = UI.CreatePanel(optionsFrame)
    contentPanel:SetPoint("TOPLEFT", PAD, contentTop)
    contentPanel:SetPoint("BOTTOMLEFT", PAD, PAD)
    contentPanel:SetWidth(SETTINGS_W)

    local split = optionsFrame:CreateTexture(nil, "ARTWORK")
    split:SetWidth(1)
    split:SetPoint("TOPLEFT", contentPanel, "TOPRIGHT", 0, 0)
    split:SetPoint("BOTTOMLEFT", contentPanel, "BOTTOMRIGHT", 0, 0)
    split:SetColorTexture(UI.C("hairline"))

    -- 右：英雄预览
    previewPane = UI.CreatePreviewPane(optionsFrame)
    previewPane.frame:SetPoint("TOPRIGHT", -PAD, contentTop)
    previewPane.frame:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    previewPane.frame:SetWidth(PREVIEW_W)

    local ctx = {
        contentWidth = PAGE_W,
        preview = previewPane
    }

    local pages = {}
    local pageControls = {}
    local builders = {
        media = UI.Pages.BuildMedia,
        behavior = UI.Pages.BuildBehavior,
        custom = UI.Pages.BuildCustomMedia,
        about = UI.Pages.BuildAbout
    }
    for _, item in ipairs(NAV_ITEMS) do
        local page = CreateFrame("Frame", nil, contentPanel)
        page:SetPoint("TOPLEFT", 0, -6)
        page:SetPoint("BOTTOMRIGHT", 0, 0)
        page:Hide()
        pages[item.key] = page
        pageControls[item.key] = builders[item.key](page, ctx)
    end

    local navButtons = {}
    local activeKey = NAV_ITEMS[1].key

    local function SetActive(key)
        activeKey = key
        for _, item in ipairs(NAV_ITEMS) do
            UI.SetTopTabActive(navButtons[item.key], item.key == key)
            if item.key == key then
                pages[item.key]:Show()
            else
                pages[item.key]:Hide()
            end
        end
        if UI.activeDropdown then
            UI.activeDropdown()
        end
        if pageControls[key] and pageControls[key].Refresh then
            pageControls[key].Refresh()
        end
    end

    -- 顶栏页签（挂在窗口 header.tabAnchor）
    local tabX = 0
    local tabAnchor = optionsFrame.tabAnchor
    for _, item in ipairs(NAV_ITEMS) do
        local tab = UI.CreateTopTab(optionsFrame.header, item.label)
        tab:SetPoint("LEFT", tabAnchor, "LEFT", tabX, 0)
        tab:SetScript("OnClick", function()
            SetActive(item.key)
        end)
        navButtons[item.key] = tab
        tabX = tabX + 72 -- 与 TopTab 宽度一致，消除 2px 叠边
    end

    SetActive(activeKey)
    local okPrev, errPrev = pcall(previewPane.Refresh)
    if not okPrev then
        self:Notify("预览初始化失败：" .. tostring(errPrev), true)
    end

    self.RefreshMediaUI = function()
        previewPane.Refresh()
        if pageControls.media then
            pageControls.media.Refresh()
        end
        if pageControls.custom then
            pageControls.custom.Refresh()
        end
    end

    optionsFrame:SetScript("OnShow", function()
        RestoreWindowPos(optionsFrame)
        previewPane.Refresh()
        -- 只刷当前页；隐藏页在 SetActive 切页时自会 Refresh
        local controls = pageControls[activeKey]
        if controls and controls.Refresh then
            controls.Refresh()
        end
        if moonsx.UpdatePlaybackButton then
            moonsx.UpdatePlaybackButton()
        end
    end)

    optionsFrame:SetScript("OnHide", function()
        if UI.activeDropdown then
            UI.activeDropdown()
        end
        if moonsx.session and moonsx.session.origin == "user" then
            moonsx:StopTrigger()
        end
    end)

    self.optionsFrame = optionsFrame
    self.previewPane = previewPane
    self._pageControls = pageControls
end

function moonsx:OpenOptions()
    if not optionsFrame then
        if self.InitOptions then
            local ok, err = pcall(function()
                self:InitOptions()
            end)
            if not ok then
                self:Notify("设置界面初始化失败：" .. tostring(err), true)
                return
            end
        end
    end
    if not optionsFrame then
        self:Notify("设置界面未初始化，请 /reload 后查看聊天框报错", true)
        return
    end
    if optionsFrame:IsShown() then
        optionsFrame:Hide()
    else
        optionsFrame:Show()
    end
end
