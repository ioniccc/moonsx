moonsx.UI = moonsx.UI or {}
local UI = moonsx.UI

UI.activeDropdown = nil

-- 月夜银青主题（舞台/分页共用）
UI.Theme = {
    bg = {0.043, 0.055, 0.075, 0.96},
    panel = {0.070, 0.088, 0.112, 0.94},
    panelInner = {0.030, 0.040, 0.055, 0.88},
    border = {0.40, 0.66, 0.86, 0.36},
    borderStrong = {0.55, 0.82, 1.00, 0.90},
    accent = {0.43, 0.77, 0.94},
    accentFill = {0.18, 0.43, 0.63, 0.92},
    accentHover = {0.26, 0.50, 0.70, 0.55},
    button = {0.070, 0.090, 0.120, 0.96},
    buttonIdleBorder = {0.36, 0.56, 0.76, 0.42},
    text = {0.93, 0.96, 0.99},
    muted = {0.58, 0.68, 0.80},
    title = {0.62, 0.86, 1.00},
    hairline = {0.42, 0.68, 0.88, 0.20}
}

local T = UI.Theme

local function Unpack(c, a)
    return c[1], c[2], c[3], a or c[4] or 1
end

function UI.CreateText(parent, text, size)
    local font = parent:CreateFontString(nil, "OVERLAY")
    if size == "large" then
        font:SetFontObject(GameFontNormalHuge)
    elseif size == "medium" then
        font:SetFontObject(GameFontNormalLarge)
    else
        font:SetFontObject(GameFontHighlight)
    end
    font:SetText(text)
    font:SetTextColor(Unpack(T.text))
    return font
end

function UI.CreateHairline(parent, yOffset)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(Unpack(T.hairline))
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset or -1)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -16, yOffset or -1)
    return line
end

function UI.BindToggleButton(button, getActive, setActive, labelOn, labelOff, onChange)
    local function Refresh()
        local active = getActive() and true or false
        button.label:SetText(active and labelOn or labelOff)
        UI.SetButtonActive(button, active)
    end

    button:SetScript("OnClick", function()
        setActive(not getActive())
        Refresh()
        if onChange then
            onChange()
        end
    end)

    Refresh()
    return Refresh
end

function UI.CreateWindow(name, width, height, titleText, subtitleText)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function()
        frame:StartMoving()
    end)
    frame:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
    end)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })
    frame:SetBackdropColor(Unpack(T.bg))
    frame:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], 0.65)
    frame:Hide()

    tinsert(UISpecialFrames, name)

    local topAccent = frame:CreateTexture(nil, "ARTWORK")
    topAccent:SetColorTexture(T.accent[1], T.accent[2], T.accent[3], 0.95)
    topAccent:SetHeight(2)
    topAccent:SetPoint("TOPLEFT", 0, 0)
    topAccent:SetPoint("TOPRIGHT", 0, 0)

    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", 0, -2)
    header:SetPoint("TOPRIGHT", 0, -2)
    header:SetHeight(subtitleText and 70 or 56)

    local headerWash = header:CreateTexture(nil, "BACKGROUND")
    headerWash:SetColorTexture(T.accent[1], T.accent[2], T.accent[3], 0.07)
    headerWash:SetAllPoints()

    local brandMark = header:CreateTexture(nil, "ARTWORK")
    brandMark:SetColorTexture(T.accent[1], T.accent[2], T.accent[3], 0.9)
    brandMark:SetSize(8, 8)
    brandMark:SetPoint("TOPLEFT", 24, -22)

    local title = UI.CreateText(header, titleText or "", "large")
    title:SetPoint("LEFT", brandMark, "RIGHT", 10, 1)
    title:SetTextColor(Unpack(T.title))
    -- Brand-forward: keep title visually dominant
    if title.SetFontObject then
        title:SetFontObject(GameFontNormalHuge)
    end

    local subtitle
    if subtitleText then
        subtitle = UI.CreateText(header, subtitleText, "small")
        subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
        subtitle:SetTextColor(Unpack(T.muted))
    end

    -- 用 ASCII "X"：WoW 默认字体常缺 ✕ 等 Unicode 叉号字形
    local closeButton = UI.CreateButton(header, "X", 32, 32)
    closeButton:SetPoint("TOPRIGHT", -16, -16)
    if closeButton.label then
        if closeButton.label.SetFontObject then
            closeButton.label:SetFontObject(GameFontNormalLarge)
        end
        closeButton.label:SetTextColor(Unpack(T.title))
    end
    closeButton:SetScript("OnEnter", function(self)
        self:SetBackdropColor(Unpack(T.accentHover))
        self:SetBackdropBorderColor(Unpack(T.borderStrong))
        if self.label then
            self.label:SetTextColor(1, 1, 1)
        end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("关闭")
        GameTooltip:Show()
    end)
    closeButton:SetScript("OnLeave", function(self)
        UI.SetButtonActive(self, false)
        if self.label then
            self.label:SetTextColor(Unpack(T.title))
        end
        GameTooltip:Hide()
    end)
    closeButton:SetScript("OnClick", function()
        if UI.activeDropdown then
            UI.activeDropdown()
        end
        GameTooltip:Hide()
        frame:Hide()
    end)

    local headerBottom = subtitleText and -74 or -60
    UI.CreateHairline(frame, headerBottom)

    frame.header = header
    frame.title = title
    frame.subtitle = subtitle
    frame.closeButton = closeButton
    frame.contentTop = headerBottom - 12
    return frame
