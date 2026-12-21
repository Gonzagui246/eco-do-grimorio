@echo off
rem Procura o Godot 4.8 nos lugares conhecidos e guarda o caminho em GODOT.
set "GODOT="
for %%P in (
  "C:\Claude - Jogo\Godot\Godot_v4.8-stable_win64%SUFIXO%.exe"
  "D:\Jogo Mago\Godot\Godot_v4.8-stable_win64%SUFIXO%.exe"
  "%~dp0..\..\Godot\Godot_v4.8-stable_win64%SUFIXO%.exe"
  "%~dp0..\Godot\Godot_v4.8-stable_win64%SUFIXO%.exe"
) do if not defined GODOT if exist %%P set "GODOT=%%~P"
if not defined GODOT for %%N in (godot.exe Godot_v4.8-stable_win64%SUFIXO%.exe Godot_v4.8-stable_win64.exe) do if not defined GODOT for %%F in ("%%~$PATH:N") do if exist "%%~F" set "GODOT=%%~F"
if not defined GODOT for /f "delims=" %%F in ('dir /b /s "D:\Jogo Mago\Godot_v4.8*win64%SUFIXO%.exe" "C:\Claude - Jogo\Godot_v4.8*win64%SUFIXO%.exe" 2^>nul') do if not defined GODOT set "GODOT=%%F"
if not defined GODOT (
  echo Nao achei o Godot 4.8. Arraste o Godot_v4.8-stable_win64.exe para esta janela e aperte Enter:
  set /p "GODOT="
)
set "GODOT=%GODOT:"=%"
rem na primeira vez, o Godot precisa importar o modelo e as texturas
if not exist "%~dp0.godot\imported" (
  echo Preparando os arquivos pela primeira vez, aguarde...
  "%GODOT%" --headless --path "%~dp0." --import
)
