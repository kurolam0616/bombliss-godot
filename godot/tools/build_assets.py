#!/usr/bin/env python3
"""
Build and validate static assets for Godot 1010! Bombliss 3D:
1. Extract embedded BGM MP3 from ref/Bombliss-3D.html -> godot/assets/bgm.mp3
2. Copy pack/i18n/strings.json -> godot/assets/strings.json (verbatim)
3. Subset NotoSansCJK-Regular.ttc and NotoSansCJK-Bold.ttc -> godot/assets/fonts/
   covering 100% of characters in strings.json (4 languages) + ASCII + UI punctuation/arrows.
4. Generate procedural 256x256 app icon -> godot/icon.png
5. Verify font coverage (exit 1 if missing > 0).
"""
import base64
import json
import os
import re
import shutil
import sys
from pathlib import Path

from fontTools.subset import Subsetter, Options, load_font, save_font
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent.parent  # run-godot/
GODOT_DIR = ROOT / "godot"
ASSETS_DIR = GODOT_DIR / "assets"
FONTS_DIR = ASSETS_DIR / "fonts"
REF_HTML = ROOT / "ref" / "Bombliss-3D.html"
STRINGS_SRC = ROOT / "pack" / "i18n" / "strings.json"
STRINGS_DST = ASSETS_DIR / "strings.json"
BGM_DST = ASSETS_DIR / "bgm.mp3"
ICON_DST = GODOT_DIR / "icon.png"

NOTO_REG = Path("/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc")
NOTO_BOLD = Path("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc")


def collect_required_chars(strings_path: Path) -> set[int]:
    data = json.loads(strings_path.read_text(encoding="utf-8"))
    chars = set()
    # Printable ASCII (32..126)
    for cp in range(0x20, 0x7F):
        chars.add(cp)
    # All strings from all 4 languages
    for lang, table in data.items():
        for k, v in table.items():
            for ch in str(v):
                if ord(ch) >= 0x20:
                    chars.add(ord(ch))
    # Extra UI symbols, arrows, math, punctuation used in HUD/guide/modals
    extra = (
        "←→↑↓↔↕▶◀▲▼×÷±·•…—–「」『』【】（）〔〕：；！？，。、／"
        "①②③④⑤⑥⑦⑧⑨⑩✓★☆●○■□◆◇"
        "＋－＝＜＞％＆＠＃"
    )
    for ch in extra:
        chars.add(ord(ch))
    return chars


def extract_bgm():
    html = REF_HTML.read_text(encoding="utf-8")
    m = re.search(r'<audio[^>]*src="data:audio/mpeg;base64,([^"]+)"', html)
    if not m:
        raise RuntimeError("Could not find embedded BGM data URI in ref/Bombliss-3D.html")
    raw = base64.b64decode(m.group(1))
    BGM_DST.parent.mkdir(parents=True, exist_ok=True)
    BGM_DST.write_bytes(raw)
    print(f"[bgm] extracted {len(raw)} bytes -> {BGM_DST}")


def copy_strings():
    STRINGS_DST.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(STRINGS_SRC, STRINGS_DST)
    data = json.loads(STRINGS_DST.read_text(encoding="utf-8"))
    langs = list(data.keys())
    counts = {l: len(data[l]) for l in langs}
    print(f"[i18n] copied strings.json verbatim: {counts}")


def subset_font(ttc_path: Path, out_otf: Path, unicodes: set[int]):
    out_otf.parent.mkdir(parents=True, exist_ok=True)
    # NotoSansCJK TTC fontNumber 0 is JP, 1 KR, 2 SC, 3 TC, 4 HK.
    # Use fontNumber 3 (TC) or 2 (SC) — all share the full CJK repertoire in NotoSansCJK!
    opts = Options()
    opts.font_number = 3  # Noto Sans CJK TC (includes full TC, SC, JP, Latin, symbols)
    opts.layout_features = ["*"]
    opts.hinting = False
    opts.desubroutinize = False
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    font = load_font(str(ttc_path), opts)
    subsetter = Subsetter(options=opts)
    subsetter.populate(unicodes=unicodes)
    subsetter.subset(font)
    save_font(font, str(out_otf), opts)
    font.close()
    print(f"[font] subset {ttc_path.name} -> {out_otf.name} ({out_otf.stat().st_size:,} bytes)")


