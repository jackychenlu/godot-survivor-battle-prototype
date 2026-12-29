<div align="center">

<h1>Survivor Battle ⚔️</h1>

<p align="center">
  <img src="https://img.shields.io/badge/godot-4.7-478cbf?style=for-the-badge" alt="godot: 4.7">
  <img src="https://img.shields.io/badge/platforms-web%20%C2%B7%20desktop%20%C2%B7%20touch-2c7a4b?style=for-the-badge" alt="platforms: web · desktop · touch">
  <img src="https://img.shields.io/badge/license-MIT-30363d?style=for-the-badge" alt="license: MIT">
</p>

<h3>English | <a href="README.md">繁體中文</a></h3>

A <b>survivor-style combat prototype</b> made with Godot, for testing game feel, performance and how many effects it can take.

![A pink rabbit attacks automatically on a field of grass, with over a hundred monsters around it that drop green experience when they fall](docs/images/play.gif)

</div>

The character and monsters are simple coloured shapes for now. The focus is on the rhythm and impact of combat. The game's text is in Traditional Chinese.

## Features 🎯

- [x] **6 skills**: a melee swing, homing projectiles and a shockwave, plus meteors, orbiting blades and chain lightning that you unlock by levelling up
- [x] **14 upgrade cards**, 3 to choose from each time, marked with how often you've picked them
- [x] **Impact**: particles, screen shake, hitstop, knockback, damage numbers, critical hits and synthesized sound effects
- [x] **Elites and a boss**: an elite every 90 seconds, and the boss at 10 minutes
- [x] **Stress test**: x1 / x2 / x4 monsters, or 250 at once
- [x] **Records**: longest survival, most kills and fastest boss kill, kept separately for each monster multiplier
- [x] **Results screen**: the upgrades you chose, and each skill's share of the damage
- [x] **Keyboard and touch** both work, and it pauses by itself when you switch tabs

## Levelling up 📺

![The level-up screen: three cards with a name, whether you've picked it before, and what it does](docs/images/levelup.png)

On each card, 新 means new and 已選 1 次 means picked once. The three here are Double Shot (one more projectile), Faster Casting (cooldowns −10%) and Meteor (unlocks or strengthens regular meteor strikes).

The picture was taken with Godot 4.7.1 on Linux without a graphics card, so the FPS at the top right is lower than on an ordinary computer.

## Controls 🎮

| Keyboard or mouse | What it does |
| :-- | :-- |
| WASD / arrow keys | Move. All skills fire by themselves |
| 1 / 2 / 3, or click a card | Choose an upgrade |
| Esc, or 暫停 at the top right | Pause |
| R | Restart |
| M | Mute |
| F, or 壓力+250 at the top right | Spawn 250 monsters around you right away |
| x1 / x2 / x4 at the top right | Change the number of monsters |

Touch: hold and drag anywhere on the screen for a virtual joystick.

Runs where you used 壓力+250 don't count towards your records. Records are kept in the browser or on your computer.

## Requirements 📦

| You need | What for |
| :-- | :-- |
| Godot 4.7 | Running it on your computer or changing it |

## Running it on your computer 🚀

```sh
git clone https://github.com/jackychenlu/godot-survivor-battle-prototype.git
```

Open `project.godot` in Godot 4.7 and press F5. The main scene is `scenes/main.tscn`.

## How a run goes 🧭

```mermaid
flowchart TD
    M["Move"] --> A["Skills fire by themselves"]
    A --> K["Defeat monsters"]
    K --> E["Collect experience"]
    E --> L{"Level up?"}
    L -->|"not yet"| M
    L -->|"level up"| C["Choose one of three upgrades"]
    C --> M
    K -.->|"every 90 seconds"| X["Elite"]
    K -.->|"at 10 minutes"| B["Boss"]
    X --> M
    B --> W["Results<br>records and damage shares"]
```

## Tests ✅

```sh
godot --headless --path . --import
godot --headless --path . -s tests/test_game.gd
```

The tests run the real main scene, including a whole run that plays itself, and check that every character shown on the screen is in the embedded font.
If one is missing, rebuild the font with `tools/build_font.py` (its usage is at the top of the file).

## Deployment ☁️

`.github/workflows/deploy-pages.yml` can export the web version and deploy it to GitHub Pages. The workflow is currently disabled, so pushing to `main` doesn't deploy anything.

## FAQ 🤔

### ❓ It slows down when there are many monsters

That is exactly what the stress test is for. Set the number of monsters back to x1 at the top right, where you can also see the FPS and how many monsters there are.

### ❓ My record wasn't saved

Runs where you used 壓力+250 don't count. In the web version, records are kept in that browser, and are gone if you clear its site data.

### ❓ I changed some text and now there are empty boxes

The game only embeds the characters it uses. Rebuild the font with `tools/build_font.py`. Its usage is at the top of the file.

## License 📝

The code and graphics are under [MIT](LICENSE), except for these two:

- The font embedded in `scripts/game_font.gd` is a subset of Noto Sans TC, under the [SIL Open Font License 1.1](licenses/NotoSansTC-OFL.txt).
- The web version includes the Godot engine, under [MIT](licenses/Godot-LICENSE.txt). Other components the engine uses are listed in [Godot-COPYRIGHT.txt](licenses/Godot-COPYRIGHT.txt).

The deployment workflow puts these notices in the web version's `licenses/`.
