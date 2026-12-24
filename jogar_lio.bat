@echo off
rem Abre "Lio - A Verdade Esquecida". Em PC com video integrado, use: jogar_lio.bat leve
set "SUFIXO="
call "%~dp0lio\achar_godot.bat"
set "MODO="
if /i "%~1"=="leve" set "MODO=--rendering-method gl_compatibility"
start "" "%GODOT%" %MODO% --path "%~dp0lio"
