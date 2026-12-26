@echo off
rem Dois cliques: o capitulo 1 inteiro, desde a lenha. Escolha "Novo jogo"; na volta, "Continuar".
rem Nao mexe na sua partida: com uma opcao depois de "--", o jogo grava na pasta dos testes (progresso.gd).
set "SUFIXO="
call "%~dp0lio\achar_godot.bat"
start "" "%GODOT%" --path "%~dp0lio" -- --capitulo
