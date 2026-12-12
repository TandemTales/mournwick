@echo off
setlocal
cd /d "%~dp0"
where.exe node.exe >nul 2>nul
if errorlevel 1 (
  echo Install Node.js 20 or newer to use this local launcher.
  echo You can also serve the site folder with any static HTTP server.
  pause
  exit /b 1
)
node.exe tools\serve.mjs 8811 --open
if errorlevel 1 pause
