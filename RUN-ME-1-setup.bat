@echo off
title STEP 1 - Setup (FA23-BSE-019)
mode con: cols=150 lines=45
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0steps\setup.ps1"
pause
