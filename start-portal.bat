@echo off
title Assignment Submission Portal - port 5000
cd /d "%~dp0"
echo Starting the portal on http://localhost:5000 . Keep this window open.
".venv\Scripts\python.exe" app.py
pause
