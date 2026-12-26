#!/usr/bin/env python3
"""Verify:
1. Launching 3 times without --seed produces 3 different seeds & deals.
2. Launching 2 times with --seed=7 produces identical seed & deal.
"""
import re
import subprocess
import sys
import time

GODOT = sys.argv[1] if len(sys.argv) > 1 else "/opt/godot/Godot_v4.7-stable_linux.x86_64"


def run_deal(extra_args):
    cmd = [GODOT, "--headless", "--path", ".", "--", "--print-deal", "--userdir=/tmp/bl_seed_check"] + extra_args
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=30)
    out = res.stdout + "\n" + res.stderr
    if "SCRIPT ERROR" in out or "Parse Error" in out:
        print("ERROR in run_deal:\n", out, file=sys.stderr)
        sys.exit(1)
    m_seed = re.search(r"\[seed\]\s+(\d+)", out)
    m_deal = re.search(r"\[deal\]\s+(.+)", out)
    if not m_seed or not m_deal:
        print("Missing [seed] or [deal] line:\n", out, file=sys.stderr)
        sys.exit(1)
    return int(m_seed.group(1)), m_deal.group(1).strip()


def main():
    seeds = []
    deals = []
    for i in range(3):
        s, d = run_deal([])
        seeds.append(s)
        deals.append(d)
        print(f"  random run {i + 1}: seed={s} | {d}")
        time.sleep(0.05)
    if len(set(seeds)) != 3:
        print("FAIL: expected 3 distinct random seeds, got", seeds, file=sys.stderr)
        sys.exit(1)
    if len(set(deals)) != 3:
        print("FAIL: expected 3 distinct random deals, got", deals, file=sys.stderr)
        sys.exit(1)

    s1, d1 = run_deal(["--seed=7"])
    s2, d2 = run_deal(["--seed=7"])
    print(f"  fixed --seed=7 run 1: {d1}")
    print(f"  fixed --seed=7 run 2: {d2}")
    if s1 != 7 or s2 != 7 or d1 != d2:
        print("FAIL: --seed=7 not deterministic", file=sys.stderr)
        sys.exit(1)
    print("RANDOM SEED & DETERMINISM OK")


if __name__ == "__main__":
    main()
