#!/usr/bin/env python3
"""Runs tests/coop_test.gd as two games, a host and a guest, each with its own user folder.
Run: python3 tests/run_coop_test.py [shots]   (exit code 0 = both PASS)"""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
shots = "shots" in sys.argv


def start(role: str, home: str) -> subprocess.Popen:
    env = {**os.environ, "XDG_DATA_HOME": home, "XDG_CONFIG_HOME": home}
    cmd = ["godot", "--path", str(ROOT), "--script", "res://tests/coop_test.gd", "--", role]
    if shots:
        cmd = ["xvfb-run", "-a", "godot", "--path", str(ROOT), "--resolution", "1280x720", "--script", "res://tests/coop_test.gd", "--", role, "shots"]
    else:
        cmd.insert(1, "--headless")
    return subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)


with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
    games = [start("host", a), start("guest", b)]
    ok = True
    for g in games:
        try:
            out, _ = g.communicate(timeout=240)
        except subprocess.TimeoutExpired:
            g.kill()
            out, _ = g.communicate()
            out += "\nTIMED OUT"
        keep = [line for line in out.splitlines() if line.startswith(("host ", "guest ", "COOP", "TIMED")) or "ERROR" in line or line.startswith("   ")]
        print("\n".join(keep))
        ok = ok and g.returncode == 0
print("COOP TEST: " + ("PASS" if ok else "FAIL"))
sys.exit(0 if ok else 1)
