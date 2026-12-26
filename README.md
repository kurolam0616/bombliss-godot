# 1010! Bombliss 3D — Godot 4.7 native remake (4 platforms)

**The Godot 4.7 (GDScript · 3D · `gl_compatibility`) port of [1010! Bombliss 3D](https://github.com/kurolam0616/bombliss-3d-html) v1.3.0** — **v1.1.0: phone portrait support + larger, readable UI** — bit-exact rules against the TypeScript canon, 4 languages, illustrated how-to-play, BGM + SFX, touch-friendly drag controls, landscape + portrait, low-performance mode — exported to **Windows x64, Linux x86_64, Linux arm64 and Android (arm64-v8a APK)**.

![Gameplay (landscape)](screenshots/en/game_landscape.png)
![Gameplay (portrait)](screenshots/game_portrait.png)

> **Download:** grab the binaries from the [**Releases**](../../releases/latest) page
> (`Bombliss.exe`, `Bombliss.x86_64`, `Bombliss.aarch64`, `Bombliss.apk`), or build them yourself with `godot/build.sh`.

## What's new in v1.1.0 (mobile portrait + readability)

- **Phone portrait support**: `display/window/handheld/orientation` changed from 4 (sensor landscape) to **6 (sensor)** — the APK manifest now declares `screenOrientation=13` (fullUser), so the game rotates with the phone. Portrait layouts are tested at 1080×2400, 720×1600 and 1080×1920.
- **Bigger, readable UI**: portrait uses a 720-logical-px design width (`ui_scale = clamp(vw / 720, 1.0, 3.2)`) and **every** screen — title, HUD, custom, guide, modals, toasts — scales all text, buttons, cards and spacing. Landscape minimum font is now 16 logical px (was 12–15); on a 1080×2400 phone the smallest effective glyph height is ≥ 24 px (floor 14 px).
- **Two-row HUD in portrait** (row 1: difficulty / score / best / turn; row 2: bomb ring + 4 chips) and the 3D camera refits whenever the HUD height changes.
- **Safe-area margins** from `DisplayServer.get_display_safe_area()` so notches / punch-holes / gesture bars don't cover the HUD (desktop = 0; injectable for tests).
- Guide in portrait: all 9 sections and 9 diagrams scaled and scrollable.
- Version 1.1.0 (`[ready] Bombliss-3D 1.1.0`, Android versionName 1.1.0 / versionCode 2); selftest 72 → **77** (adds orientation, 1080×2400 layout, portrait min font px, landscape min font px, safe-area margin).
- New capture modes: `--portrait=phone` (1080×2400), `--portrait=phone_small` (720×1600), `--landscape=phone` (2400×1080).
- Rules untouched: parity stays 470 snapshots / 0 mismatches; strings.json, BGM and fonts unchanged.

## Downloads (v1.1.0)

| Platform | File | Notes |
|---|---|---|
| Windows x64 | `Bombliss.exe` | single file, embedded PCK, no installer |
| Linux x86_64 | `Bombliss.x86_64` | `chmod +x`, embedded PCK |
| Linux arm64 | `Bombliss.aarch64` | handhelds / ARM boards, embedded PCK |
| Android | `Bombliss.apk` | arm64-v8a, signed release, `com.kurolam.bombliss3d` 1.0.0, minSdk 24 |

## Features

### Game (identical to the web v1.3.0 canon)
- 10 × 10 board, no gravity, **no rotation**; 3 pieces in the tray, place one per turn.
- Blast size by rows **+** columns completed at once: `1 → Cross (5) · 2 → Cross+ (9) · 3 → 5×5 · 4 → 7×7 · 5+ → 9×9`.
- Only bombs inside the blast detonate; detonating another bomb starts a **chain (BFS waves)** — later waves score more.
- **2×2 bombs merge instantly into one big bomb** (always 7×7).
- Every 8 turns an **all-bomb piece** is offered (counter ring in the HUD).
- Score per cleared cell: `1 × (1 + wave) + rows·cols completed this turn`.
- 4 modes: **CASUAL / NORMAL / EXPERT / CUSTOM** (CASUAL 24 shapes → 29 from turn 21; NORMAL 38 / 40 % bomb pool; EXPERT 41 weighted shapes / 165 entries; CUSTOM picks shapes, bombs per piece, all-bomb interval `[0,5,8,10,12]`).
- 42 shapes in 11 groups, deterministic mulberry32 RNG (`--seed=N` replays exactly, otherwise a fresh random seed each launch).

### 3D presentation
- Procedural 3D board, bevelled cubes, **cube bombs** (cap + bent fuse + spark), **big cube bomb** with glow bars + halo, **flames** on every blast (fireballs, tongues, embers, shockwave), ghost, floating dragged piece, tray.
- **Low-performance mode** (`--lowperf=1`, HUD `QUALITY` chip, or auto-detect): no shadows, no particles, simpler materials, lower 3D scale, ~30 fps cap — flames still show.
- **Landscape and portrait** fit (1920×1080 logical canvas, `canvas_items` + `expand`; camera refits).

### Platform
- **Touch-friendly v1.3 controls**: drag lifts the ghost 2 cells / ≥ 56 px above your fingertip, the piece floats in 3D, releasing on an invalid spot or tapping an occupied cell **keeps the piece in hand** (only CANCEL / Esc / gamepad B / re-tapping the same tray slot puts it back); touch targets ≥ 44 px.
- **Keyboard**: arrows / WASD move, Enter / Space place, Esc cancel, P pause, M mute, B BGM, L language.
- **Gamepad**: D-pad / left stick move, A place, B cancel, Start pause, hold Select+Start 0.6 s to quit.
- Quit button → confirmation dialog (default = keep playing); Android Back opens it too.
- **4 languages**: 繁體中文 · 简体中文 · English · 日本語 — 111 keys each, verbatim from the canon `strings.json`, switchable live (`--lang=`).
- **Illustrated how-to-play**: 9 sections with custom-drawn diagrams.
- **Audio**: the same 58.04 s seamless BGM loop as the web build (mp3 extracted from the HTML); WebAudio SFX ported to procedural WAV banks.
- **Fonts**: Noto Sans CJK subset (`Bombliss-Regular.otf`, `Bombliss-Bold.otf`), 570/570 glyphs covered for all 4 languages.
- **Save**: `user://settings.json` — best scores ×4, muted, bgm, lang, perf, custom config. Best score updates only at game over.

## Controls

| Action | Keyboard | Touch / mouse | Gamepad |
|---|---|---|---|
| Move cursor | arrows / WASD | drag (piece floats above the finger) or tap a cell | D-pad / left stick |
| Place | Enter / Space | release on a valid cell, or tap it | A |
| Cancel | Esc | CANCEL button (an invalid drop just keeps the piece in hand) | B |
| Pause | P | PAUSE | Start |
| Quit | — | Title / Quit + confirm | hold Select+Start 0.6 s |
| Language / BGM / mute | L / B / M | chips on the title screen | — |

## CLI flags

```
--seed=N           deterministic seed (prints "[seed] N"; default: random each launch)
--print-deal       print the initial deal and exit
--lang=zh-Hant|zh-Hans|en|ja
--lowperf=0|1      force HIGH / LOW quality
--bgm=0|1          BGM on / off for this session
--speed=N          wave animation speed multiplier (0 = instant)
--userdir=PATH     override the user:// directory (used by tests)
--capture=DIR [--portrait=1]   automated screenshot harness
```

## Verification (`godot/test.sh`, headless)

| Check | Result |
|---|---|
| Canon rules parity vs `parity_expected_v12.json` (7 traces) | **470 snapshots, 0 mismatches** (full snapshot incl. `rngState`, `meta`, `rng5`) |
| Selftest | **77 / 77** (adds orientation=6, 1080×2400 layout, portrait font ≥14 px, landscape font ≥16 px, safe-area margin) |
| UI flow | 28 / 28 |
| Input injection (touch / drag / mouse / keyboard / gamepad) | 25 / 25 |
| Font coverage (4 langs × 111 keys) | 570 / 570, 0 missing |
| Strings verbatim vs canon `strings.json` | identical (25,049 B) |
| BGM asset | identical to the mp3 embedded in the web build (696,886 B) |
| APK | `apksigner verify` ✓ (v2+v3), `aapt2 dump badging`: `com.kurolam.bombliss3d` 1.0.0, `native-code: arm64-v8a` |
| Binaries | ELF64 x86-64 / ELF64 aarch64 / PE32+ x86-64, all with embedded PCK |

Reports and logs: `verification/` (test log, parity dump, aapt2 badging, apksigner output, file headers, font coverage).
Screenshots: `screenshots/{en,zh-Hant,ja}/` — 15 per language: 1920×1080 desktop, 1080×1920, 1080×2400 phone portrait, 720×1600 small phone, 2400×1080 phone landscape, LOW quality, custom, guide, game over, pause modal.

## Build & test

```bash
# needs Godot 4.7-stable + export templates 4.7.stable + JDK 17 + Android build-tools
cd godot
./test.sh                 # headless suite (parity, selftest, UI, input, seeds)
./build.sh                # all four platforms
./build.sh linux|windows|arm64|android
```

Outputs: `godot/build/linux/Bombliss.x86_64`, `godot/build/windows/Bombliss.exe`, `godot/build/linux-arm64/Bombliss.aarch64`, `godot/build/android/Bombliss.apk`.

## Repository layout

```
godot/                  the Godot 4.7 project (open in Godot or build headless)
  project.godot, export_presets.cfg, scenes/main.tscn, icon.png
  src/                  constants, rng, pieces, grid, blast, game, i18n, storage, audio_mgr, scene_3d, ui_mgr, guide_view, main
  assets/               bgm.mp3, strings.json, fonts/Bombliss-{Regular,Bold}.otf
  tests/                parity_dump.gd, test_selftest.gd, test_ui.gd, test_input.gd
  tools/                build_assets.py, check_font_coverage.py, check_random_deal.py
  build.sh, test.sh, README.md
docs/RULES.md           game rules (shared canon)
screenshots/            en / zh-Hant / ja — desktop, phone portrait, small phone, phone landscape, low-perf, guide, custom, game-over
verification/           test outputs (test log, parity, badging, apksigner, headers, font coverage)
```

## Differences from the web build

- Engine: Three.js r128 → Godot 4.7 (GDScript, `gl_compatibility`); all art is procedural 3D.
- Saves live in `user://settings.json` instead of `localStorage` (no score migration from the browser).
- Added gamepad support, quit-confirmation dialog, Android Back handling.
- Best scores are not shared with the web build.

## Not verified

- Running on real Windows x64 / Linux ARM64 hardware / a physical Android device (checked: binary format, APK signature & badging, headless test suite, Xvfb + llvmpipe captures on Linux x86_64).
- Listening tests on real speakers (BGM playing/loop/duck verified headlessly).

## Credits

- Remake by Kuro Lam, written with Antigravity (agy CLI, gemini-4-neon-high).
- Based on [1010! Bombliss 3D — single-file web remake](https://github.com/kurolam0616/bombliss-3d-html).
- 1010! Bombliss 3D is a fan-made, non-commercial remake; all trademarks belong to their respective owners. Licensed under the MIT License (see `LICENSE`).
