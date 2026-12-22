@echo off
title Trabalhador do Lio
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0trabalhador.ps1" %*
pause
