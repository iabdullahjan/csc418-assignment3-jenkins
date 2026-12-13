@echo off
title DEMO-stop-agent (FA23-BSE-019)
mode con: cols=150 lines=45
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0steps\demo.ps1" stop-agent
pause
