#!/usr/bin/env python3
"""Runs tests/duel_many_test.gd as three games (a host and two guests), each with its own user folder.
Run: python3 tests/run_duel_many_test.py [shots]   (exit code 0 = all PASS)"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
shots = "shots" in sys.argv


def start(role: str, home: str) -> subprocess.Popen:
    env = {**os.environ, "XDG_DATA_HOME": home, "XDG_CONFIG_HOME": home}
    cmd = ["godot", "--path", str(ROOT), "--script", "res://tests/duel_many_test.gd", "--", role]
    if shots:
        cmd = ["xvfb-run", "-a", "godot", "--path", str(ROOT), "--resolution", "1280x720", "--script", "res://tests/duel_many_test.gd", "--", role, "shots"]
    else:
        cmd.insert(1, "--headless")
    return subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)


with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b, tempfile.TemporaryDirectory() as c:
    games = [start("host", a), start("anna", b), start("cole", c)]
    ok = True
    for g in games:
        try:
            out, _ = g.communicate(timeout=240)
        except subprocess.TimeoutExpired:
            g.kill()
            out, _ = g.communicate()
            out += "\nTIMED OUT"
        keep = [line for line in out.splitlines() if line.startswith(("host ", "anna ", "cole ", "MANY", "TIMED")) or "ERROR" in line or line.startswith("   ")]
        print("\n".join(keep))
        ok = ok and g.returncode == 0
print("DUEL MANY TEST: " + ("PASS" if ok else "FAIL"))
sys.exit(0 if ok else 1)