end

function UI.CreateDivider(parent, width)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(Unpack(T.hairline))
    line:SetSize(width or 200, 1)
    return line
end

function UI.CreateSwitch(parent, getActive, setActive, onChange)
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetSize(42, 22)
    sw:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })

    local knob = sw:CreateTexture(nil, "OVERLAY")
    knob:SetSize(16, 16)
    knob:SetColorTexture(1, 1, 1, 0.95)

    local function Refresh()
        local active = getActive() and true or false
        sw.isActive = active
        if active then
            sw:SetBackdropColor(Unpack(T.accentFill))
            sw:SetBackdropBorderColor(Unpack(T.borderStrong))
            knob:ClearAllPoints()
            knob:SetPoint("RIGHT", -3, 0)
        else
            sw:SetBackdropColor(Unpack(T.button))
            sw:SetBackdropBorderColor(Unpack(T.buttonIdleBorder))
            knob:ClearAllPoints()
            knob:SetPoint("LEFT", 3, 0)
        end
    end

    sw:SetScript("OnClick", function()
        setActive(not getActive())
        Refresh()
        if onChange then
            onChange()
        end
    end)

    sw:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(Unpack(T.borderStrong))
    end)

    sw:SetScript("OnLeave", function()
        Refresh()
    end)

    sw.Refresh = Refresh
    Refresh()
    return sw
end

function UI.CreateToggleRow(parent, labelText, width, getActive, setActive, onChange)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 30)

    local label = UI.CreateText(row, labelText, "small")
    label:SetPoint("LEFT", 2, 0)
    label:SetTextColor(Unpack(T.text))

    local sw = UI.CreateSwitch(row, getActive, setActive, onChange)
    sw:SetPoint("RIGHT", -2, 0)

    row.label = label
    row.switch = sw
    row.Refresh = sw.Refresh
    return row
end

function UI.CreateAccentBar(parent, width, height)
    local bar = parent:CreateTexture(nil, "ARTWORK")
    bar:SetColorTexture(Unpack(T.accent, 0.95))
    bar:SetSize(width or 3, height or 18)
    return bar
end

function UI.CreateSectionTitle(parent, text)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(200, 22)

    local bar = UI.CreateAccentBar(wrap, 3, 16)
    bar:SetPoint("LEFT", 0, 0)

    local title = UI.CreateText(wrap, text, "medium")
    title:SetPoint("LEFT", bar, "RIGHT", 8, 0)
    title:SetTextColor(Unpack(T.text))

    wrap.title = title
    return wrap
end

