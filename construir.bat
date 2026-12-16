@echo off
chcp 65001 >nul
cd /d "%~dp0"
set "BL=C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
if not exist "%BL%" for /d %%D in ("C:\Program Files\Blender Foundation\Blender*") do if exist "%%D\blender.exe" set "BL=%%D\blender.exe"
if not exist "%BL%" (echo Blender nao encontrado. Edite a linha BL neste arquivo.& pause & exit /b 1)
echo Usando %BL%
for %%F in (blender\*.py) do (
  echo === Gerando %%~nF ===
  "%BL%" --background --python "%%F" 2>&1 | findstr /C:"OK " /C:"Error" /C:"Traceback"
)
echo.
echo Modelos prontos na pasta models. Rode jogar.bat para jogar.
pause
