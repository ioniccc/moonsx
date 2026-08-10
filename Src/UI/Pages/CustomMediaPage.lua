-- 自定义素材页：并入设置窗口（原独立窗口移除）。
-- 表单 + 文件名解析 + 滚动列表 + 两步删除，业务逻辑全部复用 Src/CustomMedia.lua。
local UI = moonsx.UI
UI.Pages = UI.Pages or {}

function UI.Pages.BuildCustomMedia(page, ctx)
    local W = ctx.contentWidth
    local box = UI.VBox(page, { x = 16, y = -6, gap = 6 })
    local controls = {}

    local mode = "texture"
    local statusText
    local listContent
    local listButtons = {}

    local function SetStatus(msg, isError)
        if not statusText then
            return
        end
        statusText:SetText(msg or "")
        statusText:SetTextColor(UI.C(isError and "err" or "ok"))
    end

    -- 页签已标示当前页，直接从操作区开始
    local hint = UI.CreateText(page, "TGA 图集放 Media\\Textures，OGG 音频放 Media\\Music；路径形如 Interface\\AddOns\\moonsx\\Media\\...",
        "small", "muted")
    hint:SetWidth(W - 4)
    hint:SetJustifyH("LEFT")
    box:Add(hint, 30)

    -- 模式页签（动画 / 音乐）
    local tabRow = CreateFrame("Frame", nil, page)
    tabRow:SetSize(W, 30)
    local animTab = UI.CreateButton(tabRow, "动画", (W - 8) / 2, 30)
    animTab:SetPoint("LEFT", 0, 0)
    local soundTab = UI.CreateButton(tabRow, "音乐", (W - 8) / 2, 30)
    soundTab:SetPoint("RIGHT", 0, 0)
    box:Add(tabRow, 30)

    -- 表单（紧凑布局：解析按钮并入文件名行，行距 46）
    local form = CreateFrame("Frame", nil, page)
    form:SetSize(W, 186)

    local nameField = UI.CreateLabeledEdit(form, "显示名称", W)
    nameField:SetPoint("TOPLEFT", 0, 0)

    local fileField = UI.CreateLabeledEdit(form, "文件名（或编码图集名）", W - 162)
    fileField:SetPoint("TOPLEFT", 0, -46)

    local parseButton = UI.CreateButton(form, "解析文件名", 150, 28, "按 aw_ah_fw_fh_c_n_fps 编码解析文件名填入参数")
    parseButton:SetPoint("TOPRIGHT", 0, -60)

    local cellW = math.floor((W - 36) / 4)
    local aw = UI.CreateLabeledEdit(form, "图集宽", cellW)
    aw:SetPoint("TOPLEFT", 0, -92)
    local ah = UI.CreateLabeledEdit(form, "图集高", cellW)
    ah:SetPoint("LEFT", aw, "RIGHT", 12, 0)
    local fw = UI.CreateLabeledEdit(form, "帧宽", cellW)
    fw:SetPoint("LEFT", ah, "RIGHT", 12, 0)
    local fh = UI.CreateLabeledEdit(form, "帧高", cellW)
    fh:SetPoint("LEFT", fw, "RIGHT", 12, 0)

    local cols = UI.CreateLabeledEdit(form, "列数", cellW)
    cols:SetPoint("TOPLEFT", 0, -138)
    local frames = UI.CreateLabeledEdit(form, "总帧数", cellW)
    frames:SetPoint("LEFT", cols, "RIGHT", 12, 0)
    local fps = UI.CreateLabeledEdit(form, "帧率", cellW)
    fps:SetPoint("LEFT", frames, "RIGHT", 12, 0)
    fps.box:SetText("20")
    box:Add(form, 186)

    local addRow = CreateFrame("Frame", nil, page)
    addRow:SetSize(W, 34)
    local addButton = UI.CreateButton(addRow, "添加 / 更新", 150, 32)
    addButton:SetPoint("LEFT", 0, 0)
    UI.StylePrimaryButton(addButton)
    statusText = UI.CreateText(addRow, "", "small", "muted")
    statusText:SetPoint("LEFT", addButton, "RIGHT", 12, 0)
    statusText:SetWidth(W - 170)
    statusText:SetJustifyH("LEFT")
    box:Add(addRow, 34)

    box:Gap(2)
    box:Add(UI.CreateSectionTitle(page, "已添加", { width = W }), 20)

    -- 滚动列表
    local listPanel = UI.CreatePanel(page)
    listPanel:SetSize(W, 150)

    local scroll = CreateFrame("ScrollFrame", nil, listPanel)
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -6, 6)
    scroll:EnableMouseWheel(true)

    listContent = CreateFrame("Frame", nil, scroll)
    listContent:SetSize(W - 20, 1)
    scroll:SetScrollChild(listContent)

    local emptyText = UI.CreateText(listPanel, "", "small", "muted")
    emptyText:SetPoint("CENTER")

    scroll:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll()
        local maxScroll = math.max(listContent:GetHeight() - self:GetHeight(), 0)
        self:SetVerticalScroll(math.min(maxScroll, math.max(0, current - delta * 24)))
    end)
    box:Add(listPanel, 150)

    local function RefreshList()
        for _, btn in ipairs(listButtons) do
            btn:Hide()
        end

        local items = mode == "texture" and moonsx:GetCustomTextureItems() or moonsx:GetCustomSoundItems()
        if #items == 0 then
            emptyText:SetText("（暂无自定义" .. (mode == "texture" and "动画" or "音乐") .. "）")
        else
            emptyText:SetText("")
        end
        local y = 0
        for index, item in ipairs(items) do
            local btn = listButtons[index]
            if not btn then
                btn = CreateFrame("Button", nil, listContent, "BackdropTemplate")
                btn:SetHeight(30)
                btn:SetBackdrop({
                    bgFile = "Interface\\Buttons\\WHITE8X8",
                    edgeFile = "Interface\\Buttons\\WHITE8X8",
                    edgeSize = 1
                })
                btn:SetBackdropColor(UI.C("button"))
                btn:SetBackdropBorderColor(UI.C("border", 0.4))

                local name = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
                name:SetPoint("LEFT", 10, 0)
                name:SetPoint("RIGHT", -70, 0)
                name:SetJustifyH("LEFT")
                btn.name = name

                local del = UI.CreateButton(btn, "删除", 50, 22)
                del:SetPoint("RIGHT", -6, 0)
                del:SetScript("OnClick", function()
                    -- 两步确认：第一次点击武装，3 秒内第二次点击才删除
                    if not btn._confirmDelete then
                        btn._confirmDelete = true
                        del.label:SetText("确认？")
                        SetStatus("再次点击「确认？」删除：" .. (btn.itemName or ""), true)
                        C_Timer.After(3, function()
                            if btn._confirmDelete then
                                btn._confirmDelete = nil
                                del.label:SetText("删除")
                            end
                        end)
                        return
                    end
                    btn._confirmDelete = nil
                    del.label:SetText("删除")
                    if mode == "texture" then
                        moonsx:RemoveCustomTexture(btn.itemKey)
                    else
                        moonsx:RemoveCustomSound(btn.itemKey)
                    end
                    if moonsx.RefreshMediaUI then
                        moonsx.RefreshMediaUI()
                    end
                    RefreshList()
                    SetStatus("已删除：" .. (btn.itemName or ""))
                end)
                btn.del = del
                listButtons[index] = btn
            end

            btn.itemKey = item.key
            btn.itemName = item.name
            -- 列表行复用前重置删除确认态，避免「确认？」串到别的条目
            btn._confirmDelete = nil
            btn.del.label:SetText("删除")
            btn.name:SetText(item.name)
            btn.name:SetTextColor(UI.C("text"))
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", listContent, "TOPLEFT", 0, -y)
            btn:SetPoint("TOPRIGHT", listContent, "TOPRIGHT", 0, -y)
            btn:Show()
            y = y + 34
        end

        listContent:SetHeight(math.max(y, 1))
    end

    local textureFields = { aw, ah, fw, fh, cols, frames, fps, parseButton }

    local function SetMode(newMode)
        mode = newMode
        local isTexture = mode == "texture"
        UI.SetButtonActive(animTab, isTexture)
        UI.SetButtonActive(soundTab, not isTexture)
        if isTexture then
            SetStatus("TGA 精灵图集 → Media\\Textures")
        else
            SetStatus("OGG 音频 → Media\\Music")
        end
        for _, field in ipairs(textureFields) do
            if isTexture then
                field:Show()
            else
                field:Hide()
            end
        end
        RefreshList()
    end

    animTab:SetScript("OnClick", function()
        SetMode("texture")
    end)
    soundTab:SetScript("OnClick", function()
        SetMode("sound")
    end)

    parseButton:SetScript("OnClick", function()
        local parsed, err = moonsx:ParseAtlasFilename(fileField.box:GetText())
        if not parsed then
            SetStatus(err or "解析失败", true)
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
        SetStatus("解析成功，请核对参数后添加")
    end)

    addButton:SetScript("OnClick", function()
        if mode == "texture" then
            local key, err = moonsx:AddCustomTexture({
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
                SetStatus(err or "添加失败", true)
                return
            end
            SetStatus("已添加动画：" .. key)
        else
            local key, err = moonsx:AddCustomSound({
                displayName = nameField.box:GetText(),
                path = fileField.box:GetText()
            })
            if not key then
                SetStatus(err or "添加失败", true)
                return
            end
            SetStatus("已添加音乐：" .. key)
        end
        if moonsx.RefreshMediaUI then
            moonsx.RefreshMediaUI()
        end
        RefreshList()
    end)

    SetMode("texture")

    function controls.Refresh()
        SetMode(mode)
    end

    controls._SetStatus = SetStatus
    return controls
end
