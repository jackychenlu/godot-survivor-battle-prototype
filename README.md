# Survivor Battle — Godot 戰鬥 Prototype

一個用 Godot 4.7 做的倖存者類戰鬥 demo，用來測試手感、效能與特效上限。
角色與怪物目前是幾何色塊佔位，重點在戰鬥節奏與打擊感。

線上遊玩：https://jackychenlu.github.io/godot-survivor-battle-prototype/

## 操作

- WASD／方向鍵移動，技能全自動施放
- 觸控：按住畫面任何地方拖曳＝虛擬搖桿
- 右上按鈕切換怪量 x1／x2／x4，「壓力+250」立刻在周圍刷 250 隻
- F：壓力測試 +250 怪；R：重開；Esc：暫停；M：靜音
- 升級時點卡或按 1／2／3 選強化

## 內容

- 1 張草原競技場、1 個角色
- 技能：近戰揮砍、追蹤投射物、範圍衝擊波，升級卡可解鎖隕石術；共 12 種升級卡，3 選 1
- 打擊感：粒子、螢幕震動、hitstop、擊退、傷害數字、爆擊、合成音效
- 精英每 90 秒一隻、10 分鐘魔王
- HUD：HP／經驗／等級／計時／擊殺／FPS／怪數／魔王血條

## 本機執行

用 Godot 4.7 開啟 `project.godot`，按 F5 即可。主場景是 `scenes/main.tscn`。

## 部署

推到 `main` 後，GitHub Actions 會自動匯出 Web 版並部署到 GitHub Pages。

## 授權

程式碼和圖形採 [MIT](LICENSE)，不包含下面兩項：

- `scripts/game_font.gd` 內嵌的字型是 Noto Sans TC 的子集，採 [SIL Open Font License 1.1](licenses/NotoSansTC-OFL.txt)。
- 網頁版包含 Godot 引擎，採 [MIT](licenses/Godot-LICENSE.txt)；引擎用到的其他元件列在 [Godot-COPYRIGHT.txt](licenses/Godot-COPYRIGHT.txt)。

這些聲明也隨網頁版一起發布，在[這裡](https://jackychenlu.github.io/godot-survivor-battle-prototype/licenses/README.txt)。
