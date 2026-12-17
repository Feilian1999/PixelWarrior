# PixelWarrior 美術規範

## 基本規格

| 項目 | 規格 |
|---|---|
| 原生解析度 | 480 × 270，整數縮放＋黑邊（`scale_mode=integer`） |
| 地圖格子 | 16 × 16 px |
| 玩家／普通怪物 | 32 × 32 px 畫布 |
| 精英怪物 | 48 × 48 px |
| Boss | 64 × 64 ～ 128 × 128 px |
| 更新率／動畫 | 60 FPS／8～12 FPS |
| 視角／方向 | 俯視斜角（3/4）；移動 8 方向，圖只畫 4 方向（左右鏡像，實際畫 3 方向） |
| 原點 | 腳底中央（Sprite2D `offset = (0, -h/2)`），Y-sort 排序 |
| 碰撞 | hitbox／hurtbox 另外定義，不等於畫布大小 |

## 色彩規則

- **每張素材最多 16 色**，而且全部來自該主題的色盤（`art/palettes/<theme>.hex`）。
- 每個色彩主題各有一組 16 色，紅色主題是 `red_anger.hex`。
- 色盤的**索引順序有意義**：0–5 是中性色（輪廓、陰影、灰、高光），6–11 是主題色階，12–14 是膚色／皮革，15 是冷色點綴。新主題要沿用同樣的分組，同一張索引圖才能直接換色。
- 褪色效果由 shader 用亮度計算，不需要另外準備灰階色盤。

## 角色動畫（每個方向）

| 動作 | 張數 | 備註 |
|---|---|---|
| Idle | 4 | |
| Run | 6 | |
| Attack | 6 | 需標記起手／判定／收招影格 |
| Dash | 4 | |
| Hurt | 2 | |
| Death | 6 | |

武器做成獨立圖層，不畫進角色本體。

## 素材流程

1. **生成**：用 Codex 生成，prompt 裡寫明 32×32 格線、色盤 hex 清單、1px 輪廓 `0d0b10`、背景 `ff00ff`。原始檔放在 `art/raw/`。
2. **後處理與驗證**：
   ```
   tools/.venv/bin/python tools/pixelize.py art/raw/X.png \
     --palette art/palettes/red_anger.hex --canvas 32x32 --bg ff00ff \
     --out art/processed/X.png --index-out assets/sprites/.../X_index.png
   ```
   這一步會去背、對應到色盤、偵測像素格、置中並讓腳底貼齊畫布底部，最後驗證。驗證沒過時 exit code 為 1。
3. **進遊戲**：Godot 只使用 `*_index.png`（灰階值 = 索引 × 17），搭配 `shaders/palette_swap.gdshader` 和 `assets/palettes/<theme>.png`。
4. **新增色盤後**，要執行 `tools/.venv/bin/python tools/palette_to_png.py` 產生色盤圖。

## 外部免費素材

- 只使用授權允許的素材（CC0、CC-BY 等），並把來源與授權記錄在 `docs/credits.md`。
- 外部素材同樣要經過 `pixelize.py`，對應到主題色盤。

## v0.2 實作

- 保留 480×270 整數縮放與 16 px 格線。地形由 `terraces.gd` 依可行走區域繪出石板、立面、樹冠、水道和符文，`air.gd` 繪製動態粒子與水紋。石面使用 `terrace_restore.gdshader` 分階復色。
- `ruins.hex` 的 0–5 是紫灰石材與輪廓，6–11 是水色、結晶與植物，12–14 是織物與彩色陰影，15 為洋紅警示。主角兩色盤的 15 是劍與護臂的冷光。
- `tools/.venv/bin/python tools/weaver.py` 產生三列 32×32 幀，方向為下、右、上，左向鏡像。每列 0–3 待機、4–9 跑步、10–15 橫斬、16–21 反手斬、22–29 重斬、30–33 衝刺、34 受傷。每段攻擊局部幀 0–1 蓄勢、2–3 判定、4 起收勢。圍巾與劍分層繪製。受傷與死亡仍共用姿勢。
- `tools/.venv/bin/python tools/keeper.py` 產生 64×64 守鐘者。兩支生成器均會呼叫 `pixelize.py`，執行後需顯示 OK，再重新匯入 Godot。
