--[[
  Load moonsx under WoWMock. Returns the moonsx table.
  Usage: local moonsx = dofile("dev/load_addon.lua")
]]

local function script_dir()
    local src = debug.getinfo(1, "S").source
    if src:sub(1, 1) == "@" then
        src = src:sub(2)
    end
    return src:match("^(.*[\\/])") or "./"
end

local root = script_dir() .. ".."
-- Normalize separators for package.path
root = root:gsub("[\\/]+$", ""):gsub("/", "\\")

local function join(...)
    return table.concat({ ... }, "\\")
end

dofile(join(root, "dev", "wow_mock.lua"))

local tocPath = join(root, "moonsx.toc")
local files = {}
local f = assert(io.open(tocPath, "r"))
for line in f:lines() do
    line = line:gsub("%s+$", ""):gsub("^%s+", "")
    if line ~= "" and not line:match("^##") and not line:match("^#") then
        line = line:gsub("/", "\\")
        table.insert(files, line)
    end
end
f:close()

for _, rel in ipairs(files) do
    local path = join(root, rel)
    local chunk, err = loadfile(path)
    if not chunk then
        error("Failed to load " .. path .. ": " .. tostring(err))
    end
    chunk()
end

if not moonsx then
    error("moonsx global missing after load")
end

return moonsx
