@echo off
setlocal EnableExtensions
cd /d "%~dp0..\.."

if exist "%~dp0VERSION" (
  set /p VERSION=<"%~dp0VERSION"
) else (
  set "VERSION=1.3"
)
set "NAME=moonsx"
set "OUTDIR=dist"
set "STAGING=%OUTDIR%\%NAME%"
set "ZIP=%OUTDIR%\%NAME%-%VERSION%.zip"

echo Packing %NAME% %VERSION% ...

for %%F in (
  "moonsx.toc"
  "moonsx.tga"
  "README.txt"
  "Media\Textures\pedro.tga"
  "Media\Textures\sailormoon.tga"
  "Media\Textures\supermarket.tga"
  "Media\Textures\wukong.tga"
  "Media\Music\pedro.ogg"
  "Media\Music\sailormoon.ogg"
  "Media\Music\nightdance.ogg"
  "Media\Music\wukong.ogg"
) do (
  if not exist %%~F (
    echo ERROR: missing %%~F
    exit /b 1
  )
)

if exist "%STAGING%" rmdir /s /q "%STAGING%"
if exist "%ZIP%" del /f /q "%ZIP%"
mkdir "%STAGING%" 2>nul
mkdir "%STAGING%\Src" 2>nul
mkdir "%STAGING%\Src\UI" 2>nul
mkdir "%STAGING%\Media\Textures" 2>nul
mkdir "%STAGING%\Media\Music" 2>nul

copy /y "moonsx.toc" "%STAGING%\" >nul
copy /y "moonsx.tga" "%STAGING%\" >nul
copy /y "README.txt" "%STAGING%\" >nul

xcopy /y /q "Src\*.lua" "%STAGING%\Src\" >nul
xcopy /y /q "Src\UI\*.lua" "%STAGING%\Src\UI\" >nul

copy /y "Media\Textures\pedro.tga" "%STAGING%\Media\Textures\" >nul
copy /y "Media\Textures\sailormoon.tga" "%STAGING%\Media\Textures\" >nul
copy /y "Media\Textures\supermarket.tga" "%STAGING%\Media\Textures\" >nul
copy /y "Media\Textures\wukong.tga" "%STAGING%\Media\Textures\" >nul

copy /y "Media\Music\pedro.ogg" "%STAGING%\Media\Music\" >nul
copy /y "Media\Music\sailormoon.ogg" "%STAGING%\Media\Music\" >nul
copy /y "Media\Music\nightdance.ogg" "%STAGING%\Media\Music\" >nul
copy /y "Media\Music\wukong.ogg" "%STAGING%\Media\Music\" >nul

powershell -NoProfile -Command ^
  "Compress-Archive -Path '%STAGING%' -DestinationPath '%ZIP%' -Force"

if not exist "%ZIP%" (
  echo ERROR: zip not created
  exit /b 1
)

for %%A in ("%ZIP%") do echo Created: %%~fA  (%%~zA bytes)
rmdir /s /q "%STAGING%"
endlocal
