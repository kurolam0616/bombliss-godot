#!/usr/bin/env python3
"""Check that subsetted fonts cover 100% of strings.json (4 languages) + required ASCII/symbols.
Exits with code 1 if any character is missing.
"""
import json
import sys
from pathlib import Path
from fontTools.ttLib import TTFont

GODOT_DIR = Path(__file__).resolve().parent.parent
STRINGS_PATH = GODOT_DIR / "assets" / "strings.json"
FONTS_DIR = GODOT_DIR / "assets" / "fonts"


def required_codepoints() -> set[int]:
    data = json.loads(STRINGS_PATH.read_text(encoding="utf-8"))
    cps = set(range(0x20, 0x7F))
    for lang, table in data.items():
        for v in table.values():
            for ch in str(v):
                if ord(ch) >= 0x20:
                    cps.add(ord(ch))
    extra = "←→↑↓▶◀×·•—–「」『』（）①②③＋－＝"
    for ch in extra:
        cps.add(ord(ch))
    return cps


def main():
    cps = required_codepoints()
    total_missing = 0
    fonts = sorted(FONTS_DIR.glob("*.otf")) + sorted(FONTS_DIR.glob("*.ttf"))
    if not fonts:
        print("ERROR: No font files found in", FONTS_DIR, file=sys.stderr)
        sys.exit(1)
    for fp in fonts:
        ft = TTFont(str(fp))
        cmap = ft.getBestCmap() or {}
        ft.close()
        missing = sorted(c for c in cps if c not in cmap)
        print(f"font {fp.name}: covered {len(cps) - len(missing)}/{len(cps)}, missing={len(missing)}")
        if missing:
            print("  missing sample:", "".join(chr(c) for c in missing[:40]), file=sys.stderr)
            total_missing += len(missing)
    if total_missing > 0:
        sys.exit(1)
    print("FONT COVERAGE OK (0 missing)")


if __name__ == "__main__":
    main()
