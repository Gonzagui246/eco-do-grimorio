@echo off
chcp 65001 >nul
cd /d "%~dp0"
rem 1) Electron baixado a mao (pasta electron\electron.exe) - nao precisa de internet
if exist "electron\electron.exe" (start "" "electron\electron.exe" "%~dp0." & exit /b 0)
rem 2) Electron instalado pelo npm
if exist "node_modules\electron\dist\electron.exe" (start "" "node_modules\electron\dist\electron.exe" "%~dp0." & exit /b 0)
echo Electron nao encontrado.
echo.
echo Baixe pelo navegador o arquivo electron-v??-win32-x64.zip em:
echo   https://github.com/electron/electron/releases
echo e extraia o conteudo dentro de uma pasta chamada "electron" aqui:
echo   %~dp0electron\electron.exe
echo.
pause
