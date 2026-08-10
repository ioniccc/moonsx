local function Trim(s)
    return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end
local function MakeKey(name)
    local key = Trim(name):lower()
    key = key:gsub("%s+", "_")
    key = key:gsub("[^%w_%-]", "")
    if key == "" then
        key = "custom_" .. tostring(time())
    end
    return key
end
-- 同显示名视为「更新」；撞 key 但属于不同条目时追加 _2/_3 后缀，
-- 避免中文名被 MakeKey 清空后互相覆盖
local function UniqueKey(baseKey, existing, displayName)
    local key = baseKey
    local suffix = 1
    while existing[key] and existing[key].displayName ~= displayName do
        suffix = suffix + 1
        key = baseKey .. "_" .. suffix
    end
    return key
end
local function NormalizePath(path, prefix, ext)
    path = Trim(path):gsub("/", "\\")
    if path == "" then
        return nil
    end
    if not path:find("Interface\\", 1, true) then
        path = prefix .. path
    end
    local pattern = "%." .. ext:lower() .. "$"
    if not path:lower():match(pattern) then
        path = path .. "." .. ext
    end
    return path
end
function moonsx:ValidateAtlasParams(atlasWidth, atlasHeight, frameWidth, frameHeight, columns, totalFrames, fps)
    atlasWidth = tonumber(atlasWidth)
    atlasHeight = tonumber(atlasHeight)
    frameWidth = tonumber(frameWidth)
    frameHeight = tonumber(frameHeight)
    columns = tonumber(columns)
    totalFrames = tonumber(totalFrames)
    fps = tonumber(fps)
    if not (atlasWidth and atlasHeight and frameWidth and frameHeight and columns and totalFrames and fps) then
        return nil, "请填写图集/帧尺寸、列数、总帧数与帧率"
    end
    if atlasWidth < 1 or atlasHeight < 1 or frameWidth < 1 or frameHeight < 1 or columns < 1 or totalFrames < 1 then
        return nil, "尺寸相关数值须 ≥ 1"
    end
    if fps <= 0 then
        return nil, "帧率须大于 0"
    end
    if atlasWidth % frameWidth ~= 0 then
        return nil, "图集宽度须能被帧宽整除"
    end
    if atlasHeight % frameHeight ~= 0 then
        return nil, "图集高度须能被帧高整除"
    end
    local gridCols = math.floor(atlasWidth / frameWidth)
    local gridRows = math.floor(atlasHeight / frameHeight)
    if columns > gridCols then
        return nil, string.format("列数不能超过 %d（图集宽 ÷ 帧宽）", gridCols)
    end
    local maxFrames = columns * gridRows
    if totalFrames > maxFrames then
        return nil, string.format("总帧数不能超过 %d（列数 × 行数）", maxFrames)
    end
    return {
        atlasWidth = atlasWidth,
        atlasHeight = atlasHeight,
        frameWidth = frameWidth,
        frameHeight = frameHeight,
        columns = columns,
        totalFrames = totalFrames,
        fps = fps
    }
end
-- 支持: Name.x{cols}y{rows}f{frames}w{fw}h{fh}W{aw}H{ah}.tga
function moonsx:ParseAtlasFilename(filename)
    filename = Trim(filename)
    local leaf = filename:match("([^\\/]+)$") or filename
    local stem = leaf:gsub("%.[tT][gG][aA]$", "")
    local display, x, y, f, w, h, W, H = stem:match("^(.-)%.[xX](%d+)[yY](%d+)[fF](%d+)w(%d+)h(%d+)W(%d+)H(%d+)$")
    if not display then
        return nil, "文件名需类似 Name.x8y16f121w192h192W1536H3072.tga"
    end
    x, y, f, w, h, W, H = tonumber(x), tonumber(y), tonumber(f), tonumber(w), tonumber(h), tonumber(W), tonumber(H)
    if not (x and y and f and w and h and W and H) or w <= 0 or h <= 0 or W <= 0 or H <= 0 then
        return nil, "文件名中的图集数值无效"
    end
    local columns = math.floor(W / w)
    if columns < 1 then
        columns = x
    end
    -- Filename f* may exceed grid (e.g. f129 on 8x16); clamp to capacity
    local gridRows = math.floor(H / h)
    local maxFrames = columns * gridRows
    if f > maxFrames then
        f = maxFrames
    end
    local validated, err = self:ValidateAtlasParams(W, H, w, h, columns, f, 20)
    if not validated then
        return nil, err
    end
    return {
        displayName = display,
        fileName = leaf,
        atlasWidth = validated.atlasWidth,
        atlasHeight = validated.atlasHeight,
        frameWidth = validated.frameWidth,
        frameHeight = validated.frameHeight,
        columns = validated.columns,
        totalFrames = validated.totalFrames,
        fps = validated.fps
    }
