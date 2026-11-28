@echo off
cd /d "%~dp0"

:: Create .venv
if not exist .venv (
    echo Creating virtual environment...
    python -m venv .venv
    if errorlevel 1 goto error
)

:: Install dependencies
echo Installing dependencies...
.venv\Scripts\python.exe -m pip install -r requirements.txt
if errorlevel 1 goto error

:: Intall Chromium
echo Downloading Chromium for Playwright...
.venv\Scripts\python.exe -m playwright install chromium
if errorlevel 1 goto error

:: Login
echo Login...
python -m gmgf --login
if errorlevel 1 goto error

:: Set up env varibles
@echo off
set /p WHATSAPP_PHONE="Enter target phone number: "
set /p MAX_DELAY_SECONDS="Enter max delay: "

@echo off
(
    echo WHATSAPP_PHONE=%WHATSAPP_PHONE%
    echo MAX_DELAY_SECONDS=%MAX_DELAY_SECONDS%
)> .env

:: Setup complete
echo.
echo Setup complete.
pause
exit /b 0

:: Error
:error
echo.
echo Setup failed. Check the messages above.
pause
exit /b 1