-- tabs: { { key=, label= }, ... } ; onSelect(key)
function UI.CreateTabBar(parent, tabs, onSelect)
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(34)
    bar.buttons = {}
    bar.activeKey = tabs[1] and tabs[1].key

    local function Paint(btn, active)
        if active then
            btn:SetBackdropColor(T.accentFill[1], T.accentFill[2], T.accentFill[3], 0.55)
            btn:SetBackdropBorderColor(Unpack(T.borderStrong))
            btn.label:SetTextColor(Unpack(T.text))
        else
            btn:SetBackdropColor(0, 0, 0, 0)
            btn:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], 0.35)
            btn.label:SetTextColor(Unpack(T.muted))
        end
    end

    function bar:SetActive(key)
        self.activeKey = key
        for _, btn in ipairs(self.buttons) do
            Paint(btn, btn.tabKey == key)
        end
        if onSelect then
            onSelect(key)
        end
    end

    local x = 0
    for _, tab in ipairs(tabs) do
        local btn = CreateFrame("Button", nil, bar, "BackdropTemplate")
        btn:SetSize(88, 32)
        btn:SetPoint("LEFT", x, 0)
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1
        })
        btn.tabKey = tab.key
        local label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("CENTER")
        label:SetText(tab.label)
        btn.label = label
        btn:SetScript("OnClick", function()
            bar:SetActive(tab.key)
        end)
        btn:SetScript("OnEnter", function(self)
            if self.tabKey ~= bar.activeKey then
                self:SetBackdropBorderColor(Unpack(T.borderStrong))
            end
        end)
        btn:SetScript("OnLeave", function(self)
            Paint(self, self.tabKey == bar.activeKey)
        end)
        table.insert(bar.buttons, btn)
        Paint(btn, tab.key == bar.activeKey)
        x = x + 94
    end

    bar:SetWidth(math.max(x, 1))
    return bar
end

function UI.CreatePanel(parent)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })
    panel:SetBackdropColor(Unpack(T.panel))
    panel:SetBackdropBorderColor(Unpack(T.border))

    local topGlow = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
    topGlow:SetColorTexture(T.accent[1], T.accent[2], T.accent[3], 0.06)
    topGlow:SetPoint("TOPLEFT", 1, -1)
    topGlow:SetPoint("TOPRIGHT", -1, -1)
    topGlow:SetHeight(48)

    local leftEdge = panel:CreateTexture(nil, "ARTWORK")
    leftEdge:SetColorTexture(Unpack(T.accent, 0.55))
    leftEdge:SetWidth(2)
    leftEdge:SetPoint("TOPLEFT", 0, 0)
    leftEdge:SetPoint("BOTTOMLEFT", 0, 0)

    return panel
end

function UI.SetButtonActive(button, active)
    button.isActive = active and true or false
    if button.isActive then
        button:SetBackdropColor(Unpack(T.accentFill))
        button:SetBackdropBorderColor(Unpack(T.borderStrong))
        if button.label then
            button.label:SetTextColor(1, 1, 1)
        end
    else
        button:SetBackdropColor(Unpack(T.button))
        button:SetBackdropBorderColor(Unpack(T.buttonIdleBorder))
        if button.label then
            button.label:SetTextColor(Unpack(T.text))
        end
    end
end

