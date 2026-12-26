# BRIEF —《1010! Bombliss 3D》Godot 4.7 原生重製（四平台匯出）

## 0. 任務

把已驗收的單檔網頁版 **`ref/Bombliss-3D.html`（v1.3.0）** 重寫成 **Godot 4.7 原生專案（GDScript，3D，gl_compatibility）**，
放喺 `godot/`（即係 `run-godot/godot/`），並且可以用 `godot/build.sh` 一鍵匯出四件套：

| preset 名 | 輸出 |
|---|---|
| `Linux` | `build/linux/Bombliss.x86_64` |
| `Windows` | `build/windows/Bombliss.exe` |
| `LinuxARM64` | `build/linux-arm64/Bombliss.aarch64` |
| `Android` | `build/android/Bombliss.apk`（arm64-v8a，signed release） |

規則、池、分數、爆炸、RNG 必須同 canon（`pack/core/*.ts`）**逐位一致**（由 `tests/` 嘅 parity 測試把關）。
你只可以寫呢個工作目錄（`run-godot/`）之內嘅檔案；`pack/`、`ref/` 唯讀，唔可以改。`../` 外面唔好掂。

## 1. 環境

```bash
ls /opt/godot/                                   # Godot 4.7（例如 /opt/godot/Godot_v4.7-stable_linux.x86_64）
ls ~/.local/share/godot/export_templates/        # 要有 4.7.stable/（linux / windows / android 模板）
ls /workspace/.ekko-tmp/apk/jdk/                 # JDK 17（keytool / apksigner 用），例如 jdk-17.0.21.1+2
ls /home/agent/.hermes/tools/android-sdk/      # Android SDK：只有 build-tools/（內容係 flat：aapt2、apksigner…，# 可能要自己砌 build-tools/<ver>/ 子目錄，或者 platform-tools/adb 要造假）
# 注意：container 2026-12-26 重啟過，Xvfb / xvfb-run 而家冇裝 → 如要截圖可試 apt-get install -y xvfb，或用 Godot 其他 headless 截圖方法
grep -E 'android_sdk_path|java_sdk_path' ~/.config/godot/editor_settings-4.*.tres 2>/dev/null
```

* 如果 `editor_settings` 冇 android SDK 路徑，自己 patch 落去（`--script` 改唔到 EditorSettings，要直接改 .tres）。
* 如果 Godot 唔叫 `/opt/godot/Godot_v4.7-stable_linux.x86_64`，自己 `ls` 揾返正路徑，`build.sh` / `test.sh` 用 `GODOT=${GODOT:-...}`。
* 組建／測試全部 headless，冇人幫你 debug：任何 `SCRIPT ERROR` / `Parse Error` 都當失敗處理。

## 2. 參考資料

| 路徑 | 係乜 |
|---|---|
| `pack/core/*.ts` | **規則 canon**（TypeScript）：`constants.ts`、`rng.ts`、`pieces.ts`、`game.ts`。42 個形狀、11 組、各池／權重、爆炸形狀、計分、大炸彈…全部權威，逐個 function 照抄 |
| `pack/i18n/strings.json` | 4 語言 × 111 keys 全部 UI 文字（zh-Hant / zh-Hans / en / ja，書面語）——**逐字照搬**，一個字都唔可以改，亦唔可以另外 hardcode 英文 |
| `pack/docs/RULES.md` | 規則說明（v1.2 delta、分數、炸彈） |
| `pack/docs/SPEC-v1.2.md`、`SPEC-v1.3.md` | v1.2（難度／i18n／guide／BGM）同 v1.3（觸控手感）規格 |
| `ref/Bombliss-3D.html` | 已驗收嘅 v1.3.0 web 實作（Three.js r128，1.84 MB）：3D 造型、顏色、鏡頭、UI 佈局、互動、BGM、selftest 都以佢為藍本 |
| `ref/parity_expected_v12.json` | **parity 權威**：7 條 trace（casual 1/7、normal 1/42、expert 1/99、custom 5），每步 `snapshot()` 期望值（438 KB） |
| `ref/parity_gen_v12.mjs` | 產生上面 JSON 嘅 JS 腳本（trace 格式：`['pick',idx]` / `['moveTo',r,c]` / `['place']` / `['wave']`） |
| `/workspace/02-projects/mahjong-3d/godot` | **同系列樣板**（Godot 4.7 專案，唯讀）：`build.sh`、`test.sh`、`export_presets.cfg`、`tests/`（`--script tests/...gd` SceneTree harness）、`project.godot`。可以抄結構／寫法，**唔可以抄內容**（佢係麻將） |

