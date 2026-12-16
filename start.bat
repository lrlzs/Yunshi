@echo off
setlocal
cd /d "%~dp0"
title Yunshi - Local Preview

set "NODE_EXE="
where node >nul 2>nul && set "NODE_EXE=node"
if not defined NODE_EXE if exist "%USERPROFILE%\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\node\bin\node.exe" set "NODE_EXE=%USERPROFILE%\.dsh\dsh-runtimes\dsh-primary-runtime\dependencies\node\bin\node.exe"
if not defined NODE_EXE if exist "%ProgramFiles%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles%\nodejs\node.exe"
if not defined NODE_EXE if exist "%LOCALAPPDATA%\Programs\nodejs\node.exe" set "NODE_EXE=%LOCALAPPDATA%\Programs\nodejs\node.exe"

if not defined NODE_EXE (
  echo.
  echo Node.js was not found.
  echo Install Node.js 18 or newer from https://nodejs.org/ and try again.
  echo.
  pause
  exit /b 1
)

if /i "%YUNSHI_NO_BROWSER%"=="1" goto run

rem If the server is already running, just open the browser.
powershell -NoProfile -Command "try { $r = Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:8787/api/health' -TimeoutSec 2; if ($r.StatusCode -eq 200) { exit 0 } } catch {}; exit 1" >nul 2>nul
if not errorlevel 1 (
  start "" "http://localhost:8787"
  exit /b 0
)

start "" "http://localhost:8787"

:run
echo.
echo Starting Yunshi...
echo URL: http://localhost:8787
echo Close this window or press Ctrl+C to stop the server.
echo.
"%NODE_EXE%" server.mjs
echo.
echo Server stopped.
pause