function UI.CreateButton(parent, text, width, height)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")

    button:SetSize(width or 120, height or 32)
    button:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })
    button.isActive = false
    UI.SetButtonActive(button, false)

    local label = button:CreateFontString(nil, "OVERLAY")
    label:SetFontObject(GameFontHighlight)
    label:SetPoint("CENTER")
    label:SetText(text)
    label:SetTextColor(Unpack(T.text))
    button.label = label

    button:SetScript("OnEnter", function(self)
        if self.isPrimary then
            self:SetBackdropColor(T.accent[1], T.accent[2], T.accent[3], 0.85)
        else
            self:SetBackdropColor(Unpack(T.accentHover))
        end
        self:SetBackdropBorderColor(Unpack(T.borderStrong))
    end)

    button:SetScript("OnLeave", function(self)
        if self.isPrimary then
            self:SetBackdropColor(Unpack(T.accentFill))
            self:SetBackdropBorderColor(Unpack(T.borderStrong))
        else
            UI.SetButtonActive(self, self.isActive)
        end
    end)

    button:SetScript("OnMouseDown", function(self)
        self:SetBackdropColor(T.accent[1] * 0.7, T.accent[2] * 0.7, T.accent[3] * 0.7, 0.9)
    end)

    button:SetScript("OnMouseUp", function(self)
        if self:IsMouseOver() then
            if self.isPrimary then
                self:SetBackdropColor(T.accent[1], T.accent[2], T.accent[3], 0.85)
            else
                self:SetBackdropColor(Unpack(T.accentHover))
            end
        else
            if self.isPrimary then
                self:SetBackdropColor(Unpack(T.accentFill))
            else
                UI.SetButtonActive(self, self.isActive)
            end
        end
    end)
    return button
end

function UI.StylePrimaryButton(button)
    button.isPrimary = true
    button:SetBackdropColor(Unpack(T.accentFill))
    button:SetBackdropBorderColor(Unpack(T.borderStrong))
    if button.label then
        button.label:SetTextColor(1, 1, 1)
    end
end

function UI.CreateEditBox(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width, height or 28)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal)
    box:SetTextInsets(8, 8, 0, 0)
    box:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })
    box:SetBackdropColor(Unpack(T.button))
    box:SetBackdropBorderColor(Unpack(T.buttonIdleBorder))
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(Unpack(T.borderStrong))
    end)
    box:SetScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(Unpack(T.buttonIdleBorder))
    end)
    return box
end

function UI.CreateLabeledEdit(parent, labelText, width)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(width, 48)
    local label = UI.CreateText(wrap, labelText, "small")
    label:SetPoint("TOPLEFT", 0, 0)
    label:SetTextColor(Unpack(T.muted))
    local box = UI.CreateEditBox(wrap, width, 26)
    box:SetPoint("TOPLEFT", 0, -18)
    wrap.box = box
    return wrap
end

