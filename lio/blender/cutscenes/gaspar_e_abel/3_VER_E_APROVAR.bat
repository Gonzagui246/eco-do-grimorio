@echo off
chcp 65001 >nul
cd /d "%~dp0"
if exist venv\ok goto roda
py -3.13 -V >nul 2>nul || (echo Falta o Python 3.13. Instale por python.org/downloads e abra de novo. & pause & exit /b)
echo Preparando pela primeira vez, alguns minutos...
py -3.13 -m venv venv && venv\Scripts\python -m pip install -q bpy==5.3.1 numpy OpenEXR opencv-python-headless imageio-ffmpeg && echo ok>venv\ok
if not exist venv\ok (echo A preparacao falhou. Mande uma foto desta janela para o Claude. & pause & exit /b)
:roda
venv\Scripts\python -X utf8 fabrica.py aprova
pause
