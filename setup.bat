@echo off
cd /d "%~dp0"

:: Install python
python --version >nul 2>&1
if errorlevel 1 (
    echo Python not found. Downloading and installing Python 3.13...
    curl -s -o "%TEMP%\python-installer.exe" "https://python.org"
    start /wait "" "%TEMP%\python-installer.exe" /quiet InstallAllUsers=0 PrependPath=1 Include_test=0
    del "%TEMP%\python-installer.exe"
    
    :: Point directly to the newly installed Python executable
    set "PYTHON_CMD=%LocalAppData%\Programs\Python\Python313\python.exe"
) else (
    echo Python already installed
    set "PYTHON_CMD=python"
)

:: Create .venv using the explicit Python path
if not exist .venv (
    echo Creating virtual environment...
    "%PYTHON_CMD%" -m venv .venv
    if errorlevel 1 goto error
)

:: Install dependencies
echo Installing dependencies...
.venv\Scripts\python.exe -m pip install -r requirements.txt
if errorlevel 1 goto error

:: Install Chromium
echo Downloading Chromium for Playwright...
.venv\Scripts\python.exe -m playwright install chromium
if errorlevel 1 goto error

:: Login 
echo Login...
.venv\Scripts\python.exe -m gmgf --login
if errorlevel 1 goto error

:: Set up env variables
echo.
set /p WHATSAPP_PHONE="Enter target phone number: "
set /p MAX_DELAY_SECONDS="Enter max delay: "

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
