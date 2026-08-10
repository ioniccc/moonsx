-- 控件库（1.5 重写）：全部颜色经 UI.C 取语义 token（单主题，创建时取色）。
-- 控件契约：SetEnabled / Refresh / tooltip 全覆盖；按钮五态（idle/hover/pressed/active/disabled）。
moonsx.UI = moonsx.UI or {}
local UI = moonsx.UI

UI.activeDropdown = nil

-- 扁平硬边：WoW 无 CSS 圆角/模糊。insets=1 避免 1px 边与底色叠糊。
local BACKDROP_FLAT = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 }
}

-- ---------- 通用小件 ----------

local function ShowTip(widget, tip)
    if not tip then
        return
    end
    GameTooltip:SetOwner(widget, "ANCHOR_RIGHT")
    GameTooltip:SetText(tip)
    GameTooltip:Show()
end

local function HideTip(tip)
    if tip then
        GameTooltip:Hide()
    end
end

-- 保留原生 SetEnabled 后包装：控件禁用 = 原生禁用 + 重绘
local function WrapSetEnabled(widget, repaint)
    local native = widget.SetEnabled
    widget._widgetEnabled = true
    widget.SetEnabled = function(self, on)
        self._widgetEnabled = on and true or false
        if native then
            native(self, on)
        end
        repaint(self)
    end
end

function UI.CreateText(parent, text, size, colorToken)
    local font = parent:CreateFontString(nil, "OVERLAY")
    if size == "large" then
        font:SetFontObject(GameFontNormalHuge)
    elseif size == "medium" then
        font:SetFontObject(GameFontNormalLarge)
    else
        font:SetFontObject(GameFontHighlight)
    end
    font:SetText(text)
    font._colorToken = colorToken or "text"
    font:SetTextColor(UI.C(font._colorToken))
    return font
end

function UI.CreateHairline(parent, yOffset)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset or -1)
    line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -16, yOffset or -1)
    line:SetColorTexture(UI.C("hairline"))
    return line
end

function UI.CreatePanel(parent)
    local panel = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    panel:SetBackdrop(BACKDROP_FLAT)
    -- 靠可读描边分区；不做网页式顶光渐变（游戏内只是脏色块）
    panel:SetBackdropColor(UI.C("panel", 0.92))
    panel:SetBackdropBorderColor(UI.C("border"))
    return panel
end

-- 顶栏页签：文字 + 底部 ink（无 wash 色块，避免低 alpha 在游戏里发脏）
function UI.CreateTopTab(parent, text)
    local tab = CreateFrame("Button", nil, parent)
    tab:SetSize(72, 28)
    tab.isActive = false

    local label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("CENTER", 0, 0)
    label:SetText(text)
    tab.label = label

    local ink = tab:CreateTexture(nil, "ARTWORK")
    ink:SetHeight(2)
    ink:SetPoint("BOTTOMLEFT", 10, 0)
    ink:SetPoint("BOTTOMRIGHT", -10, 0)
    ink:Hide()
    tab.ink = ink

    local function Paint()
        if tab.isActive then
            label:SetTextColor(UI.C("title"))
            ink:SetColorTexture(UI.C("accent"))
            ink:Show()
        else
            label:SetTextColor(UI.C("muted"))
            ink:Hide()
        end
    end
    tab._paint = Paint

    tab:SetScript("OnEnter", function()
        if not tab.isActive then
            label:SetTextColor(UI.C("text"))
        end
    end)
    tab:SetScript("OnLeave", function()
        Paint()
    end)

    Paint()
    return tab
end

function UI.SetTopTabActive(tab, active)
    tab.isActive = active and true or false
    if tab._paint then
        tab._paint()
    end
end

-- ---------- 按钮（五态） ----------

