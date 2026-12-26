# BRIEF v1.1.0 —《1010! Bombliss 3D》Godot 版：手機直屏 ＋ 大字可讀性

## 0. 任務

`run-godot2/godot/` 係已驗收嘅 **Godot 4.7 v1.0.0**（規則／parity／selftest 全部已過，唔准改規則）。用戶用 Android APK 試玩後投訴兩樣：

1. **手機直屏用唔到**：`project.godot` 嘅 `display/window/handheld/orientation=4`（Sensor Landscape）鎖死橫屏。
2. **字太細好難看**：base 1920×1080 logical；手機直屏 1080×2400 嘅 logical viewport 係 1920×4267，現時 `p_scale` 只到 1.65，而且 title／guide／custom／modal 好多字完全冇 scale（12–18 logical px → 手機上 ~7–10 物理 px）。

做 **v1.1.0**：直屏 + 全 UI 可讀性，重新匯出四平台。**規則／canon／strings／BGM／字型檔案唔准改**（parity 470 snapshots 0 mismatch 要保持）。

## 1. 環境

```bash
ls /opt/godot/                                  # /opt/godot/Godot_v4.7-stable_linux.x86_64 (4.7.stable.official)
ls ~/.local/share/godot/export_templates/       # 4.7.stable/
ls /workspace/.ekko-tmp/apk/jdk/                # JDK 17（jdk-17.0.21.1+2）
ls /home/agent/.hermes/tools/android-sdk/build-tools   # flat build-tools（aapt2, apksigner…）
which xvfb-run Xvfb                              # 有裝，截圖用 xvfb-run + llvmpipe
```

- `build.sh` 已識自己砌 `build/android-sdk` wrapper（`build-tools/34.0.0` symlink + `platform-tools/adb` stub）同寫 `~/.config/godot/editor_settings-4.7.tres`；照用，唔使改。
- 上一版專案可以參考：`../run-godot/godot`（唯讀）。唔准改 `pack/`、`ref/`。
- 舊版截圖：`../run-godot/shots/`（en、zh-Hant）。

## 2. 必改清單

### A. 直屏（手機）支援
1. `project.godot`：`display/window/handheld/orientation=6`（**Sensor**：橫直都轉）。Android 匯出後用 `aapt2 dump xmltree --file AndroidManifest.xml build/android/Bombliss.apk` 驗 `android:screenOrientation`（唔可以係 landscape / sensorLandscape）。
2. 直屏手機 aspect（**1080×2400**、**720×1600**，20:9）同平板直屏都要 work：旋轉即 reflow（用返 `_on_viewport_resized` 流程）；直屏 3D 棋盤、托盤、HUD 唔可以爆版／重疊／太細。
3. **安全區**：Android 劉海／挖孔／手勢條 → 用 `DisplayServer.get_display_safe_area()`（同 `DisplayServer.window_get_size()`）換算返 logical 座標，HUD 上／下加安全 margin（唔好俾 cutout 遮住分數、掣）；desktop 冇安全區 = 0。headless 測試用可注入嘅 `safe_area_override`（或 helper function）方便驗。

### B. 字體可讀性（用戶主投訴）
1. 直屏用「手機設計寬度 **720 logical px**」：`p_scale = vw / 720.0`（clamp 上限例如 3.2，避免平板過大），而且 **所有** UI 文字／按鈕／卡片寬度／spacing **一律乘 p_scale**：
   - title 全部（logo、sub、difficulty name/desc、best、開始、guide、chips、footer hint）
   - HUD（分數、best、turn、bomb、chips、hint、PLACE/CANCEL）
   - custom（標題、group pills、section labels、hint、掣）
   - modal（pause/gameover/quit confirm 全部文字、掣）
   - toast、guide_view（9 節：標題、段落、圖）
   （現時淨係 HUD 有乘 p_scale，其他冇 → 要全部。）
2. **最小字級**（硬性）：
   - 手機直屏 1080 px 寬：每個 Label 嘅 effective 物理 px（= font_size × p_scale × (screen_w / logical_w)）**≥ 14 px**；即 font_size × p_scale ≥ ~25–27。title 嘅 12/13/14 字級唔可以再係咁細。
   - 橫屏 1920×1080：最細字 ≥ **16** logical px（現時 12–15 → 全部提升一級，例如 hint 15→18、chips 14→17、difficulty desc 13→16、footer hint 13→16、custom hint 13→16、modal chips 13→16、guide 內文 ≥16）。
   - 唔好為咗放大而爆版：1920×1080 每個 screen（title/custom/guide/game/pause/gameover）、1080×2400 直屏、720×1600 直屏、4 語言（最少 en / zh-Hant / ja）都要驗無 overflow／重疊。
