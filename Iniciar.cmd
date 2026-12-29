@echo off
setlocal
cd /d "%~dp0"
set "RUNTIME=node"
where node >nul 2>&1
if errorlevel 1 (
  set "RUNTIME=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe"
  if not exist "%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe" (
    echo Se necesita Node.js 24 para iniciar la demo. Consulta README.md.
    pause
    exit /b 1
  )
)
"%RUNTIME%" iniciar.mjs
if errorlevel 1 pause