def check_coverage(font_path: Path, unicodes: set[int]) -> int:
    ft = TTFont(str(font_path))
    cmap = ft.getBestCmap() or {}
    ft.close()
    missing = sorted(cp for cp in unicodes if cp not in cmap)
    if missing:
        sample = "".join(chr(cp) for cp in missing[:30])
        print(f"[font] MISSING {len(missing)} codepoints in {font_path.name}: {sample} ({[hex(c) for c in missing[:10]]})", file=sys.stderr)
    else:
        print(f"[font] coverage OK for {font_path.name}: {len(unicodes)}/{len(unicodes)} (0 missing)")
    return len(missing)


def generate_icon():
    size = 256
    img = Image.new("RGBA", (size, size), (11, 11, 26, 255))
    draw = ImageDraw.Draw(img)

    # Background rounded frame
    draw.rounded_rectangle([8, 8, size - 8, size - 8], radius=44, fill=(18, 20, 52, 255), outline=(91, 141, 239, 255), width=6)

    # 3x3 stylized Bombliss blocks: blue blocks + red bomb + purple big bomb glow
    cell = 56
    gap = 10
    ox = (size - (3 * cell + 2 * gap)) // 2
    oy = (size - (3 * cell + 2 * gap)) // 2 + 8

    # Draw 2x2 blue/purple blocks and a red bomb at top-right
    coords = [
        (0, 0, "blue"), (0, 1, "blue"), (0, 2, "bomb"),
        (1, 0, "blue"), (1, 1, "purple"), (1, 2, "purple"),
        (2, 0, "blue"), (2, 1, "purple"), (2, 2, "purple"),
    ]
    for r, c, kind in coords:
        x0 = ox + c * (cell + gap)
        y0 = oy + r * (cell + gap)
        x1 = x0 + cell
        y1 = y0 + cell
        if kind == "blue":
            draw.rounded_rectangle([x0, y0, x1, y1], radius=10, fill=(91, 141, 239, 255), outline=(142, 192, 255, 255), width=3)
        elif kind == "bomb":
            draw.rounded_rectangle([x0, y0, x1, y1], radius=10, fill=(216, 40, 40, 255), outline=(255, 130, 110, 255), width=3)
            cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
            draw.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=(60, 12, 12, 255))
            draw.ellipse([x1 - 14, y0 - 6, x1 + 2, y0 + 10], fill=(255, 224, 96, 255))

    # Merged 2x2 purple big bomb covering (1,1)..(2,2)
    bx0 = ox + 1 * (cell + gap)
    by0 = oy + 1 * (cell + gap)
    bx1 = ox + 2 * (cell + gap) + cell
    by1 = oy + 2 * (cell + gap) + cell
    draw.rounded_rectangle([bx0, by0, bx1, by1], radius=16, fill=(138, 43, 226, 255), outline=(218, 148, 255, 255), width=5)
    # Glowing belt
    mid_y = (by0 + by1) // 2
    draw.rectangle([bx0 + 4, mid_y - 5, bx1 - 4, mid_y + 5], fill=(214, 130, 255, 255))
    # Spark at top
    draw.ellipse([bx1 - 24, by0 - 12, bx1 - 2, by0 + 10], fill=(255, 240, 160, 255))

    img.save(ICON_DST)
    print(f"[icon] generated {ICON_DST} ({ICON_DST.stat().st_size:,} bytes)")


def main():
    extract_bgm()
    copy_strings()
    unicodes = collect_required_chars(STRINGS_DST)
    reg_out = FONTS_DIR / "Bombliss-Regular.otf"
    bold_out = FONTS_DIR / "Bombliss-Bold.otf"
    subset_font(NOTO_REG, reg_out, unicodes)
    subset_font(NOTO_BOLD, bold_out, unicodes)
    m1 = check_coverage(reg_out, unicodes)
    m2 = check_coverage(bold_out, unicodes)
    generate_icon()
    if m1 > 0 or m2 > 0:
        sys.exit(1)
    print("[assets] ALL ASSETS BUILT & VERIFIED OK")


if __name__ == "__main__":
    main()
