@echo off
title Report Receiver - FA23-BSE-019 - port 5001
cd /d "%~dp0"
set "PATH=%LOCALAPPDATA%\Python\bin;%PATH%"
if not exist ".venv\Scripts\python.exe" (
    echo Creating Python virtual environment...
    python -m venv .venv
    ".venv\Scripts\python.exe" -m pip install --quiet -r requirements.txt
)
echo Starting the report receiver on 0.0.0.0:5001. Keep this window open.
".venv\Scripts\python.exe" receiver\receiver.py
pause