end
function moonsx:MergeCustomMedia()
    if not self.db then
        return
    end
    self:ResetShufflePools()
    for key, data in pairs(self.db.customSounds or {}) do
        if not self.builtInSoundKeys[key] and type(data) == "table" and data.path then
            self.sounds[key] = {
                path = data.path,
                displayName = data.displayName or key,
                custom = true
            }
        end
    end
    for key, data in pairs(self.db.customTextures or {}) do
        if not self.builtInTextureKeys[key] and type(data) == "table" and data.path then
            local soundKey = data.sound
            if not soundKey and self.sounds[key] then
                soundKey = key
            end
            self.textures[key] = {
                path = data.path,
                displayName = data.displayName or key,
                sound = soundKey,
                atlasWidth = data.atlasWidth,
                atlasHeight = data.atlasHeight,
                frameWidth = data.frameWidth,
                frameHeight = data.frameHeight,
                columns = data.columns,
                totalFrames = data.totalFrames,
                fps = data.fps or 20,
                custom = true
            }
        end
    end
end
function moonsx:AddCustomTexture(params)
    if not self.db then
        return nil, "数据库未就绪"
    end
    local displayName = Trim(params.displayName)
    if displayName == "" then
        return nil, "请填写显示名称"
    end
    local path = NormalizePath(params.path or params.fileName, self.MEDIA_TEXTURE, "tga")
    if not path then
        return nil, "请填写纹理文件名（.tga 放在 Media\\Textures）"
    end
    local validated, err = self:ValidateAtlasParams(
        params.atlasWidth,
        params.atlasHeight,
        params.frameWidth,
        params.frameHeight,
        params.columns,
        params.totalFrames,
        params.fps or 20
    )
    if not validated then
        return nil, err
    end
    local key = params.key and Trim(params.key) ~= "" and MakeKey(params.key) or MakeKey(displayName)
    if self.builtInTextureKeys[key] then
        key = "custom_" .. key
    end
    key = UniqueKey(key, self.db.customTextures, displayName)
    local soundKey = params.sound and Trim(params.sound) or nil
    if soundKey == "" then
        soundKey = nil
    end
    if not soundKey and self.sounds[key] then
        soundKey = key
    end
    local entry = {
        path = path,
        displayName = displayName,
        sound = soundKey,
        atlasWidth = validated.atlasWidth,
        atlasHeight = validated.atlasHeight,
        frameWidth = validated.frameWidth,
        frameHeight = validated.frameHeight,
        columns = validated.columns,
        totalFrames = validated.totalFrames,
        fps = validated.fps
    }
    self.db.customTextures[key] = entry
    local runtime = {}
    for k, v in pairs(entry) do
        runtime[k] = v
    end
    runtime.custom = true
    self.textures[key] = runtime
    self.db.selectedTexture = key
    self:ResetShufflePools()
    return key
end
function moonsx:RemoveCustomTexture(key)
    if not key or not self.db or not self.db.customTextures[key] then
        return false
    end
    self.db.customTextures[key] = nil
    self.textures[key] = nil
    if self.db.selectedTexture == key then
        self.db.selectedTexture = self:GetDefaultTextureKey()
    end
    self:ResetShufflePools()
    return true
end
function moonsx:AddCustomSound(params)
    if not self.db then
        return nil, "数据库未就绪"
    end
    local displayName = Trim(params.displayName)
    if displayName == "" then
        return nil, "请填写显示名称"
    end
    local path = NormalizePath(params.path or params.fileName, self.MEDIA_MUSIC, "ogg")
    if not path then
        return nil, "请填写音频文件名（.ogg 放在 Media\\Music）"
    end
    local key = params.key and Trim(params.key) ~= "" and MakeKey(params.key) or MakeKey(displayName)
    if self.builtInSoundKeys[key] then
        key = "custom_" .. key
    end
    key = UniqueKey(key, self.db.customSounds, displayName)
    local entry = {
        path = path,
        displayName = displayName
    }
    self.db.customSounds[key] = entry
    local runtime = {}
    for k, v in pairs(entry) do
        runtime[k] = v
    end
    runtime.custom = true
    self.sounds[key] = runtime
    if self.textures[key] then
        self.textures[key].sound = key
        if self.db.customTextures[key] then
            self.db.customTextures[key].sound = key
        end
    end
    self.db.selectedSound = key
    self:ResetShufflePools()
    return key
end
function moonsx:RemoveCustomSound(key)
    if not key or not self.db or not self.db.customSounds[key] then
        return false
    end
    self.db.customSounds[key] = nil
    self.sounds[key] = nil
    if self.db.selectedSound == key then
        self.db.selectedSound = self:GetDefaultSoundKey()
    end
    self:ResetShufflePools()
    return true
end
function moonsx:GetCustomTextureItems()
    return self:GetMediaItems(self.db and self.db.customTextures)
end
function moonsx:GetCustomSoundItems()
    return self:GetMediaItems(self.db and self.db.customSounds)
end
