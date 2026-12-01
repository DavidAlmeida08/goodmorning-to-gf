# Move to the script's own directory
Set-Location $PSScriptRoot

# Install Python
if (-not (python --version 2>$null)) {
    Write-Host "Python not found. Installing Python 3.13 via winget..."
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "winget not found. Please install Python 3.13 manually from https://www.python.org/downloads/ and re-run setup."
        pause
        exit 1
    }

    winget install --id Python.Python.3.13 --exact --silent --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { Write-Host "`nSetup failed. Check the messages above."; pause; exit 1 }

    # Refresh PATH so the newly installed Python is available in this session
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")

    $userPython = "$env:LocalAppData\Programs\Python\Python313\python.exe"
    if (Test-Path $userPython) {
        $pythonCmd = $userPython
    } elseif (python --version 2>$null) {
        $pythonCmd = "python"
    } else {
        Write-Host "`nPython was installed, but could not be located. Please re-run setup."
        pause
        exit 1
    }
} else {
    Write-Host "Python already installed."
    $pythonCmd = "python"
}

# Create .venv
if (-not (Test-Path ".venv")) {
    Write-Host "Creating virtual environment..."
    & $pythonCmd -m venv .venv
    if ($LASTEXITCODE -ne 0) { Write-Host "`nSetup failed. Check the messages above."; pause; exit 1 }
}

# Install dependencies
Write-Host "Installing dependencies..."
& .venv\Scripts\python.exe -m pip install -r requirements.txt
if ($LASTEXITCODE -ne 0) { Write-Host "`nSetup failed. Check the messages above."; pause; exit 1 }

# Install Chromium
Write-Host "Downloading Chromium for Playwright..."
& .venv\Scripts\python.exe -m playwright install chromium
if ($LASTEXITCODE -ne 0) { Write-Host "`nSetup failed. Check the messages above."; pause; exit 1 }

# Login
Write-Host "Login..."
& .venv\Scripts\python.exe -m gmgf --login
if ($LASTEXITCODE -ne 0) { Write-Host "`nSetup failed. Check the messages above."; pause; exit 1 }

# Set up env variables
Write-Host ""
$whatsappPhone = Read-Host "Enter target phone number"
$maxDelaySeconds = Read-Host "Enter max delay"

"WHATSAPP_PHONE=$whatsappPhone`nMAX_DELAY_SECONDS=$maxDelaySeconds" | Set-Content .env

# Create messages.txt
if (-not (Test-Path "messages.txt")) {
    @"
Good morning my love! ❤️
Good morning beautiful! Hope you have an amazing day 😊
Rise and shine! Thinking of you ☀️
"@ | Set-Content messages.txt -Encoding UTF8
    Write-Host ""
    Write-Host "A messages.txt file was created with example messages."
    Write-Host "Edit it now — one message per line. Close Notepad when done."
    Start-Process notepad.exe -ArgumentList "messages.txt" -Wait
} else {
    Write-Host "messages.txt already exists, skipping."
}

# Schedule task
$pythonExe = "$PSScriptRoot\.venv\Scripts\python.exe"
$logFile   = "$PSScriptRoot\task.log"
while ($true) {
    $scheduleTime = Read-Host "Enter schedule time in 24h HH:MM format (e.g., 09:00 or 14:30)"

    if ($scheduleTime -notmatch '^\d{2}:\d{2}$') {
        Write-Host "Invalid format. Please use HH:MM (e.g., 09:00)."
        continue
    }

    try {
        $action = New-ScheduledTaskAction `
                        -Execute "powershell.exe" `
                        -Argument "-NoProfile -ExecutionPolicy Bypass -Command `"& '$pythonExe' -m gmgf *> '$logFile'`"" `
                        -WorkingDirectory $PSScriptRoot
        $trigger = New-ScheduledTaskTrigger -Daily -At $scheduleTime
        $settings = New-ScheduledTaskSettingsSet `
                        -AllowStartIfOnBatteries `
                        -DontStopIfGoingOnBatteries `
                        -StartWhenAvailable `
                        -WakeToRun

        Register-ScheduledTask `
            -TaskName "GMGF_Automation" `
            -Action $action `
            -Trigger $trigger `
            -Settings $settings `
            -Force | Out-Null

        break
    } catch {
        Write-Host "Failed to create task: $_"
        Write-Host "Please use HH:MM (e.g., 09:00)."
    }
}

Write-Host "`nRunning final health check..."
& $pythonExe -m gmgf --doctor

Write-Host "`nSetup complete."
pause
