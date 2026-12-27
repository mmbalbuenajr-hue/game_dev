#!/usr/bin/env python3
"""Writes the game's version (game/main/game_version.gd), shown on the settings screen and to who plays together. Run it before the
commit of every build that goes out: the number is that commit's, so it always grows. python3 tools/set_version.py [0.2]  (a new first part)"""
import re
import subprocess
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FILE = ROOT / "game/main/game_version.gd"
text = FILE.read_text()
first = sys.argv[1] if len(sys.argv) > 1 else re.search(r'NUMBER := "(\d+\.\d+)', text)[1]
count = int(subprocess.run(["git", "rev-list", "--count", "HEAD"], cwd=ROOT, capture_output=True, text=True, check=True).stdout) + 1
made = datetime.now(timezone(timedelta(hours=8))).strftime("%d %b %Y %H:%M").upper()  # Manny's time
text = re.sub(r'NUMBER := "[^"]*"', f'NUMBER := "{first}.{count}"', text)
text = re.sub(r'MADE := "[^"]*"', f'MADE := "{made}"', text)
FILE.write_text(text)
print(first + "." + str(count), made)
