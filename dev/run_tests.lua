--[[
  Minimal offline test runner for moonsx.
  Run: lua dev/run_tests.lua   (or test.bat)
]]

local function script_dir()
    local src = debug.getinfo(1, "S").source
    if src:sub(1, 1) == "@" then
        src = src:sub(2)
    end
    return src:match("^(.*[\\/])") or "./"
end

local root = script_dir()
root = root:gsub("[\\/]+$", "")

package.path = root .. "/?.lua;" .. root .. "/?/init.lua;" .. package.path

local passed = 0
local failed = 0
local errors = {}

local function assert_eq(actual, expected, msg)
    if actual ~= expected then
        error((msg or "assert_eq") .. string.format(": expected %s, got %s", tostring(expected), tostring(actual)), 2)
    end
end

local function assert_true(cond, msg)
    if not cond then
        error(msg or "assert_true failed", 2)
    end
end

local function assert_not_nil(v, msg)
    if v == nil then
        error(msg or "expected non-nil", 2)
    end
end

_G.Test = {
    assert_eq = assert_eq,
    assert_true = assert_true,
    assert_not_nil = assert_not_nil,
}

local function run_file(path)
    local name = path:match("([^\\/]+)$") or path
    local chunk, err = loadfile(path)
    if not chunk then
        failed = failed + 1
        table.insert(errors, name .. ": load error: " .. tostring(err))
        print("FAIL  " .. name .. " (load)")
        return
    end
    local ok, result = pcall(chunk)
    if not ok then
        failed = failed + 1
        table.insert(errors, name .. ": " .. tostring(result))
        print("FAIL  " .. name)
        print("      " .. tostring(result))
        return
    end
    if type(result) == "number" then
        passed = passed + result
    else
        passed = passed + 1
    end
    print("PASS  " .. name)
end

print("== moonsx offline tests ==")

-- Fresh addon load for shared environment; individual tests may reset db/mock
local moonsx = dofile(root .. "/load_addon.lua")
_G.moonsx = moonsx

-- Quiet PoT size notices during InitDb in offline tests
local _notify = moonsx.Notify
function moonsx:Notify(message, isError)
    if type(message) == "string" and message:find("非 2 的幂", 1, true) then
        return
    end
    return _notify(self, message, isError)
end

-- 跨平台列出 test_*.lua；按文件名排序保证顺序稳定
local isWindows = package.config:sub(1, 1) == "\\"
local tests_dir = root .. "/tests"
local list = {}
local cmd
if isWindows then
    cmd = 'dir /b "' .. tests_dir .. '\\test_*.lua" 2>nul'
else
    cmd = 'ls "' .. tests_dir .. '"/test_*.lua 2>/dev/null'
end
local pipe = io.popen(cmd)
if pipe then
    for line in pipe:lines() do
        if line and line ~= "" then
            -- Windows dir 输出文件名；Unix ls 输出完整路径，统一保留文件名
            table.insert(list, tests_dir .. "/" .. (line:gsub("^.*/", "")))
        end
    end
    pipe:close()
end
table.sort(list)

if #list == 0 then
    print("No tests found in " .. tests_dir)
    os.exit(1)
end

for _, path in ipairs(list) do
    -- Reset SavedVariables + mock between files
    moonsxDB = {}
    if WoWMock and WoWMock.reset then
        WoWMock.reset()
    end
    run_file(path)
end

print(string.format("== %d passed, %d failed ==", passed, failed))
if failed > 0 then
    for _, e in ipairs(errors) do
        print(" - " .. e)
    end
    os.exit(1)
end
os.exit(0)
