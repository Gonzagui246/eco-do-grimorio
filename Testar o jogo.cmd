@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Teste do Eco do Grimorio
if not exist "node_modules\.bin\electron.cmd" (
  echo Instalando o Electron pela primeira vez...
  call npm install --no-audit --no-fund
)
echo Testando o jogo, aguarde uns segundos...
echo.
call "node_modules\.bin\electron.cmd" "ferramentas\teste_jogo.js"
echo.
echo O resultado tambem fica salvo em ultimo_teste.txt
pause