local function PaintButton(btn)
    local label = btn.label
    if btn._widgetEnabled == false then
        btn:SetBackdropColor(UI.C("button", 0.55))
        btn:SetBackdropBorderColor(UI.C("buttonIdleBorder", 0.28))
        if label then
            label:SetTextColor(UI.C("muted", 0.60))
        end
        return
    end
    if btn._pressed then
        btn:SetBackdropColor(UI.C("accent", 0.65))
        btn:SetBackdropBorderColor(UI.C("borderStrong"))
        if label then
            label:SetTextColor(1, 1, 1)
        end
    elseif btn._hover then
        if btn.isDanger then
            btn:SetBackdropColor(UI.C("err", 0.16))
            btn:SetBackdropBorderColor(UI.C("err", 0.9))
            if label then
                label:SetTextColor(UI.C("err"))
            end
        elseif btn.isPrimary then
            btn:SetBackdropColor(UI.C("accent", 1))
            btn:SetBackdropBorderColor(UI.C("accent", 0.55))
            if label then
                label:SetTextColor(0.07, 0.06, 0.10, 1)
            end
        else
            btn:SetBackdropColor(UI.C("panelInner", 1))
            btn:SetBackdropBorderColor(UI.C("accent", 0.35))
            if label then
                label:SetTextColor(UI.C("title"))
            end
        end
    elseif btn.isPrimary or btn.isActive then
        btn:SetBackdropColor(UI.C("accent", 0.92))
        btn:SetBackdropBorderColor(UI.C("accent", 0.35))
        if label then
            label:SetTextColor(0.07, 0.06, 0.10, 1)
        end
    else
        btn:SetBackdropColor(UI.C("button"))
        btn:SetBackdropBorderColor(UI.C("buttonIdleBorder", 0.35))
        if label then
            label:SetTextColor(UI.C("text"))
        end
    end
end

function UI.SetButtonActive(button, active)
    button.isActive = active and true or false
    PaintButton(button)
end

function UI.CreateButton(parent, text, width, height, tooltip)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width or 120, height or 36)
    button:SetBackdrop(BACKDROP_FLAT)
    button.isActive = false
    button.isPrimary = false
    button.isDanger = false

    local label = button:CreateFontString(nil, "OVERLAY")
    label:SetFontObject(GameFontHighlight)
    label:SetPoint("CENTER")
    label:SetText(text)
    button.label = label

    button:SetScript("OnEnter", function(self)
        self._hover = true
        PaintButton(self)
        ShowTip(self, tooltip)
    end)
    button:SetScript("OnLeave", function(self)
        self._hover = false
        self._pressed = false
        PaintButton(self)
        HideTip(tooltip)
    end)
    button:SetScript("OnMouseDown", function(self)
        if self._widgetEnabled == false then
            return
        end
        self._pressed = true
        PaintButton(self)
    end)
    button:SetScript("OnMouseUp", function(self)
        self._pressed = false
        PaintButton(self)
    end)

    WrapSetEnabled(button, PaintButton)
    PaintButton(button)
    return button
end

function UI.StylePrimaryButton(button)
    button.isPrimary = true
    PaintButton(button)
end

-- ---------- 开关行 ----------

function UI.CreateSwitch(parent, getActive, setActive, onChange, tooltip)
    local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
    sw:SetSize(40, 22)
    sw:SetBackdrop(BACKDROP_FLAT)

    -- 小控件不用圆形 Mask：14–16px 上遮罩锯齿明显，方块旋钮更清晰
    local knob = sw:CreateTexture(nil, "OVERLAY")
    knob:SetSize(14, 14)
    knob:SetColorTexture(0.953, 0.941, 1, 0.95)

    local function Paint(self)
        local active = getActive() and true or false
        self.isActive = active
        if self._widgetEnabled == false then
            self:SetBackdropColor(UI.C("button", 0.55))
            self:SetBackdropBorderColor(UI.C("buttonIdleBorder", 0.20))
            knob:SetAlpha(0.4)
        elseif active then
            self:SetBackdropColor(UI.C("accent", 0.45))
            self:SetBackdropBorderColor(UI.C("accent", 0.70))
            knob:SetAlpha(1)
            knob:SetColorTexture(0.953, 0.941, 1, 1)
        else
            self:SetBackdropColor(UI.C("panelInner"))
            self:SetBackdropBorderColor(UI.C("buttonIdleBorder"))
            knob:SetAlpha(0.9)
            knob:SetColorTexture(0.788, 0.816, 0.863, 1)
        end
        knob:ClearAllPoints()
        if active then
            knob:SetPoint("RIGHT", -3, 0)
        else
            knob:SetPoint("LEFT", 3, 0)
        end
    end

    sw:SetScript("OnClick", function()
        setActive(not getActive())
        Paint(sw)
        if onChange then
            onChange()
        end
    end)
    sw:SetScript("OnEnter", function(self)
        if self._widgetEnabled ~= false then
            self:SetBackdropBorderColor(UI.C("borderStrong"))
        end
        ShowTip(self, tooltip)
    end)
    sw:SetScript("OnLeave", function(self)
        Paint(self)
        HideTip(tooltip)
    end)

    WrapSetEnabled(sw, Paint)
    sw.Refresh = function()
        Paint(sw)
    end
    Paint(sw)
    return sw
