@echo off
rem Dois cliques: prepara este PC para a equipe do Lio. Pode rodar de novo quando quiser.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0preparar_pc.ps1" %*
pause
