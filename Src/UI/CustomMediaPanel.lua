local UI = moonsx.UI

local customMediaFrame
local customStatusText
local customListContent
local customListButtons = {}
local customMode = "texture"

local function SetCustomStatus(msg, isError)
    if not customStatusText then
        return
    end
    customStatusText:SetText(msg or "")
    if isError then
        customStatusText:SetTextColor(1, 0.45, 0.45)
    else
        customStatusText:SetTextColor(0.7, 0.85, 1)
    end
end

local function RefreshCustomList()
    if not customListContent then
        return
    end

    for _, btn in ipairs(customListButtons) do
        btn:Hide()
    end

    local items = customMode == "texture" and moonsx:GetCustomTextureItems() or moonsx:GetCustomSoundItems()
    local y = 0
    for index, item in ipairs(items) do
        local btn = customListButtons[index]
        if not btn then
            btn = CreateFrame("Button", nil, customListContent, "BackdropTemplate")
            btn:SetHeight(30)
            btn:SetBackdrop({
                bgFile = "Interface\\Buttons\\WHITE8X8",
                edgeFile = "Interface\\Buttons\\WHITE8X8",
                edgeSize = 1
            })
            local T = UI.Theme
            btn:SetBackdropColor(T.button[1], T.button[2], T.button[3], T.button[4])
            btn:SetBackdropBorderColor(T.border[1], T.border[2], T.border[3], 0.4)

            local name = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            name:SetPoint("LEFT", 10, 0)
            name:SetPoint("RIGHT", -70, 0)
            name:SetJustifyH("LEFT")
            btn.name = name

            local del = UI.CreateButton(btn, "删除", 50, 22)
            del:SetPoint("RIGHT", -6, 0)
            del:SetScript("OnClick", function()
                if customMode == "texture" then
                    moonsx:RemoveCustomTexture(btn.itemKey)
                else
                    moonsx:RemoveCustomSound(btn.itemKey)
                end
                if moonsx.RefreshMediaUI then
                    moonsx.RefreshMediaUI()
                end
                RefreshCustomList()
                SetCustomStatus("已删除：" .. (btn.itemName or ""))
            end)
            btn.del = del
            customListButtons[index] = btn
        end

        btn.itemKey = item.key
        btn.itemName = item.name
        btn.name:SetText(item.name)
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", customListContent, "TOPLEFT", 0, -y)
        btn:SetPoint("TOPRIGHT", customListContent, "TOPRIGHT", 0, -y)
        btn:Show()
        y = y + 34
    end

    customListContent:SetHeight(math.max(y, 1))
end