## 3. 需要嘅功能清單

### 3.1 規則（跟 canon，唔准「改良」）
* 10×10 盤、**無重力、無旋轉**；42 個形狀、11 組（組名照 `PIECE_GROUPS.label`）
* 難度池：`CASUAL_POOL` 24 → `turnCount >= 20` 之後 `CASUAL_LATE_POOL` 29；`NORMAL_POOL` 38（40% 抽 `NORMAL_BOMBS` 32）；EXPERT weighted 165 條 / 41 形狀；CUSTOM：玩家揀形狀組＋`bombsPerPiece`（0..2）＋`bombPieceInterval`（`[0,5,8,10,12]`，預設 8；形狀池 = 所選形狀嘅 blocks 展開，預設 38 個）
* `ALL_BOMB_INTERVAL = 8`；「全炸彈棋子」生成條件 `bombInterval > 0 && bombPieceCounter === 0`，**生成時 counter 唔扣**（canon quirk，照抄），放置之後才 reset
* 爆炸形狀由 `total = filledRows + filledCols`：1→Cross(5)、2→Cross+(9)、3→5×5(25)、4→7×7(49)、≥5→9×9(81)；`LARGE_BOMB` 永遠 7×7（邏輯上係 4 格 2×2）；BFS 波次（`chain`/`wave`）、每回合每個炸彈最多引爆一次
* 2×2 炸彈合併成大炸彈：即時、永久（照 canon）
* 分數：每格 `1 * (1 + wave) + totalFilled`；`cleared`、`maxChain`、`bombs` 計數照 canon
* `DetRng` = mulberry32（`s = (s + 0x6d2b79f5) >>> 0` …），`rngState` 要同 JS 逐位一致（32-bit 運算記得 `& 0xFFFFFFFF`）
* Game over：`canFitAny()` 用 **spawn 方向**判斷
* 種子：**每次啟動隨機**（`Time.get_ticks_usec()` + `randi()`…），啟動印 `[seed] N`；`-- --seed=N` 可重現；`-- --print-deal` 鉤方便測試

### 3.2 3D 畫面（照 web 版感覺）
* 10×10 棋盤（深色底座＋輕微格線）、彩色方塊（beveled cube，每組一個色）、炸彈係**方塊型**（紅／紫，有蓋位、引線、火花），大炸彈係大立方（約 2×2 格，發光條＋光環）、ghost（綠／紅半透明）、托盤三件棋子、爆炸火焰（火球＋粒子）
* 鏡頭／燈光／背景色跟 web 版（深色背景、暖色主光、冷色 rim）
* 拖曳中：棋子浮起（ghost 上方），托盤嗰格唔再畫
* **LOW 效能模式**：關 shadow、冇粒子（火焰 sprite 仍要有）、簡單材質、降 pixel ratio／`scaling_3d_scale`、封頂約 30 fps；指令 `-- --lowperf=1`、HUD 掣、自動偵測（平均 frame > 26ms／少核／少記憶體）＋提示
* **橫屏＋直屏**都要 fit：logical 1920×1080（`stretch/mode=canvas_items`、`aspect=expand`）；直屏（例如 390×844 比例）時 UI 同鏡頭唔可以爆版／遮住棋盤
* 動畫唔好依賴 wall-clock（headless 測試要穩定）；提供 `-- --speed=N` 之類

