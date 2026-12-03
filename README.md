<<<<<<< HEAD
# Turbo Clash Arcade — 2D Fighting Game (Godot 4)

A complete, self-contained 2D arcade fighting game built with **Godot Engine 4** and **GDScript** (`CharacterBody2D`, `AnimatedSprite2D`, `Area2D`, `CollisionShape2D`, Input Map actions, signals, and JSON persistence).

Zero external asset downloads are required—fighter sprite sheets, arena backgrounds, UI icons, sound effects, and chiptune background music are generated procedurally in-engine.

## How to Run
1. Open **Godot Engine 4.2+** (or 4.3 / 4.4).
2. Click **Import** and select `project.godot` inside this folder (`d:\game folder`).
3. Press **F5** (Run Project) to launch `res://scenes/MainMenu.tscn`.

## Controls
| Action | Desktop (Input Map) | Mobile |
|---|---|---|
| Move Left / Right | `A` / `D` (or `Left` / `Right`) | On-screen `◀` / `▶` |
| Jump | `W` (or `Up`) | On-screen `▲` |
| Normal Attack & 3-Hit Combo | `J` | On-screen `ATK` |
| Heavy Attack | `K` | On-screen `HVY` |
| Special Attack (50 SP) | `L` | On-screen `SP` |
| Block | `Space` | On-screen `BLK` |
| Use Healing Elixir | `H` | HUD `HEAL POTION` button |
| Pause | `Esc` | HUD `II` button |

> Tip: You can toggle on-screen touch controls (`AUTO` / `ON` / `OFF`) in **Settings** from the Main Menu to test mobile controls on desktop.

## Project Structure
- `project.godot` — Input Map actions, display scaling (`1280x720`), renderer config, and autoloads.
- `scripts/autoload/GameManager.gd` — Singleton managing fighters, 5-stage progression, coins, shop upgrades/buffs, and JSON save/load (`user://save_data.json`).
- `scripts/autoload/AudioManager.gd` — Procedural `AudioStreamWAV` arcade SFX and looping BGM tracks.
- `scripts/utils/SpriteFactory.gd` — Procedural pixel-arcade `SpriteFrames` generator for all fighters, boss, projectiles, and coin icons.
- `scripts/utils/ArenaRenderer.gd` — Layered procedural 2D arenas (`dojo`, `neon`, `rooftop`, `volcano`, `throne`).
- `scripts/utils/UITheme.gd` — Shared arcade panel, button, and health/special bar styling.
- `scripts/fighters/` — `FighterBase.gd`, `Player.gd`, `Enemy.gd`, `Boss.gd`, `Projectile.gd`.
- `scripts/battle/Battle.gd` — Best-of-3 round match loop, 60s timer, combo tracker, hit sparks, floating damage numbers, camera shake, and pause overlay.
- `scripts/ui/` — `MainMenu.gd`, `FighterSelect.gd`, `LevelSelect.gd`, `Shop.gd`, `ResultScreen.gd`, `TouchButton.gd`.
- `scenes/` — `MainMenu.tscn`, `FighterSelect.tscn`, `LevelSelect.tscn`, `Battle.tscn`, `Player.tscn`, `Enemy.tscn`, `Boss.tscn`, `Shop.tscn`, `ResultScreen.tscn`.
=======
# StrikeSaga
A 2D arcade fighting game built with Godot 4 and GDScript, featuring AI battles, three-round matches, challenging bosses, level progression, coin rewards, and an upgrade shop.
>>>>>>> f5d762010acd01ee39c126769ec82153f23ae162
