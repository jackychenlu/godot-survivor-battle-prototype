<div align="center">

<h1>Survivor Battle ⚔️</h1>

<p align="center">
  <img src="https://img.shields.io/badge/godot-4.7-478cbf?style=for-the-badge" alt="godot: 4.7">
  <img src="https://img.shields.io/badge/%E5%B9%B3%E5%8F%B0-%E7%B6%B2%E9%A0%81%20%C2%B7%20%E9%9B%BB%E8%85%A6%20%C2%B7%20%E8%A7%B8%E6%8E%A7-2c7a4b?style=for-the-badge" alt="平台: 網頁 · 電腦 · 觸控">
  <img src="https://img.shields.io/badge/%E6%8E%88%E6%AC%8A-MIT-30363d?style=for-the-badge" alt="授權: MIT">
</p>

用 Godot 做的<b>倖存者類戰鬥原型</b>，拿來測試手感、效能和特效上限。

<h3><a href="https://jackychenlu.github.io/godot-survivor-battle-prototype/">▶ 線上遊玩</a></h3>

![粉紅色兔子在草地上自動攻擊，周圍有上百隻怪物，擊倒後掉出綠色經驗](docs/images/play.gif)

</div>

角色與怪物目前是幾何色塊佔位，重點在戰鬥節奏與打擊感。

## 功能特色 🎯

- [x] **6 種技能**：近戰揮砍、追蹤投射物、範圍衝擊波，以及升級才解鎖的隕石術、環身劍、連鎖電擊
- [x] **14 種升級卡**，3 選 1，卡片上會標已選過幾次
- [x] **打擊感**：粒子、螢幕震動、hitstop、擊退、傷害數字、爆擊、合成音效
- [x] **精英和魔王**：精英每 90 秒一隻，10 分鐘出魔王
- [x] **壓力測試**：怪量 x1／x2／x4，或一次刷 250 隻
- [x] **成績**：最長存活、最多擊殺、最短擊敗魔王，依怪量倍數分開記
- [x] **結算**：列出選過的強化，以及各技能的傷害佔比
- [x] **鍵盤和觸控**都能玩，切到別的分頁會自動暫停

## 升級畫面 📺

![升級時三選一的卡片，寫著名稱、是否選過和效果](docs/images/levelup.png)

圖是在 Linux 上用 Godot 4.7.1 拍的，沒有顯示卡，所以左上角的 FPS 比一般電腦低。

## 操作 🎮

| 鍵盤或滑鼠 | 作用 |
| :-- | :-- |
| WASD／方向鍵 | 移動，技能全自動施放 |
| 1／2／3，或點卡片 | 選強化 |
| Esc，或右上「暫停」 | 暫停 |
| R | 重開 |
| M | 靜音 |
| F，或右上「壓力+250」 | 立刻在周圍刷 250 隻 |
| 右上 x1／x2／x4 | 切換怪量 |

觸控：按住畫面任何地方拖曳，就是虛擬搖桿。

用過「壓力+250」的場次不計入成績。成績記在瀏覽器或本機。

## 環境需求 📦

| 需要 | 用途 |
| :-- | :-- |
| 瀏覽器 | 線上遊玩 |
| Godot 4.7 | 在本機執行或修改 |

## 在本機執行 🚀

```sh
git clone https://github.com/jackychenlu/godot-survivor-battle-prototype.git
```

用 Godot 4.7 開啟 `project.godot`，按 F5 即可。主場景是 `scenes/main.tscn`。

## 一場戰鬥怎麼進行 🧭

```mermaid
flowchart TD
    M["移動"] --> A["技能自動施放"]
    A --> K["擊倒怪物"]
    K --> E["撿經驗"]
    E --> L{"升級？"}
    L -->|"還沒"| M
    L -->|"升級"| C["三選一強化"]
    C --> M
    K -.->|"每 90 秒"| X["精英"]
    K -.->|"10 分鐘"| B["魔王"]
    X --> M
    B --> W["結算<br>成績和傷害佔比"]
```

## 測試 ✅

```sh
godot --headless --path . --import
godot --headless --path . -s tests/test_game.gd
```

測試會跑真的主場景，包含自動打完一整場，也會檢查畫面上的字在內嵌字型裡都有。
缺字時用 `tools/build_font.py` 重建字型（用法寫在檔案開頭）。

## 部署 ☁️

推到 `main` 後，GitHub Actions 會自動匯出 Web 版並部署到 GitHub Pages。

## 常見問題 🤔

### ❓ 怪一多就變慢

這正是壓力測試想看的。右上角可以把怪量調回 x1，左上角看得到 FPS 和目前怪數。

### ❓ 成績沒有記下來

用過「壓力+250」的場次不計入。網頁版的成績存在那個瀏覽器裡，清掉網站資料就會不見。

### ❓ 改了文字後出現空白方塊

遊戲只內嵌用得到的字。用 `tools/build_font.py` 重建字型，用法寫在檔案開頭。

## 授權 📝

程式碼和圖形採 [MIT](LICENSE)，不包含下面兩項：

- `scripts/game_font.gd` 內嵌的字型是 Noto Sans TC 的子集，採 [SIL Open Font License 1.1](licenses/NotoSansTC-OFL.txt)。
- 網頁版包含 Godot 引擎，採 [MIT](licenses/Godot-LICENSE.txt)；引擎用到的其他元件列在 [Godot-COPYRIGHT.txt](licenses/Godot-COPYRIGHT.txt)。

部署流程會把這些聲明放進網頁版的 `licenses/`。