### 3.3 UI（4 語言，全部由 strings.json 出）
* 畫面：title（標題、難度揀選、最高分、語言 chip、BGM／音效／PERF chip、玩法說明掣、開始）、guide（9 節圖文說明，Control + 自繪向量圖／迷你格圖）、custom（形狀組開關、bombsPerPiece、bombInterval 選項）、game HUD（分數、最高分、turn、pause）、pause modal、gameover modal、hint bar
* `-- --lang=ja`；語言 chip 即場切換；`L` 鍵循環
* 觸控手感（v1.3 規格）：拖曳 lift = `max(56px, 2.0 * cell)`；浮起棋子；**非法鬆手／誤點佔用格唔取消**（留手，軟拒絕聲＋短震＋紅閃）；只有 CANCEL 掣／`Esc`／手掣 B／再 tap 同一托盤格才取消；按鈕命中區 ≥ 44 px；托盤命中區加 padding、唔重疊
* 輸入：
  * 滑鼠／觸控：拖放 ＋ 點兩下（tap 揀棋子 → tap 棋盤）
  * 鍵盤：方向鍵／WASD 移游標、Enter／Space 放置、Esc 取消、`L` 語言、`B` BGM、`M` 靜音、`P` 暫停
  * 手掣：D-pad／左搖桿移游標、A 放置、B 取消、Start 暫停／繼續、長按 Select(Back)+Start 0.6s 離開遊戲
  * 離開遊戲：HUD「離開」掣 → 確認彈窗（預設「繼續玩」）；Android 實體返回鍵（遊戲中先問）

### 3.4 存檔（`user://`）
* `user://settings.json`：`{ bestScores: {casual, normal, expert, custom}, muted, bgm, lang, perf }`，另外 custom config；讀唔到就用預設；測試唔可以弄污真正存檔（可用 `-- --userdir=` 或喺測試前後還原）
* 最高分只喺 game over 結算時更新（同 web 版一樣）

### 3.5 音效與 BGM
* **BGM**：由 `ref/Bombliss-3D.html` 抽 `<audio ... src="data:audio/mpeg;base64,...">` 出嚟 → `godot/assets/bgm.mp3`（58.04 s 無縫 loop，696,886 B），播放 loop；暫停時 duck 或停；`B`／chip 開關；`-- --bgm=0` 可關
* **SFX**：web 版用 WebAudio 合成（放置、爆炸、拒絕、得分、按鈕…）；用 GDScript 生成 AudioStreamWAV（同一組波型／包絡／頻率）或離線 bake WAV
* **字型**：Noto Sans CJK 子集（fontTools 由 `/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc` 抽；**必須覆蓋 4 語言全部字元**＋ASCII＋標點＋箭頭符號；`tools/` 加 coverage 檢查，missing > 0 就 exit 1）。UI 文字一律用呢個字型（`theme`），唔可以出「口口口」
* 圖示：向量自繪／程序生成 PNG，唔好依賴系統 emoji 字型

### 3.6 測試（`test.sh`，headless）
1. **parity**：`tests/parity_dump.gd` 讀 `ref/parity_expected_v12.json` 嘅 trace（`snapshot()` 欄位：`state, score, grid, cursor, selected, dragIdx, dragPos, validPos, pieces[{name,blocks,bombs,all}], chain, wave, totalFilled, blastType, counter, interval, turns, bombs, cleared, maxChain, rngState`），用 GDScript 重播每一步，dump JSON，同期望逐欄比對 → **0 mismatch**（另外覆蓋 `meta`：shapes 42、groups 11、池大小、`customDefault` 38、`rng5` 五個數）
2. **selftest ≥ 70 項**：對應 web 版 `?selftest=1` 嘅 70 項（rules／scoring／blast／bomb merge／pools／rng／settings／i18n 111×4／guide 9 節／storage key…）
3. **UI 流程**：title → 揀難度 → 開始 → 拖放棋子 → 計分 → pause → gameover → 再玩；custom 模式形狀開關；語言切換；guide 開關
4. **輸入**：注入 `InputEventScreenTouch`／`InputEventScreenDrag`／`InputEventMouseButton`／`InputEventKey`／`InputEventJoypadButton`／`InputEventJoypadMotion`：拖曳 lift 計、浮起棋子、非法鬆手留手、tap 佔用格留手、CANCEL／Esc／B／再 tap 同格取消、按鈕尺寸 ≥44
5. **隨機 seed**：連開 3 次 `--print-deal` 三次都唔同；`--seed=7` 兩次完全一致
6. **截圖 harness**：`-- --capture=/tmp/dir` 出 title、game（landscape 1920×1080 ＋ portrait 1080×1920）、custom、guide、gameover、lowperf；用 `DISPLAY` (Xvfb) + llvmpipe 跑
7. `test.sh` 最後印 `ALL TESTS PASSED`

