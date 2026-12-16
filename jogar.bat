@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "PY="
for /d %%D in ("C:\Program Files\Blender Foundation\Blender*") do for /d %%V in ("%%D\*") do if exist "%%V\python\bin\python.exe" set "PY=%%V\python\bin\python.exe"
where python >nul 2>&1 && if not defined PY set "PY=python"
if not defined PY (echo Sem Python: abrindo direto no navegador.& start "" "%~dp0index.html" & exit /b 0)
echo No PC:     http://localhost:8080
echo No iPhone (mesma rede Wi-Fi), use um destes enderecos:
powershell -NoProfile -Command "Get-NetIPAddress -AddressFamily IPv4 | ?{$_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.*'} | %%{'   http://'+$_.IPAddress+':8080'}"
echo Feche esta janela para desligar o jogo.
start "" http://localhost:8080
"%PY%" -m http.server 8080 --bind 0.0.0.0
