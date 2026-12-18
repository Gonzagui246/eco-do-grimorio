@echo off
rem Teste automatico da Missao 01: joga sozinho, sem abrir janela, e mostra OK ou FALHOU em cada item.
"C:\Claude - Jogo\Godot\Godot_v4.8-stable_win64_console.exe" --headless --fixed-fps 60 --path "%~dp0godot" -- --teste
pause