end

function UI.CreateToggleRow(parent, labelText, width, getActive, setActive, onChange, tooltip)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 26)

    local label = UI.CreateText(row, labelText, "small", "text")
    label:SetPoint("LEFT", 2, 0)
    -- 限宽截断：长标签（中英文混排）不得顶到右侧开关
    label:SetWidth(width - 48)
    label:SetWordWrap(false)
    label:SetJustifyH("LEFT")

    local sw = UI.CreateSwitch(row, getActive, setActive, onChange, tooltip)
    sw:SetPoint("RIGHT", -2, 0)

    row.label = label
    row.switch = sw
    row.Refresh = sw.Refresh
    row.SetEnabled = function(self, on)
        sw:SetEnabled(on)
        self:SetAlpha(on and 1 or 0.55)
    end
    return row
end

-- ---------- 区块标题（可带「恢复默认」） ----------

function UI.CreateSectionTitle(parent, text, opts)
    opts = opts or {}
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(opts.width or 380, 20)

    -- Moonlit：大写区段标题（柔紫）+ 发丝线，无竖条
    local title = UI.CreateText(wrap, text, "small", "accent")
    title:SetPoint("LEFT", 0, 0)
    if title.SetFontObject then
        title:SetFontObject(GameFontNormal)
    end
    wrap.title = title

    if opts.onReset then
        local reset = UI.CreateButton(wrap, "恢复默认", 72, 20, opts.resetTooltip or "恢复本区块设置为默认值")
        reset:SetPoint("RIGHT", 0, 0)
        reset:SetScript("OnClick", opts.onReset)
        wrap.resetButton = reset
    end

    if not opts.noLine then
        local line = wrap:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1)
        line:SetPoint("LEFT", title, "RIGHT", 10, 0)
        if wrap.resetButton then
            line:SetPoint("RIGHT", wrap.resetButton, "LEFT", -10, 0)
        else
            line:SetPoint("RIGHT", wrap, "RIGHT", 0, 0)
        end
        line:SetColorTexture(UI.C("hairline"))
        wrap.line = line
    end
    title:SetTextColor(UI.C("accent", 0.85))

    return wrap
end

-- ---------- 输入框 ----------

function UI.CreateEditBox(parent, width, height)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width, height or 36)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontNormal)
    box:SetTextInsets(12, 12, 0, 0)
    box:SetBackdrop(BACKDROP_FLAT)

    box:SetBackdropColor(UI.C("panelInner"))
    box:SetBackdropBorderColor(UI.C("buttonIdleBorder", 0.25))

    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusGained", function(self)
        self:SetBackdropBorderColor(UI.C("borderStrong"))
    end)
    box:SetScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(UI.C("buttonIdleBorder"))
    end)
    return box
end

function UI.CreateLabeledEdit(parent, labelText, width)
    local wrap = CreateFrame("Frame", nil, parent)
    wrap:SetSize(width, 48)
    local label = UI.CreateText(wrap, labelText, "small", "muted")
    label:SetPoint("TOPLEFT", 0, 0)
    local box = UI.CreateEditBox(wrap, width, 26)
    box:SetPoint("TOPLEFT", 0, -18)
    wrap.box = box
    return wrap
end

-- ---------- 滑块行（1.5 新增） ----------

