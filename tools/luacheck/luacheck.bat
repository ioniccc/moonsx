@echo off
setlocal EnableExtensions
set "LUA_DEV=C:\Program Files (x86)\Lua\5.1"
set "LUA="
if exist "%LUA_DEV%\lua.exe" set "LUA=%LUA_DEV%\lua.exe"
if not defined LUA if exist "%~dp0..\lua\lua.exe" set "LUA=%~dp0..\lua\lua.exe"
if not defined LUA (
  where lua >nul 2>&1 && set "LUA=lua"
)
if not defined LUA (
  echo [moonsx] lua.exe not found for luacheck wrapper
  exit /b 1
)

set "HERE=%~dp0"
REM Prefer package dir (luacheck/init.lua) over any bare luacheck.lua
set "LUA_PATH=%HERE%?\init.lua;%HERE%?.lua;%LUA_DEV%\lua\?.lua;%LUA_DEV%\lua\?\init.lua;;"
set "LUA_CPATH=%LUA_DEV%\clibs\?.dll;%LUA_DEV%\clibs\?\?.dll;;"
"%LUA%" "%HERE%run.lua" %*
exit /b %ERRORLEVEL%
