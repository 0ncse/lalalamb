@echo off
setlocal
title StoryCards Studio - Windows 10 Build

pushd "%~dp0" >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Could not switch to the script folder: "%~dp0"
  pause
  exit /b 1
)

echo ==================================================
echo   StoryCards Studio - Windows 10 Build
echo ==================================================
echo Working folder: "%CD%"
echo.

where node >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Node.js was not found on your PATH.
  echo Please install Node.js LTS ^(v20 or newer^) from https://nodejs.org/ and try again.
  goto :fail
)

where npm >nul 2>nul
if errorlevel 1 (
  echo [ERROR] npm was not found on your PATH.
  echo Please reinstall Node.js LTS from https://nodejs.org/ and try again.
  goto :fail
)

echo Detecting Node.js version...
call node -v
if errorlevel 1 (
  echo [ERROR] Node.js failed to run. Please reinstall Node.js LTS from https://nodejs.org/ and try again.
  goto :fail
)
call node -e "process.exit(parseInt(process.versions.node, 10) >= 18 ? 0 : 1)"
if errorlevel 1 (
  echo [ERROR] Node.js v18 or newer is required.
  echo Please update Node.js LTS from https://nodejs.org/ and try again.
  goto :fail
)

if not exist "package.json" (
  echo [ERROR] "package.json" was not found in "%CD%".
  echo Please extract the full project ZIP before running this script.
  goto :fail
)

REM Isolate build environment from machine-wide overrides inside setlocal
set "ELECTRON_SKIP_BINARY_DOWNLOAD="
set "ELECTRON_OVERRIDE_DIST_PATH="
set "CSC_IDENTITY_AUTO_DISCOVERY=false"
set "NODE_OPTIONS=--max-old-space-size=2048"

REM If an earlier interrupted install left a broken electron folder, clear it before npm install
if exist "node_modules\electron" if not exist "node_modules\electron\install.js" (
  echo Cleaning incomplete Electron folder before installing dependencies...
  rmdir /s /q "node_modules\electron"
)
if exist "node_modules\electron" if not exist "node_modules\electron\package.json" (
  echo Cleaning incomplete Electron folder before installing dependencies...
  rmdir /s /q "node_modules\electron"
)

echo [1/3] Installing dependencies...
call npm install --no-audit --no-fund --foreground-scripts --ignore-scripts=false
if errorlevel 1 (
  echo.
  echo [ERROR] npm install failed. Check your internet connection or the error above.
  goto :fail
)

call :check_electron_ok
if not errorlevel 1 goto :electron_ready

echo.
echo [2/3] Repairing Electron runtime ^(bypassing any damaged local download cache^)...
set "force_no_cache=true"
if exist "node_modules\electron\dist" rmdir /s /q "node_modules\electron\dist"
if exist "node_modules\electron\path.txt" del /f /q "node_modules\electron\path.txt" >nul 2>nul

if exist "node_modules\electron\install.js" call node "node_modules\electron\install.js"
call :check_electron_ok
if not errorlevel 1 goto :electron_ready

echo Reinstalling Electron package cleanly...
if exist "node_modules\electron" rmdir /s /q "node_modules\electron"
call npm install --no-audit --no-fund --foreground-scripts --ignore-scripts=false
if errorlevel 1 (
  echo [ERROR] Failed to reinstall Electron dependencies.
  goto :fail
)

call :check_electron_ok
if not errorlevel 1 goto :electron_ready

if exist "node_modules\electron\install.js" call node "node_modules\electron\install.js"
call :check_electron_ok
if not errorlevel 1 goto :electron_ready

echo.
echo [ERROR] Electron runtime could not be verified ^(dist\electron.exe or icudtl.dat missing^).
echo Please check your internet connection, Windows Defender / antivirus exclusions, or free disk space, then run again.
goto :fail

:electron_ready
echo [2/3] Electron runtime verified.

echo.
echo [3/3] Building Windows installer and portable .exe...
call npm run build:win
if errorlevel 1 (
  echo.
  echo [ERROR] Windows build failed.
  echo If "dist" files are locked, close StoryCards Studio and run this script again.
  goto :fail
)

if not exist "dist\*.exe" (
  echo.
  echo [ERROR] Build finished but no .exe files were found in "%CD%\dist\".
  goto :fail
)

echo.
echo ==================================================
echo   Build complete! Your Windows .exe files are in:
echo   "%CD%\dist\"
echo ==================================================
popd
pause
exit /b 0

:check_electron_ok
if not exist "node_modules\electron\dist\electron.exe" exit /b 1
if not exist "node_modules\electron\dist\icudtl.dat" exit /b 1
if not exist "node_modules\electron\path.txt" exit /b 1
exit /b 0

:fail
echo.
popd
pause
exit /b 1
