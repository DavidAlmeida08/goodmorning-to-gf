# goodmorning-to-gf (`gmgf`)

Automates sending a daily WhatsApp message via WhatsApp Web and Playwright.

## Features

- **Persistent WhatsApp Web session** (`profile/`) — scan the QR code once.
- **Message rotation** (`messages.txt`) — picks a random line and avoids repeating the last sent message.
- **Natural timing** — optional random delay before sending (`MAX_DELAY_SECONDS`) and key-by-key typing pauses.
- **Once-per-day guard** (`state.json`) — prevents sending more than once on the same day.
- **Automated Windows setup** — installs Python 3.13 (via `winget` if missing), creates `.venv`, installs dependencies and Chromium, configures `.env` and `messages.txt`, logs in, and registers a daily Windows Scheduled Task (`GMGF_Automation`).
- **Self-healing diagnostics** (`--doctor`) — checks and repairs `.env`, `messages.txt`, `state.json`, Chromium, browser profile, and network connectivity.

## Quick Start (Windows)

1. Extract or clone this repository to a **permanent folder** (the Windows Scheduled Task points to this location).
2. Double-click `installer_win.bat` (this launches `setup.ps1`).
3. Follow the on-screen prompts:
   - Scan the WhatsApp Web QR code in the browser window, wait for your chats to load, then press **Enter** in the terminal.
   - Enter the target phone number (include the country code, e.g. `351912345678`).
   - Enter the max random delay in seconds (e.g. `0` to send immediately, or `600` for up to 10 minutes).
   - Edit `messages.txt` in Notepad (one message per line) and close Notepad when finished.
   - Enter the daily schedule time in 24-hour `HH:MM` format (e.g. `09:00`).

At the end of setup, a final health check (`--doctor`) runs automatically.

## CLI Usage

Run commands from the project root using the virtual environment's Python:

```powershell
# Send today's message (skips if already sent today)
.venv\Scripts\python.exe -m gmgf

# Scan the WhatsApp Web QR code and save the session
.venv\Scripts\python.exe -m gmgf --login

# Type a message without sending it (skips delay and daily limit)
.venv\Scripts\python.exe -m gmgf --dry-run

# Run diagnostics and auto-repair common issues
.venv\Scripts\python.exe -m gmgf --doctor
```

## Project Files

| File / Folder | Purpose |
| --- | --- |
| `installer_win.bat` | Windows entry point that runs `setup.ps1` |
| `setup.ps1` | Full Windows installer and Task Scheduler setup |
| `gmgf/` | Main Python package (`__main__.py`, `gmgf.py`, `config.py`, `doctor.py`) |
| `.env` | Stores `WHATSAPP_PHONE` and `MAX_DELAY_SECONDS` |
| `messages.txt` | Pool of messages, one per line |
| `state.json` | Tracks `last_sent_date` and `last_message` |
| `profile/` | Persistent Chromium browser profile with WhatsApp session |
| `task.log` | Output log from the `GMGF_Automation` scheduled task |

## License

See [LICENSE](LICENSE).
