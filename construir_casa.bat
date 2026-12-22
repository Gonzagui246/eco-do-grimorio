@echo off
rem Refaz a casa do Lio no Blender (uns 20 minutos). Na primeira vez baixa as texturas do Poly Haven (gratuitas, CC0).
set "BLENDER="
for %%P in ("C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" "D:\Jogo Mago\Ferramentas\blender\blender.exe") do if not defined BLENDER if exist %%P set "BLENDER=%%~P"
if not defined BLENDER set "BLENDER=blender"
"%BLENDER%" --background --python "%~dp0lio\blender\casa\baixa_polyhaven.py"
"%BLENDER%" --background --python "%~dp0lio\blender\casa\exporta.py" -- %*
pause