3. Guide 直屏要乘 p_scale、可捲動、圖文唔重疊。

### C. 版本 & 測試
1. 版本 **1.1.0**：`project.godot` `config/version="1.1.0"`；`export_presets.cfg` Android `version/name="1.1.0"`、`version/code=2`；`[ready] Bombliss-3D 1.1.0`；selftest `version_and_storage_v12` / 版本字串更新；README 更新。
2. `test_selftest.gd` 新增（舊 72 項要全部照過）：
   - `handheld_orientation_sensor`：project.godot 讀到 `display/window/handheld/orientation=6`
   - `portrait_phone_1080x2400_layout`：模擬 1080×2400（logical 1920×4267）layout 後，棋盤、HUD、tray 唔重疊（用 rectangle 相交 check）
   - `portrait_phone_font_min_px`：直屏 1080×2400 下，所有可見 Label 的 effective 物理 px ≥ 14
   - `landscape_font_min_px`：1920×1080 下最細字 ≥ 16
   - `safe_area_margin`：注入 safe_area（例如 top 96px）後 HUD 唔會被遮
3. `--capture` 截圖 harness 擴充（保留現有 1920×1080 全套 + 1080×1920）：
   - `-- --capture=DIR --portrait=phone` → window 1080×2400：`title_portrait_phone.png`、`game_portrait_phone.png`、`guide_portrait_phone.png`、`custom_portrait_phone.png`、`modal_portrait_phone.png`
   - `-- --capture=DIR --portrait=phone_small` → window 720×1600：`game_portrait_small.png`、`title_portrait_small.png`
   - 另外 `-- --capture=DIR --landscape=phone`（2400×1080）→ `game_landscape_phone.png`
   - 用 `xvfb-run -a -s "-screen 0 2600x2700x24" $GODOT --path . --resolution 1080x2400 ... -- --capture=... --portrait=phone`（Xvfb 屏幕要大過 window）
4. `./test.sh`（headless）要 `ALL TESTS PASSED`，**parity 470 snapshots 0 mismatches 不變**、舊 selftest 72 項全過、UI / input 測試過（如 UI 測試依賴字級／layout 數字，可以合理更新但唔准放鬆安全要求）。
5. 重新 `./build.sh` 出齊四件套；`aapt2 dump badging` 驗 `versionName='1.1.0' versionCode='2'`；`apksigner verify` 過。

## 3. 前車之鑑
- Godot 4.7：冇 `border_width_all` property（用 `set_border_width_all(int)`）。
- Control 的 `_draw()` 喺 children 下面；文字用 Label。
- 方法漏 `()` 變 Callable、照 compile 得過但 `_draw` 會 SCRIPT ERROR。
- headless 過到唔等於靚：一定要睇截圖（`view` 唔到就至少檢查 PNG 尺寸／非黑；我驗收會自己 view）。
- `get_window().size` 改完要等 frame；`--headless` 冇 rendering 但 layout 計算仍行（CanvasItem 有 size）。
- 唔好將 `p_scale` 直接乘落 `Theme` default font（會影響所有地方兩次）——用 per-label `add_theme_font_size_override` 或者單一 `ui_scale` 變數統一計。
- `export_presets.cfg` 嘅 `exclude_filter` 唔好包埋新 tests（tests 係 exclude 名單，照舊）。

## 4. 完成前自檢（逐項打勾，最後回覆列齊）
- [ ] `project.godot` orientation=6；Android manifest（aapt2 xmltree）唔再係 landscape 鎖死
- [ ] 直屏 1080×2400 / 720×1600 fit；HUD 安全區 margin；橫直都轉到
- [ ] 直屏全部 UI（title/HUD/custom/modal/guide/toast）乘 p_scale；手機直屏物理字高 ≥14px；1920×1080 最細字 ≥16
- [ ] 4 語言（at least en/zh-Hant/ja）無爆版
- [ ] `./test.sh` ALL TESTS PASSED：parity 470/470 0 mismatch、selftest（舊 72 + 新 5 項）、UI、input、seed
- [ ] 新截圖出齊（1080×2400、720×1600、2400×1080）＋舊截圖 regen
- [ ] 版本 1.1.0（project.godot / export_presets / ready 字串 / selftest / README）
- [ ] `./build.sh` 出四個檔＋大小；aapt2 badging 1.1.0 code 2；apksigner Verifies
- [ ] 冇改 `pack/`、`ref/`、strings.json、bgm、fonts；冇 TODO
