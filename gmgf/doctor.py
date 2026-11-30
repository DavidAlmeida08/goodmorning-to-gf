import json
import os
from pathlib import Path
import subprocess
import sys
import urllib.request
import urllib.error
from .config import BASE_DIR, DEFAULT_ENV_TEMPLATE, DEFAULT_MESSAGES

class HealthStatus:
    OK = "OK"
    HEALED = "HEALED"
    WARNING = "WARNING"
    ERROR = "ERROR"


def check_messages(fix: bool = True) -> tuple[str, str]:
    """Check and repair messages.txt if missing or empty."""
    messages_file = BASE_DIR / "messages.txt"

    if not messages_file.exists():
        if fix:
            messages_file.write_text("\n".join(DEFAULT_MESSAGES) + "\n", encoding="utf-8")
            return HealthStatus.HEALED, f"messages.txt was automatically created with {len(DEFAULT_MESSAGES)} default messages."
        return HealthStatus.ERROR, "messages.txt not found."

    lines = [line.strip() for line in messages_file.read_text(encoding="utf-8").splitlines() if line.strip()]
    if not lines:
        if fix:
            messages_file.write_text("\n".join(DEFAULT_MESSAGES) + "\n", encoding="utf-8")
            return HealthStatus.HEALED, "messages.txt was empty and repopulated with default messages."
        return HealthStatus.ERROR, "messages.txt exists but contains no valid messages."

    return HealthStatus.OK, f"{len(lines)} message(s) loaded from messages.txt."


def check_env(fix: bool = True) -> tuple[str, str]:
    """Check if the .env file exists and has the required variables."""
    env_file = BASE_DIR / ".env"

    if not env_file.exists():
        if fix:
            env_file.write_text(DEFAULT_ENV_TEMPLATE, encoding="utf-8")
            return HealthStatus.WARNING, ".env was missing; template file created. Please set your target phone number!"
        return HealthStatus.ERROR, ".env not found."

    content = env_file.read_text(encoding="utf-8")
    env_vars = {}
    for line in content.splitlines():
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            env_vars[k.strip()] = v.strip()

    phone = env_vars.get("WHATSAPP_PHONE")
    if not phone:
        return HealthStatus.WARNING, "WHATSAPP_PHONE is empty or not set in .env."

    delay = env_vars.get("MAX_DELAY_SECONDS")
    if delay is not None:
        try:
            int(delay)
        except ValueError:
            return HealthStatus.WARNING, "MAX_DELAY_SECONDS in .env must be an integer."

    return HealthStatus.OK, f".env configured (Phone: {phone})."


def check_state(fix: bool = True) -> tuple[str, str]:
    """Check if state.json is valid JSON if it exists."""
    state_file = BASE_DIR / "state.json"
    if not state_file.exists():
        return HealthStatus.OK, "state.json does not exist yet (will be created on first send)."

    try:
        data = json.loads(state_file.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            raise ValueError("Not a JSON object")
        return HealthStatus.OK, f"state.json valid (last sent: {data.get('last_sent_date', 'none')})."
    except Exception as e:
        if fix:
            state_file.write_text("{}", encoding="utf-8")
            return HealthStatus.HEALED, f"state.json was corrupted ({e}); reset to {{}}."
        return HealthStatus.ERROR, f"state.json corrupted: {e}"


def check_profile() -> tuple[str, str]:
    """Check if a persistent Chromium profile/session exists."""
    profile_dir = BASE_DIR / "profile"
    if not profile_dir.exists() or not any(profile_dir.iterdir()):
        return HealthStatus.WARNING, "Login profile not found. Run with --login to scan the QR code."
    return HealthStatus.OK, "Browser session profile found."


def check_chromium(fix: bool = True) -> tuple[str, str]:
    """Check if Playwright can locate Chromium; re-installs if missing."""
    try:
        from playwright.sync_api import sync_playwright
        with sync_playwright() as p:
            browser_path = p.chromium.executable_path
            if not browser_path or not Path(browser_path).exists():
                raise FileNotFoundError("Chromium binary not found")
        return HealthStatus.OK, "Playwright Chromium ready."
    except Exception as e:
        if fix:
            try:
                print("    [!] Downloading/repairing Playwright Chromium...")
                subprocess.run([sys.executable, "-m", "playwright", "install", "chromium"], check=True)
                return HealthStatus.HEALED, "Chromium successfully reinstalled by Playwright."
            except Exception as install_err:
                return HealthStatus.ERROR, f"Failed to auto-install Chromium: {install_err}"
        return HealthStatus.ERROR, f"Chromium not available: {e}"


def check_network() -> tuple[str, str]:
    """Test Internet connectivity and WhatsApp Web reachability."""
    try:
        req = urllib.request.Request(
            "https://web.whatsapp.com",
            headers={"User-Agent": "Mozilla/5.0"}
        )
        with urllib.request.urlopen(req, timeout=8):
            pass
        return HealthStatus.OK, "Internet connection and WhatsApp Web reachable."
    except urllib.error.HTTPError:
        return HealthStatus.OK, "Internet connection confirmed (WhatsApp Web responded)."
    except Exception as e:
        return HealthStatus.WARNING, f"Cannot reach WhatsApp Web or no Internet: {e}"


def run_doctor(fix: bool = True, verbose: bool = True) -> dict[str, tuple[str, str]]:
    """
    Run all diagnostics and automatically fix issues where possible.
    Returns a dictionary mapping check names to (status, message).
    """
    checks = {
        "Config (.env)": lambda: check_env(fix=fix),
        "Messages (messages.txt)": lambda: check_messages(fix=fix),
        "History (state.json)": lambda: check_state(fix=fix),
        "WhatsApp Profile (profile/)": check_profile,
        "Browser (Chromium)": lambda: check_chromium(fix=fix),
        "Network Connection": check_network,
    }

    results = {}
    symbols = {
        HealthStatus.OK: "[✓]",
        HealthStatus.HEALED: "[HEALED]",
        HealthStatus.WARNING: "[! WARNING]",
        HealthStatus.ERROR: "[✗ ERROR]",
    }

    for name, check_fn in checks.items():
        status, message = check_fn()
        results[name] = (status, message)
        if verbose:
            symbol = symbols.get(status, "[?]")
            print(f"{symbol:<14} {name:<27} -> {message}")

    return results


if __name__ == "__main__":
    run_doctor(fix=True, verbose=True)
