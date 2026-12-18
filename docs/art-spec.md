# PixelWarrior 美術規範

## 基本規格

| 項目 | 規格 |
|---|---|
| 原生解析度 | 640 × 360，整數縮放＋黑邊（`scale_mode=integer`） |
| 地圖格子 | 16 × 16 px |
| 玩家／普通怪物 | 32 × 32 px 畫布 |
| 精英怪物 | 48 × 48 px |
| Boss | 64 × 64 ～ 128 × 128 px |
| 更新率／動畫 | 60 FPS／8～12 FPS |
| 視角／方向 | 俯視斜角（3/4），自由移動，角色朝向取 8 方向，左右鏡像 |
| 原點 | 腳底中央（Sprite2D `offset = (0, -h/2)`），Y-sort 排序 |
| 碰撞 | hitbox／hurtbox 另外定義，不等於畫布大小 |

## 色彩規則

- **每張素材最多 16 色**，而且全部來自該主題的色盤（`art/palettes/<theme>.hex`）。
- 四種水晶色盤依序是 `ember.hex`、`bronze.hex`、`tide.hex`、`dream.hex`。地形與地圖使用 `basin.hex`。無相與水鏡機關共用 `vesper.hex`，沿用相同的中性色、主題色、暖色材質與冷色點綴分組。
- 色盤的**索引順序有意義**：0–5 是中性色（輪廓、陰影、灰、高光），6–11 是主題色階，12–14 是膚色／皮革，15 是冷色點綴。新主題要沿用同樣的分組，同一張索引圖才能直接換色。
- 褪色效果由 shader 用亮度計算。主動切換時，`shaders/veil.gdshader` 在 CanvasLayer 4 將世界、角色、殘影與粒子一起轉成灰階。介面與觸控層在其上，保留辨色能力。

## 角色動畫（每個方向）

| 動作 | 張數 | 備註 |
|---|---|---|
| Idle | 4 | |
| Run | 6 | |
| Attack | 6 | 需標記起手／判定／收招影格 |
| Dash | 4 | |
| Heavy | 8 | 重斬、蓄力和反擊 |
| Hurt / Death | 1 | 共用受擊姿勢 |

武器做成獨立圖層，不畫進角色本體。

## 素材流程

1. **繪製原稿**。依照規格選定畫布與色盤，使用 1 px 的 `0d0b10` 輪廓與 `ff00ff` 純色背景。原始檔放在 `art/raw/`。
2. **後處理與驗證**。單張角色的處理指令如下。
   ```
   tools/.venv/bin/python tools/pixelize.py art/raw/X.png \
     --palette art/palettes/ember.hex --canvas 32x32 --bg ff00ff \
     --out art/processed/X.png --index-out assets/sprites/.../X_index.png
   ```
   這一步會去背、對應到色盤、偵測像素格、置中並讓腳底貼齊畫布底部，最後驗證。驗證沒過時 exit code 為 1。
3. **遊戲匯入**。Godot 只使用 `*_index.png`（灰階值 = 索引 × 17），搭配 `shaders/palette_swap.gdshader` 和 `assets/palettes/<theme>.png`。
4. **新增色盤後**，要執行 `tools/.venv/bin/python tools/palette_to_png.py` 產生色盤圖。

## 外部免費素材

- 只使用授權允許的素材（CC0、CC-BY 等），並把來源與授權記錄在 `docs/credits.md`。
- 外部素材同樣要經過 `pixelize.py`，對應到主題色盤。

## 圖集與原生尺寸

所有圖集由 `tools/art_grid.py` 送進 `tools/pixelize.py` 驗證。多幀圖集使用 `--grid 1 --pad-bottom 0` 保持幀對齊。外側定位點留在圖集的一像素邊界內，執行時會裁掉邊界。地形使用滿版原稿。

| 圖集 | 規格與用途 | 原稿產生器 |
|---|---|---|
| weaver | 每幀 32×32，三列依下、右、上排列，左向鏡像 | `tools/weaver.py` |
| crown、chimer、ray、moth | 每幀 128×128，每列四幀 | `tools/titans.py` |
| relic_ember、relic_bronze、relic_tide、relic_dream | 每幀 64×64，每列八幀，分別繪製核心、場上物件和攻擊效果 | `tools/relics.py` |
| unseen、grasp | 每幀 128×128，每列四幀。頭顱、掌部與銅環分件繪製 | `tools/vesper.py` |
| relic_vesper | 每幀 64×64，每列八幀。心核、兩種水流、晶體、碎片、踏板與塵土 | `tools/vesper.py` |
| sanctum、mirrors | 1024×512 的地底祭場與 1024×1216 的連續水鏡地形，同步產生 `mirror_banks.tres` | `tools/understory.py` |
| grove | 4×3 組場景物件，每組 128×128 | `tools/grove.py` |
| witness | 五層樹冠與樹身，每層由 20×9 格組成 | `tools/seasons.py` |
| basin、chart | 3072×2112 連續地形與 256×176 地圖 | `tools/basin.py` |

- 主角每列 0–3 待機、4–9 跑步、10–15 橫斬、16–21 反手斬、22–29 重斬、30–33 衝刺、34 受傷。攻擊局部幀 0–1 蓄勢、2–3 判定、4 起收勢。圍巾與武器分層繪製。
- 巨像 0–3 呼吸與移動、4 蓄勢、5 出招、6 失衡、7 休眠。焚冠王與叩日獸另有 8–11 的離劍及奔襲動作。
- 無相的 `unseen` 0–7 為面具表情與面具下的空洞，8–9 為左右半面，10–13 為日月銅環，14–15 為古樹石階，16–23 為崩裂的地面。`grasp` 左右手各有八幀，抬臂高度與地面位置分別控制，掌影和碰撞共用落點。
- `relic_vesper` 8–11 的色潮與 12–15 的掌影，每幀取中間 60 px，接縫兩側的波高一致。橋面與祭場會按實際岸寬裁切水流。
- 戰鬥物件的索引圖由 `RelicLayer` 繪製，前景與地面使用同一組主題色盤。以蓄勢、造型變化與音效呈現時機，保留場上真正會移動或造成碰撞的物件。畫面上不繪製預測線、操作提示或解法。
- 地形依 16×16 原生像素格拼成。地圖每像素對應 12 個世界像素。從地形遮罩扣除崖壁與石階側牆後，以相同的通行範圍產生地圖與碰撞。`tools/basin.py` 的 `STAIRS` 使用原生像素，依序記錄中心點 X、Y 與通行淨寬。改動地形時一起檢查 `scripts/world/basin.gd` 的地標與祭場位置。遊戲不匯出測試專用的路徑搜尋。
- 在專案根目錄用 `tools/.venv/bin/python tools/relics.py` 等指令重建對應圖集。各輸出必須印出 `OK`，再匯入 Godot。