function moonsx:InitCustomMediaFrame()
    if customMediaFrame then
        return
    end

    local frame = UI.CreateWindow(
        "moonsxCustomMediaFrame",
        560,
        640,
        "MOONSX",
        "自定义素材 · TGA 放 Media\\Textures，OGG 放 Media\\Music"
    )
    frame:SetFrameLevel(120)

    local contentTop = frame.contentTop

    local animTab = UI.CreateButton(frame, "动画", 120, 30)
    animTab:SetPoint("TOPLEFT", 20, contentTop)
    local soundTab = UI.CreateButton(frame, "音乐", 120, 30)
    soundTab:SetPoint("LEFT", animTab, "RIGHT", 8, 0)

    local form = CreateFrame("Frame", nil, frame)
    form:SetPoint("TOPLEFT", 20, contentTop - 42)
    form:SetSize(520, 280)

    local nameField = UI.CreateLabeledEdit(form, "显示名称", 250)
    nameField:SetPoint("TOPLEFT", 0, 0)

    local fileField = UI.CreateLabeledEdit(form, "文件名（或编码图集名）", 520)
    fileField:SetPoint("TOPLEFT", 0, -56)

    local parseButton = UI.CreateButton(form, "解析文件名", 140, 28)
    parseButton:SetPoint("TOPLEFT", 0, -112)

    local aw = UI.CreateLabeledEdit(form, "图集宽", 80)
    aw:SetPoint("TOPLEFT", 0, -150)
    local ah = UI.CreateLabeledEdit(form, "图集高", 80)
    ah:SetPoint("LEFT", aw, "RIGHT", 12, 0)
    local fw = UI.CreateLabeledEdit(form, "帧宽", 80)
    fw:SetPoint("LEFT", ah, "RIGHT", 12, 0)
    local fh = UI.CreateLabeledEdit(form, "帧高", 80)
    fh:SetPoint("LEFT", fw, "RIGHT", 12, 0)

    local cols = UI.CreateLabeledEdit(form, "列数", 80)
    cols:SetPoint("TOPLEFT", 0, -206)
    local frames = UI.CreateLabeledEdit(form, "总帧数", 80)
    frames:SetPoint("LEFT", cols, "RIGHT", 12, 0)
    local fps = UI.CreateLabeledEdit(form, "帧率", 80)
    fps:SetPoint("LEFT", frames, "RIGHT", 12, 0)
    fps.box:SetText("20")

    local addButton = UI.CreateButton(form, "添加 / 更新", 140, 32)
    addButton:SetPoint("TOPLEFT", 0, -262)
    UI.StylePrimaryButton(addButton)

    customStatusText = UI.CreateText(form, "", "small")
    customStatusText:SetPoint("LEFT", addButton, "RIGHT", 12, 0)
    customStatusText:SetWidth(340)
    customStatusText:SetJustifyH("LEFT")

    local listTitle = UI.CreateSectionTitle(frame, "已添加的自定义项")
    listTitle:SetPoint("TOPLEFT", 20, contentTop - 340)

    local listPanel = UI.CreatePanel(frame)
    listPanel:SetPoint("TOPLEFT", 20, contentTop - 370)
    listPanel:SetSize(520, 150)

    local scroll = CreateFrame("ScrollFrame", nil, listPanel)
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -6, 6)
    scroll:EnableMouseWheel(true)

    customListContent = CreateFrame("Frame", nil, scroll)
    customListContent:SetSize(500, 1)
    scroll:SetScrollChild(customListContent)

    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local maxScroll = math.max(customListContent:GetHeight() - self:GetHeight(), 0)
        self:SetVerticalScroll(math.min(maxScroll, math.max(0, current - delta * 24)))
    end)

    local textureFields = {aw, ah, fw, fh, cols, frames, fps, parseButton}

    local function SetMode(mode)
        customMode = mode
        local isTexture = mode == "texture"
        UI.SetButtonActive(animTab, isTexture)
        UI.SetButtonActive(soundTab, not isTexture)
        if isTexture then
            fileField.box:SetText("")
            SetCustomStatus("TGA 精灵图集 → Media\\Textures")
        else
            SetCustomStatus("OGG 音频 → Media\\Music")
        end
        for _, field in ipairs(textureFields) do
            if isTexture then
                field:Show()
            else
                field:Hide()
            end
        end
        RefreshCustomList()
    end

    animTab:SetScript("OnClick", function()
        SetMode("texture")
    end)
    soundTab:SetScript("OnClick", function()
        SetMode("sound")
    end)

    parseButton:SetScript("OnClick", function()
        local parsed, err = self:ParseAtlasFilename(fileField.box:GetText())
        if not parsed then
            SetCustomStatus(err or "解析失败", true)
            return
        end
        nameField.box:SetText(parsed.displayName or "")
        fileField.box:SetText(parsed.fileName or fileField.box:GetText())
        aw.box:SetText(tostring(parsed.atlasWidth))
        ah.box:SetText(tostring(parsed.atlasHeight))
        fw.box:SetText(tostring(parsed.frameWidth))
        fh.box:SetText(tostring(parsed.frameHeight))
        cols.box:SetText(tostring(parsed.columns))
        frames.box:SetText(tostring(parsed.totalFrames))
        fps.box:SetText(tostring(parsed.fps or 20))
        SetCustomStatus("解析成功，请核对参数后添加")
    end)

    addButton:SetScript("OnClick", function()
        if customMode == "texture" then
            local key, err = self:AddCustomTexture({
                displayName = nameField.box:GetText(),
                path = fileField.box:GetText(),
                atlasWidth = aw.box:GetText(),
                atlasHeight = ah.box:GetText(),
                frameWidth = fw.box:GetText(),
                frameHeight = fh.box:GetText(),
                columns = cols.box:GetText(),
                totalFrames = frames.box:GetText(),
                fps = fps.box:GetText()
            })
            if not key then
                SetCustomStatus(err or "添加失败", true)
                return
            end
            SetCustomStatus("已添加动画：" .. key)
        else
            local key, err = self:AddCustomSound({
                displayName = nameField.box:GetText(),
                path = fileField.box:GetText()
            })
            if not key then
                SetCustomStatus(err or "添加失败", true)
                return
            end
            SetCustomStatus("已添加音乐：" .. key)
        end
        if self.RefreshMediaUI then
            self.RefreshMediaUI()
        end
        RefreshCustomList()
    end)

    frame:SetScript("OnShow", function()
        SetMode(customMode)
    end)

    customMediaFrame = frame
    SetMode("texture")
end

function moonsx:OpenCustomMedia()
    if not customMediaFrame then
        self:InitCustomMediaFrame()
    end
    if customMediaFrame:IsShown() then
        customMediaFrame:Hide()
    else
        customMediaFrame:Show()
    end
end
