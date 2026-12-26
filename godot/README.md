# 1010! Bombliss 3D — Godot 4.7 Native Remake

Native Godot 4.7 (`gl_compatibility`, GDScript) remake of **1010! Bombliss 3D (Godot v1.1.0 / canon rules v1.3.0)** with 100% bit-exact parity against the canon TypeScript rules (`../pack/core/*.ts`), full 4-language i18n (`zh-Hant` / `zh-Hans` / `en` / `ja`), procedural 3D board & cube bombs, embedded BGM + procedural WAV SFX, sensor landscape/portrait mobile layout with display safe-area & legible scaled typography, touch-friendly v1.3 drag/lift controls, and 4-platform release exports.

## Directory Layout

- `project.godot` — Godot 4.7 project config (`gl_compatibility`, 1920×1080 `canvas_items` + `expand`, handheld sensor orientation=6 for landscape & portrait)
- `export_presets.cfg` — 4 export presets (`Linux`, `Windows`, `LinuxARM64`, `Android`)
- `scenes/main.tscn` — Main scene
- `src/` — Core rules (`constants.gd`, `rng.gd`, `pieces.gd`, `grid.gd`, `blast.gd`, `game.gd`), i18n & storage (`i18n.gd`, `storage.gd`), audio (`audio_mgr.gd`), 3D renderer (`scene_3d.gd`), UI & illustrated guide (`ui_mgr.gd`, `guide_view.gd`), main controller (`main.gd`)
- `assets/` — Extracted `bgm.mp3`, verbatim `strings.json` (111 keys × 4 langs), Noto Sans CJK subset fonts (`fonts/Bombliss-Regular.otf`, `fonts/Bombliss-Bold.otf`)
- `tests/` — Headless parity (`parity_dump.gd`), selftest (`test_selftest.gd`, 77 checks), UI flow (`test_ui.gd`), input injection (`test_input.gd`)
- `tools/` — Asset builder (`build_assets.py`), font coverage verifier (`check_font_coverage.py`), random seed verifier (`check_random_deal.py`)
- `test.sh` — One-command headless verification suite
- `build.sh` — One-command 4-platform release build script

## CLI Flags

- `--seed=N` — Deterministic RNG seed (default: randomized each launch, prints `[seed] N`)
- `--print-deal` — Print initial deal and exit (used by seed determinism tests)
- `--lang=zh-Hant|zh-Hans|en|ja` — Override session language
- `--lowperf=0|1` — Force HIGH or LOW performance mode
- `--bgm=0|1` — Enable/disable BGM for current session
- `--speed=N` — Wave animation speed multiplier (`0` = instant)
- `--userdir=PATH` — Override save directory (isolates tests from `user://settings.json`)
- `--capture=DIR [--portrait=1|phone|phone_small] [--landscape=phone]` — Automated screenshot capture harness

## Testing & Building

```bash
./test.sh                  # Run full headless test suite
./build.sh                 # Export all 4 platforms
./build.sh linux           # Export single target (linux|windows|arm64|android)
```

Outputs:
- `build/linux/Bombliss.x86_64`
- `build/windows/Bombliss.exe`
- `build/linux-arm64/Bombliss.aarch64`
- `build/android/Bombliss.apk` (arm64-v8a, signed release)
