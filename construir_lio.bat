@echo off
rem Refaz o Lio e o cajado no Blender (uns 15 minutos). Opcoes: construir_lio.bat --rascunho  ou  --so-animacao
set "BLENDER="
for %%P in ("C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" "D:\Jogo Mago\Ferramentas\blender\blender.exe") do if not defined BLENDER if exist %%P set "BLENDER=%%~P"
if not defined BLENDER set "BLENDER=blender"
"%BLENDER%" --background --python "%~dp0lio\blender\lio.py" -- %*
if not "%~1"=="--so-animacao" "%BLENDER%" --background --python "%~dp0lio\blender\cajado.py" -- %*
pause
