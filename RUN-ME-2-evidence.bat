@echo off
title STEP 2 - Evidence (FA23-BSE-019)
mode con: cols=150 lines=45
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0steps\evidence.ps1"
pause
