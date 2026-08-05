@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "LUA_DEV=C:\Program Files (x86)\Lua\5.1"

if exist "%~dp0tools\luacheck\luacheck.bat" (
  echo [moonsx] luacheck Src ...
  call "%~dp0tools\luacheck\luacheck.bat" Src
  exit /b %ERRORLEVEL%
)

set "LUACHECK="
where luacheck >nul 2>&1 && set "LUACHECK=luacheck"
if not defined LUACHECK if exist "%~dp0tools\luacheck\luacheck.exe" set "LUACHECK=%~dp0tools\luacheck\luacheck.exe"

if not defined LUACHECK (
  echo [moonsx] 未找到 luacheck。
  echo 请保留 tools\luacheck\，或安装: luarocks install luacheck
  exit /b 1
)

echo [moonsx] luacheck Src ...
"%LUACHECK%" Src
exit /b %ERRORLEVEL%
