@echo off
chcp 65001 >nul
cd /d "%~dp0"
where node >nul 2>&1 || (echo Node.js nao encontrado. Instale a versao LTS em https://nodejs.org e rode de novo.& pause & exit /b 1)
echo === Instalando ferramentas (so na primeira vez) ===
call npm install || (pause & exit /b 1)
echo === Gerando o instalador ===
call npx electron-builder --win nsis || (pause & exit /b 1)
echo.
echo Pronto! O instalador esta na pasta dist (Eco do Grimorio Setup *.exe).
start "" "%~dp0dist"
pause
