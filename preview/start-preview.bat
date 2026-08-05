@echo off
setlocal EnableExtensions
cd /d "%~dp0.."
set PORT=8899

echo.
echo  [moonsx] 清理占用端口的旧预览服务...
for /f "tokens=5" %%P in ('netstat -ano ^| findstr ":%PORT% " ^| findstr LISTENING') do (
  taskkill /F /PID %%P >nul 2>&1
)

echo  [moonsx] 启动预览服务...
echo  入口: http://127.0.0.1:%PORT%/preview/hub.html
echo  悟空: http://127.0.0.1:%PORT%/preview/wukong.html
echo  Pedro: http://127.0.0.1:%PORT%/preview/pedro.html
echo  关闭本窗口即停止服务。
echo.

start "" "http://127.0.0.1:%PORT%/preview/hub.html"
python -u -m http.server %PORT% --bind 127.0.0.1
if errorlevel 1 (
  echo.
  echo Python 启动失败。可直接双击 preview\pedro.html / supermarket.html 离线预览动画。
  pause
)