-- opts: min, max, step, get(), set(v), format(v), tooltip
function UI.CreateSliderRow(parent, labelText, width, opts)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 44)

    local label = UI.CreateText(row, labelText, "small", "muted")
    label:SetPoint("TOPLEFT", 2, 0)

    local valueText = UI.CreateText(row, "", "small", "accent")
    valueText:SetPoint("TOPRIGHT", -2, 0)
    valueText:SetJustifyH("RIGHT")

    local slider = CreateFrame("Slider", nil, row, "BackdropTemplate")
    slider:SetPoint("TOPLEFT", 2, -22)
    slider:SetPoint("TOPRIGHT", -2, -22)
    slider:SetHeight(6)
    slider:SetOrientation("HORIZONTAL")
    slider:SetBackdrop(BACKDROP_FLAT)
    slider:SetMinMaxValues(opts.min or 0, opts.max or 100)
    slider:SetValueStep(opts.step or 1)
    slider:SetObeyStepOnDrag(true)
    slider:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = slider:GetThumbTexture()
    thumb:SetSize(12, 16)

    local function Paint()
        local disabled = row._widgetEnabled == false
        slider:SetBackdropColor(UI.C("panelInner", disabled and 0.5 or 0.95))
        slider:SetBackdropBorderColor(UI.C("border", disabled and 0.25 or 0.55))
        thumb:SetVertexColor(0.953, 0.941, 1, disabled and 0.35 or 1)
    end

    local function Format(v)
        if opts.format then
            return opts.format(v)
        end
        return tostring(v)
    end

    row._syncing = false
    slider:SetScript("OnValueChanged", function(_, value)
        local step = opts.step or 1
        value = math.floor(value / step + 0.5) * step
        valueText:SetText(Format(value))
        if row._syncing then
            return
        end
        opts.set(value)
    end)

    function row.Refresh()
        row._syncing = true
        slider:SetValue(opts.get())
        valueText:SetText(Format(opts.get()))
        row._syncing = false
    end

    row.SetEnabled = function(self, on)
        self._widgetEnabled = on and true or false
        slider:SetEnabled(on)
        self:SetAlpha(on and 1 or 0.55)
        Paint()
    end

    slider:SetScript("OnEnter", function(self)
        if row._widgetEnabled ~= false then
            self:SetBackdropBorderColor(UI.C("borderStrong"))
        end
        ShowTip(self, opts.tooltip)
    end)
    slider:SetScript("OnLeave", function()
        Paint()
        HideTip(opts.tooltip)
    end)

    row.slider = slider
    row.label = label
    row.valueText = valueText
    row._widgetEnabled = true
    Paint()
    row.Refresh()
    return row
end

-- ---------- 下拉（重写：捕手 + ESC 逐层 + 当前项标记 + 120ms 动效） ----------

local dropdownCounter = 0

