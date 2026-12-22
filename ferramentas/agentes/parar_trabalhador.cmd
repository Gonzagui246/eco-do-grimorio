@echo off
rem Pede ao trabalhador que termine depois da tarefa atual.
echo parar> "%~dp0..\..\tarefas\parar.txt"
echo Ele para assim que terminar a tarefa atual.
timeout /t 5 >nul
