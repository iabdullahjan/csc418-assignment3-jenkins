@echo off
title DIAG (FA23-BSE-019)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0steps\diag.ps1"
pause