function UI.CreateDropdown(parent, labelText, width, getItems, getCurrent, onSelect, tooltip)
    dropdownCounter = dropdownCounter + 1

    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(width, 50)

    local label = UI.CreateText(container, labelText, "small", "muted")
    label:SetPoint("TOPLEFT", 0, 0)

    local button = UI.CreateButton(container, "", width, 32, tooltip)
    button:SetPoint("TOPLEFT", 0, -16)
    button.label:ClearAllPoints()
    button.label:SetPoint("LEFT", 10, 0)
    button.label:SetPoint("RIGHT", -35, 0)
    button.label:SetJustifyH("LEFT")

    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(14, 14)
    arrow:SetPoint("RIGHT", -10, 0)
    arrow:SetAtlas("common-icon-backarrow")
    moonsx:SetTextureRotation(arrow, 0)
    arrow:SetVertexColor(UI.C("accent", 0.9))

    -- 全屏点击捕手：点击菜单外任意处关闭
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:Hide()

    local menu = CreateFrame("Frame", "moonsxDropdownMenu" .. dropdownCounter, UIParent, "BackdropTemplate")
    menu:SetFrameStrata("TOOLTIP")
    menu:SetFrameLevel(100)
    menu:SetWidth(width)
    menu:EnableMouse(true)
    menu:SetBackdrop(BACKDROP_FLAT)
    menu:Hide()
    -- ESC 逐层关闭：每个菜单注册进系统特殊框体，按一次 ESC 只关最上层
    tinsert(UISpecialFrames, "moonsxDropdownMenu" .. dropdownCounter)

    menu:SetBackdropColor(UI.C("bg"))
    menu:SetBackdropBorderColor(UI.C("borderStrong"))

    local openAnim = menu:CreateAnimationGroup()
    local animAlpha = openAnim:CreateAnimation("Alpha")
    animAlpha:SetFromAlpha(0)
    animAlpha:SetToAlpha(1)
    animAlpha:SetDuration(0.12)
    local animSlide = openAnim:CreateAnimation("Translation")
    animSlide:SetOffset(0, 6)
    animSlide:SetDuration(0.12)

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
    scrollBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    scrollBar:SetThumbTexture("Interface\\Buttons\\WHITE8X8")
    local thumb = scrollBar:GetThumbTexture()
    scrollBar:SetBackdropColor(UI.C("panelInner"))
    thumb:SetVertexColor(UI.C("accent"))

    scrollBar:SetScript("OnValueChanged", function(_, value)
        scrollFrame:SetVerticalScroll(value)
    end)
    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        local current = scrollBar:GetValue()
        local minV, maxV = scrollBar:GetMinMaxValues()
        scrollBar:SetValue(math.min(maxV, math.max(minV, current - (delta * 30))))
    end)

    local itemButtons = {}

    local function SetArrowOpened(opened)
        moonsx:SetTextureRotation(arrow, opened and math.rad(90) or 0)
    end

    local function Refresh()
        local current = getCurrent()
        local found = false
        for _, item in ipairs(getItems()) do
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
        catcher:Hide()
        if UI.activeDropdown == HideMenu then
            UI.activeDropdown = nil
        end
        SetArrowOpened(false)
    end

    -- ESC 关闭走引擎 frame:Hide()（UISpecialFrames），不经 HideMenu：
    -- 用 OnHide 兜底同步捕手与箭头，否则全屏捕手会残留挡住整个界面
    menu:SetScript("OnHide", function()
        catcher:Hide()
        if UI.activeDropdown == HideMenu then
            UI.activeDropdown = nil
        end
        SetArrowOpened(false)
    end)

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
        local current = getCurrent()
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
                itemButton:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
                local itemText = itemButton:CreateFontString(nil, "OVERLAY")
                itemText:SetFontObject(GameFontHighlight)
                itemText:SetPoint("LEFT", 10, 0)
                itemText:SetPoint("RIGHT", -10, 0)
                itemText:SetJustifyH("LEFT")
                itemButton.text = itemText
                itemButton:SetScript("OnEnter", function(self)
                    self:SetBackdropColor(UI.C("accent", 0.28))
                end)
                itemButton:SetScript("OnLeave", function(self)
                    if self.itemKey == getCurrent() then
                        self:SetBackdropColor(UI.C("accentFill", 0.35))
                    else
                        self:SetBackdropColor(0, 0, 0, 0)
                    end
                end)
                itemButton:SetScript("OnClick", OnItemClick)
                itemButtons[index] = itemButton
            end

            itemButton.itemKey = item.key
            itemButton:ClearAllPoints()
            itemButton:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -((index - 1) * itemHeight))
            itemButton:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -((index - 1) * itemHeight))
            -- 当前项标记（» 为 Latin-1，字体安全）+ 淡色底
            if item.key == current then
                itemButton.text:SetText("» " .. item.name)
                itemButton:SetBackdropColor(UI.C("accentFill", 0.35))
            else
                itemButton.text:SetText(item.name)
                itemButton:SetBackdropColor(0, 0, 0, 0)
            end
            itemButton.text:SetTextColor(UI.C("text"))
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
        catcher:Show()
        menu:Show()
        UI.activeDropdown = HideMenu
        SetArrowOpened(true)
        -- 战斗中跳过硬切，避免动效干扰操作
        if not InCombatLockdown() then
            openAnim:Stop()
            openAnim:Play()
        end
    end)

    catcher:SetScript("OnClick", HideMenu)

    container.Refresh = Refresh
    container.SetEnabled = function(_, on)
        button:SetEnabled(on)
        container:SetAlpha(on and 1 or 0.55)
        if not on then
            HideMenu()
        end
    end
    container.HideMenu = HideMenu
    container._menu = menu
    container._catcher = catcher
    container._items = itemButtons
    container._button = button
    Refresh()
    return container