function UI.CreateDropdown(parent, labelText, width, getItems, getCurrent, onSelect)
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(width, 48)

    local label = UI.CreateText(container, labelText, "small")
    label:SetPoint("TOPLEFT", 0, 0)
    label:SetTextColor(Unpack(T.muted))

    local button = UI.CreateButton(container, "", width, 28)
    button:SetPoint("TOPLEFT", 0, -18)
    button.label:ClearAllPoints()
    button.label:SetPoint("LEFT", 10, 0)
    button.label:SetPoint("RIGHT", -35, 0)
    button.label:SetJustifyH("LEFT")

    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(14, 14)
    arrow:SetPoint("RIGHT", -10, 0)
    arrow:SetAtlas("common-icon-backarrow")
    arrow:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 0.9)
    moonsx:SetTextureRotation(arrow, 0)

    local menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel(100)
    menu:SetWidth(width)
    menu:EnableMouse(true)
    menu:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1
    })
    menu:SetBackdropColor(Unpack(T.bg))
    menu:SetBackdropBorderColor(Unpack(T.borderStrong))
    menu:Hide()

    local scrollFrame = CreateFrame("ScrollFrame", nil, menu)
    scrollFrame:SetPoint("TOPLEFT", 4, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", -4, 4)
    scrollFrame:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(width - 8, 1)
    scrollFrame:SetScrollChild(content)

    local scrollBar = CreateFrame("Slider", nil, scrollFrame, "BackdropTemplate")
    scrollBar:SetWidth(6)
    scrollBar:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -4, -4)
    scrollBar:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -4, 4)
    scrollBar:SetOrientation("VERTICAL")
    scrollBar:SetMinMaxValues(0, 0)
    scrollBar:SetValue(0)

    scrollBar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8"
    })
    scrollBar:SetBackdropColor(0.08, 0.10, 0.14, 0.85)

    scrollBar:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = scrollBar:GetThumbTexture()
    thumb:SetVertexColor(T.accent[1], T.accent[2], T.accent[3], 1)

    scrollBar:SetScript("OnValueChanged", function(self, value)
        scrollFrame:SetVerticalScroll(value)
    end)

    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = scrollBar:GetValue()
        local min, max = scrollBar:GetMinMaxValues()
        local step = 30
        scrollBar:SetValue(math.min(max, math.max(min, current - (delta * step))))
    end)

    local itemButtons = {}

    local function SetArrowOpened(opened)
        moonsx:SetTextureRotation(arrow, opened and math.rad(90) or 0)
    end

    local function Refresh()
        local current = getCurrent()
        local items = getItems()
        local found = false
        for _, item in ipairs(items) do
            if item.key == current then
                button.label:SetText(item.name)
                found = true
                break
            end
        end
        if not found then
            button.label:SetText(current or "请选择")
        end
    end

    local function HideMenu()
        menu:Hide()
        if UI.activeDropdown == HideMenu then
            UI.activeDropdown = nil
        end
        SetArrowOpened(false)
    end

    local function OnItemClick(self)
        onSelect(self.itemKey)
        Refresh()
        HideMenu()
    end

    local function BuildMenu()
        for _, itemButton in ipairs(itemButtons) do
            itemButton:Hide()
        end

        local items = getItems()
        local itemHeight = 30
        local totalItemsHeight = #items * itemHeight
        local maxVisibleHeight = 250

        if totalItemsHeight > maxVisibleHeight then
            menu:SetHeight(maxVisibleHeight + 8)
            scrollBar:SetMinMaxValues(0, totalItemsHeight - maxVisibleHeight)
            scrollBar:Show()
            scrollFrame:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -12, 4)
            content:SetWidth(width - 16)
        else
            menu:SetHeight(totalItemsHeight + 8)
            scrollBar:SetMinMaxValues(0, 0)
            scrollBar:Hide()
            scrollFrame:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", -4, 4)
            content:SetWidth(width - 8)
        end

        content:SetHeight(totalItemsHeight)
        scrollBar:SetValue(0)

        for index, item in ipairs(items) do
            local itemButton = itemButtons[index]
            if not itemButton then
                itemButton = CreateFrame("Button", nil, content, "BackdropTemplate")
                itemButton:SetHeight(itemHeight)
                itemButton:SetBackdrop({
                    bgFile = "Interface\\Buttons\\WHITE8X8"
                })

                local itemText = itemButton:CreateFontString(nil, "OVERLAY")
                itemText:SetFontObject(GameFontHighlight)
                itemText:SetPoint("LEFT", 10, 0)
                itemText:SetPoint("RIGHT", -10, 0)
                itemText:SetJustifyH("LEFT")
                itemText:SetTextColor(Unpack(T.text))
                itemButton.text = itemText
                itemButton:SetScript("OnEnter", function(self)
                    self:SetBackdropColor(T.accent[1], T.accent[2], T.accent[3], 0.28)
                end)
                itemButton:SetScript("OnLeave", function(self)
                    self:SetBackdropColor(0, 0, 0, 0)
                end)
                itemButton:SetScript("OnClick", OnItemClick)
                itemButtons[index] = itemButton
            end

            itemButton.itemKey = item.key

            itemButton:ClearAllPoints()
            itemButton:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -((index - 1) * itemHeight))
            itemButton:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -((index - 1) * itemHeight))
            itemButton:SetBackdropColor(0, 0, 0, 0)
            itemButton.text:SetText(item.name)
            itemButton:Show()
        end
    end

    button:SetScript("OnClick", function()
        if menu:IsShown() then
            HideMenu()
            return
        end

        if UI.activeDropdown then
            UI.activeDropdown()
        end

        BuildMenu()
        menu:ClearAllPoints()
        menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, -3)
        menu:Show()
        UI.activeDropdown = HideMenu
        SetArrowOpened(true)
    end)
    container.Refresh = Refresh
    Refresh()
    return container
end
