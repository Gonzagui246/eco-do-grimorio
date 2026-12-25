@echo off
rem Dois cliques: abre o Lio direto na carvoaria do capitulo 1, para testar. Nao mexe na sua partida.
set "SUFIXO="
call "%~dp0lio\achar_godot.bat"
start "" "%GODOT%" --path "%~dp0lio" -- --etapa=14
