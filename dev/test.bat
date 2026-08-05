@echo off
setlocal EnableExtensions
cd /d "%~dp0.."

set "LUA_DEV=C:\Program Files (x86)\Lua\5.1"
set "LUA="
if exist "%LUA_DEV%\lua.exe" set "LUA=%LUA_DEV%\lua.exe"
if not defined LUA if exist "%~dp0..\tools\lua\lua.exe" set "LUA=%~dp0..\tools\lua\lua.exe"
if not defined LUA (
  where lua >nul 2>&1 && for /f "delims=" %%I in ('where lua') do set "LUA=%%I" & goto :have_lua
)
:have_lua

if not defined LUA (
  echo [moonsx] 未找到 lua.exe ^(需要 Lua 5.1^)。
  echo 可用 winget: winget install -e --id rjpcomputing.luaforwindows
  echo 或把 lua.exe 放到 tools\lua\
  exit /b 1
)

echo [moonsx] running tests with "%LUA%" ...
"%LUA%" "%~dp0run_tests.lua"
exit /b %ERRORLEVEL%
