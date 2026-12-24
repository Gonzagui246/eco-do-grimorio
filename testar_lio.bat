@echo off
rem Joga sozinho, sem janela, e mostra OK ou FALHOU em cada item das etapas 1 e 2 e da casa.
set "SUFIXO=_console"
call "%~dp0lio\achar_godot.bat"
"%GODOT%" --headless --fixed-fps 60 --path "%~dp0lio" res://scenes/environments/PatioTeste.tscn -- --teste
"%GODOT%" --headless --fixed-fps 60 --path "%~dp0lio" -- --teste
pause
