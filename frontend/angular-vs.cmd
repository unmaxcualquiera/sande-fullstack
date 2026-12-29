@echo off
setlocal
cd /d "%~dp0"
set "localRuntime=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies"
where node.exe >nul 2>&1
if errorlevel 1 if exist "%localRuntime%\node\bin\node.exe" set "PATH=%localRuntime%\node\bin;%PATH%"
where node.exe >nul 2>&1
if errorlevel 1 (
  echo Instala Node.js 24 para ejecutar Angular.
  exit /b 1
)
if not exist "node_modules\@angular\cli\bin\ng.js" (
  call :preparar
  if errorlevel 1 exit /b 1
)
if /i "%~1"=="serve" (
  node node_modules\@angular\cli\bin\ng.js serve --host 127.0.0.1 --port 4202 --proxy-config proxy.vs.json %2
  exit /b
)
if /i "%~1"=="build" (
  node node_modules\@angular\cli\bin\ng.js build
  exit /b
)
exit /b 0
:preparar
where pnpm.cmd >nul 2>&1
if not errorlevel 1 (
  call pnpm.cmd install --frozen-lockfile
  exit /b
)
if exist "%localRuntime%\bin\fallback\pnpm.cmd" (
  call "%localRuntime%\bin\fallback\pnpm.cmd" install --frozen-lockfile
  exit /b
)
echo Instala pnpm 11 para restaurar las dependencias.
exit /b 1