### 3.7 匯出
* `export_presets.cfg` 寫 4 個 preset（`Linux`、`Windows`、`LinuxARM64`、`Android`）；`export_filter="all_resources"`、`exclude_filter="tests/*, tools/*, build/*, docs/*, *.md, *.py, build.sh, test.sh"`；`binary_format/embed_pck=true`；架構：x86_64 / x86_64 / arm64；`texture_format/s3tc_bptc=true`、`texture_format/etc2_astc=true`
* Windows：`application/product_name="1010! Bombliss 3D"`、`application/file_description`、`application/modify_resources=false`
* Android：`package/unique_name="com.kurolam.bombliss3d"`、`package/name="Bombliss 3D"`、`version/name="1.0.0"`、`version/code=1`、`architectures/arm64-v8a=true`（其餘 false）、`package/signed=true`；keystore 由 build.sh 用 keytool 生成（`build/keys/bombliss-release.keystore`，alias `bombliss`，store/key pass `bombliss1234`，RSA 2048，validity 10000，dname `CN=Kurolam, OU=Games, O=Kurolam, L=HongKong, S=HK, C=HK`），keystore 路徑／密碼寫落 preset
* `build.sh`：`./build.sh` 全部、`./build.sh linux|windows|arm64|android` 單一；build 之前 `--import`；完印四大輸出名同大小
* `project.godot`：`config/name="1010! Bombliss 3D"`、`config/version="1.0.0"`、`renderer/rendering_method="gl_compatibility"`、`textures/vram_compression/import_etc2_astc=true`、handheld orientation 要令橫直都轉得、`boot_splash` 簡潔

## 4. 前車之鑑（同一系列踩過）
* Godot 4.7：`StyleBoxFlat.border_width_all` 冇 property，要 `set_border_width_all(int)`；`set_corner_radius_all(int)` 同理
* `Control._draw()` 係畫喺 **children 下面**；文字要用 Label 最後加
* **方法名漏咗 `()` 會變 Callable，仍然 compile 得過**，但 `_draw` 途中 SCRIPT ERROR → 一半元素唔見。所有數值 getter 加 `-> float`／`-> int`
* `_init()` 入面才宣告嘅成員變數 → Parse Error 連鎖；class scope 用 `var` 宣告
* headless 測試過到唔等於畫到嘢：一定要截圖睇（`--capture=`），1920×1080 同 portrait 兩個都要睇
* `--headless` 時 audio 用 dummy driver；audio 失敗唔好 crash
* 匯出前 `godot --headless --path . --import` 一次；字型 `.ttf` import 咗先 `load()` 到
* Windows 模板要 `~/.local/share/godot/export_templates/4.7.stable/windows_release_x86_64.exe`（冇就大聲講）
* 匯出完用 `aapt2 dump badging`、`apksigner verify --print-certs`（工具自己揾：`/opt/android-sdk/build-tools/*/`）；`file` 檢查 PE／ELF
* 唔好留 TODO；每個階段用 headless 命令自測

## 5. 完成前自檢（逐項打勾，最後回覆要列齊）
- [ ] `godot/` 結構齊：`project.godot`、`scenes/main.tscn`、`src/*.gd`、`assets/`（bgm、字型）、`tests/`、`tools/`、`build.sh`、`test.sh`、`export_presets.cfg`、`README.md`
- [ ] `./test.sh` headless 全過：parity 0 mismatch、selftest ≥70、UI、輸入、隨機 seed；無 SCRIPT ERROR
- [ ] `./build.sh` 出齊 4 個檔（Linux x86_64、Windows exe、Linux arm64、Android APK）＋每個檔大小
- [ ] APK：`apksigner verify` 過、`aapt2 dump badging` 顯示 package `com.kurolam.bombliss3d`、arm64-v8a、versionName 1.0.0；Windows exe 係 PE32+ x86_64；Linux x86_64 係 ELF x86-64；arm64 係 ELF aarch64
- [ ] 截圖（landscape + portrait）清楚見到 3D 棋盤、托盤、UI；LOW 模式截圖都正常
- [ ] 4 語言字型 coverage 0 missing；4 語言 UI 切換正常（i18n 111 keys）
- [ ] BGM 真係播（`AudioStreamPlayer.playing`），`B`／chip 切換到
- [ ] 冇 hardcode 嘅非 i18n 文字（除 `1010! BOMBLISS` 品牌名、數字、`--` 參數）
- [ ] 最後回覆：所有檔案路徑、測試結果原句、四大輸出大小、已知未驗項目
