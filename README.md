# PixelWarrior — 遺失的色彩

2D 俯視角動作 Roguelite。玩家從敵人身上回收失落的色彩，轉化為戰鬥能力，世界也隨著冒險進度恢復色彩。

- 引擎：Godot 4.8（GDScript，GL Compatibility 渲染器）
- 目標平台：網頁優先（單執行緒 build，可部署到任何靜態主機）
- 美術規範與素材流程：[docs/art-spec.md](docs/art-spec.md)

## 設計決策

- **局內色彩**是這一輪的戰鬥能力，死亡就重置。**世界色彩**在擊敗 Boss 後永久恢復，屬於局外進度。
- 素材以索引圖儲存，透過 palette-swap shader 套用主題色盤，同一張圖就能做出褪色和各種色系。
- 第一個里程碑是**單房間垂直切片**：1 個房間、1 把武器、2 種顏色加 1 種混色、2 種敵人、褪色 shader。

## 開發環境

```
brew install --cask godot          # 4.8
/opt/homebrew/bin/python3.15 -m venv tools/.venv
tools/.venv/bin/pip install numpy pillow
```

執行：用 Godot 開啟本資料夾後按 F5。在示範場景按 J 或 Space，可以切換褪色和彩色。

網頁匯出：
```
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . --export-release Web build/web/index.html
```

## 目錄

| 路徑 | 內容 |
|---|---|
| `art/raw`, `art/processed` | 生成的原始圖、驗證後的彩色預覽（Godot 不匯入） |
| `art/palettes/*.hex` | 主題色盤來源 |
| `assets/` | 進遊戲的素材（索引圖、色盤圖、字型、音效） |
| `scenes/`, `scripts/`, `shaders/` | 遊戲本體 |
| `tools/` | 素材處理腳本（Godot 不匯入） |
