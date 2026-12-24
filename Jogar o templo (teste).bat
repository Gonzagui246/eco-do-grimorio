@echo off
rem Dois cliques: abre o Lio no templo do capitulo 1 (comeca na subida da montanha), para testar. Nao mexe na sua partida.
set "SUFIXO="
call "%~dp0lio\achar_godot.bat"
start "" "%GODOT%" --path "%~dp0lio" -- --etapa=15
