@echo off
cd /d "%~dp0"

if not exist .venv (
    echo Creating virtual environment...
    python -m venv .venv
    if errorlevel 1 goto error
)

echo Installing dependencies...
.venv\Scripts\python.exe -m pip install -r requirements.txt
if errorlevel 1 goto error

echo Downloading Chromium for Playwright...
.venv\Scripts\python.exe -m playwright install chromium
if errorlevel 1 goto error

echo Login...
python -m gmgf --login
if errorlevel 1 goto error

echo.
echo Setup complete. Next step: python -m gmgf --login 
pause
exit /b 0

:error
echo.
echo Setup failed. Check the messages above.
pause
exit /b 1