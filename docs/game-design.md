# Bowman (one-pager)

**Pitch:** a 2D stick-figure archery game. You stand still and shoot: drag back to aim and draw, let go to loose the arrow. Gravity and wind do the rest.

**Platform:** PC (Windows first), mouse or controller. Godot 4.7, GDScript, 1920×1080 base resolution.

## Controls
- **Mouse:** click anywhere, drag back (like a slingshot), release. The further you drag, the harder the shot. Right-click cancels.
- **Controller:** pull the right stick back to aim and draw, let it spring back to shoot (or press RT). B cancels.
- A short trajectory preview shows the first part of the flight.
- Esc / P / Start pauses.

## Modes
| Mode | Players | Goal |
|---|---|---|
| Hunt | 1 | Shoot as many birds as possible in 90 s. Consecutive hits build a combo (up to ×5); a miss resets it. Best score is saved. |
| Duel | 2 (hot-seat), 1 vs computer, or computer vs computer | Take turns shooting the other archer. Body 34 damage, head ×2, legs ×0.6, 100 HP. New random wind each turn (optional) and new terrain each match. |

## Birds (Hunt)
| Bird | Points | Notes |
|---|---|---|
| Bird | 100 | Wavy flight |
| Swift | 200 | Small, fast, straight |
| Goose | 50 | Big, slow, needs two arrows |
| Golden | 500 | Rare, swoops |

Spawns speed up over the round.

## Computer opponent
Simulates the arrow's flight to find a shot, then adds error. Each shot at the same target gets more accurate. Easy / Normal / Hard set the error and thinking time.

## Reuse
Everything generic lives in `stickkit/` (see its README) for future stick-figure games. Bowman-only code lives in `game/`.

## Later ideas
Sounds, more bird types and power-ups (split arrow, fire arrow), online duel, keyboard aiming, moving targets in duel, a settings screen (volume, preview length).
