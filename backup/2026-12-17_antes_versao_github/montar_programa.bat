@echo off
chcp 65001 >nul
cd /d "%~dp0"
rem Monta o jogo como programa portatil: pasta "Eco do Grimorio" com "Eco do Grimorio.exe"
if not exist "electron\electron.exe" (echo Falta a pasta electron com electron.exe. Veja o LEIA-ME.& pause & exit /b 1)
set "D=%~dp0programa\Eco do Grimorio"
if exist "%D%" rmdir /s /q "%D%"
echo Copiando o Electron...
xcopy "electron" "%D%\" /e /i /q /y >nul
if exist "%D%\resources\default_app.asar" del /q "%D%\resources\default_app.asar"
echo Copiando o jogo...
mkdir "%D%\resources\app" 2>nul
copy /y main.js "%D%\resources\app\" >nul
copy /y package.json "%D%\resources\app\" >nul
copy /y index.html "%D%\resources\app\" >nul
xcopy "vendor" "%D%\resources\app\vendor\" /e /i /q /y >nul
xcopy "models" "%D%\resources\app\models\" /e /i /q /y >nul
ren "%D%\electron.exe" "Eco do Grimorio.exe"
echo Criando atalho na area de trabalho...
powershell -NoProfile -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\Eco do Grimorio.lnk');$s.TargetPath='%D%\Eco do Grimorio.exe';$s.WorkingDirectory='%D%';$s.Save()"
echo.
echo Pronto! O jogo esta em:
echo   %D%\Eco do Grimorio.exe
echo e ha um atalho na area de trabalho. Rode este arquivo de novo sempre que o jogo for atualizado.
start "" "%D%"
pause