end

-- ---------- 窗口 ----------

function UI.CreateWindow(name, width, height, titleText, subtitleText)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if self.onMoved then
            self:onMoved()
        end
    end)
    frame:SetBackdrop(BACKDROP_FLAT)
    frame:Hide()

    tinsert(UISpecialFrames, name)

    local topAccent = frame:CreateTexture(nil, "ARTWORK")
    topAccent:SetHeight(2)
    topAccent:SetPoint("TOPLEFT", 0, 0)
    topAccent:SetPoint("TOPRIGHT", 0, 0)

    -- Moonlit Studio：单行顶栏；页签挂到 tabAnchor
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", 0, -2)
    header:SetPoint("TOPRIGHT", 0, -2)
    header:SetHeight(subtitleText and 56 or 46)

    local headerWash = header:CreateTexture(nil, "BACKGROUND")
    headerWash:SetAllPoints()

    -- 字标：无左上角图标；小写 moonsx，银白 + 柔紫，更克制高级
    local title = UI.CreateText(header, titleText or "", "large", "title")
    title:SetPoint("LEFT", 16, 0)
    if title.SetFontObject then
        title:SetFontObject(GameFontNormalHuge)
    end
    if titleText == "MOONSX" then
        -- moon：柔银 · sx：柔紫（小写一体，低对比）
        local sr, sg, sb = UI.C("silver")
        local ar, ag, ab = UI.C("accent")
        ar = math.min(1, ar * 0.72 + 0.35)
        ag = math.min(1, ag * 0.72 + 0.30)
        ab = math.min(1, ab * 0.72 + 0.22)
        title:SetText(string.format("|cff%02x%02x%02xmoon|r|cff%02x%02x%02xsx|r",
            sr * 255, sg * 255, sb * 255, ar * 255, ag * 255, ab * 255))
    end

    local subtitle
    if subtitleText then
        subtitle = UI.CreateText(header, subtitleText, "small", "muted")
        subtitle:SetPoint("LEFT", title, "RIGHT", 12, 0)
    end

    local tabAnchor = CreateFrame("Frame", nil, header)
    tabAnchor:SetSize(1, 28)
    tabAnchor:SetPoint("LEFT", title, "RIGHT", 14, 0)

    -- 用 ASCII "X"：WoW 默认字体常缺 ✕ 等 Unicode 叉号字形
    local closeButton = UI.CreateButton(header, "X", 28, 28, "关闭")
    closeButton:SetPoint("RIGHT", -14, 0)
    if closeButton.label and closeButton.label.SetFontObject then
        closeButton.label:SetFontObject(GameFontNormalLarge)
    end
    closeButton:SetScript("OnClick", function()
        if UI.activeDropdown then
            UI.activeDropdown()
        end
        GameTooltip:Hide()
        frame:Hide()
    end)
    closeButton.isDanger = true
    PaintButton(closeButton)

    local versionBadge = CreateFrame("Frame", nil, header, "BackdropTemplate")
    versionBadge:SetSize(58, 20)
    versionBadge:SetPoint("RIGHT", closeButton, "LEFT", -8, 0)
    versionBadge:SetBackdrop(BACKDROP_FLAT)
    local versionText = UI.CreateText(versionBadge, "", "small", "muted")
    versionText:SetPoint("CENTER")
    versionBadge:Hide()

    frame:SetBackdropColor(UI.C("bg"))
    frame:SetBackdropBorderColor(UI.C("borderStrong"))
    topAccent:SetColorTexture(UI.C("accent", 0.85))
    headerWash:SetColorTexture(UI.C("panelInner", 0.55))
    versionBadge:SetBackdropColor(UI.C("panelInner"))
    versionBadge:SetBackdropBorderColor(UI.C("border"))

    local headerBottom = subtitleText and -60 or -50
    UI.CreateHairline(frame, headerBottom)

    frame.header = header
    frame.title = title
    frame.subtitle = subtitle
    frame.tabAnchor = tabAnchor
    frame.closeButton = closeButton
    frame.versionBadge = versionBadge
    frame.versionText = versionText
    frame.contentTop = headerBottom - 8
    return frame
end
