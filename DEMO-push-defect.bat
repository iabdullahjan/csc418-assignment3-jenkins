@echo off
title DEMO-push-defect (FA23-BSE-019)
mode con: cols=150 lines=45
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0steps\demo.ps1" defect
pause
