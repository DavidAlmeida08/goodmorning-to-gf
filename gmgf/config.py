import os
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent  # .parent -> gmgf/   .parent.parent -> goodmorning-to-gf/ (project root)

# Defaults / Doctor constants
DEFAULT_MESSAGES = [
    "Good morning my love! ❤️",
    "Good morning beautiful, have an amazing day! 😊",
    "Good morning! Thinking of you ☀️",
]

DEFAULT_ENV_TEMPLATE = """WHATSAPP_PHONE=
MAX_DELAY_SECONDS=0
"""

load_dotenv(BASE_DIR / ".env")

PROFILE_DIR = BASE_DIR / "profile"
STATE_FILE = BASE_DIR / "state.json"
MESSAGES_FILE = BASE_DIR / "messages.txt"

PHONE = os.getenv("WHATSAPP_PHONE")
MAX_DELAY_SECONDS = int(os.getenv("MAX_DELAY_SECONDS", "0"))
PAGE_LOAD_TIMEOUT_MS = 90_000

if not MESSAGES_FILE.exists():
    from .doctor import check_messages
    check_messages(fix=True)

with open(MESSAGES_FILE, "r", encoding="utf-8") as file:
    MESSAGES = [line.strip() for line in file if line.strip()]