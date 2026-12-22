# stickkit: reusable stick-figure pieces

Self-contained Godot 4.7 kit for stick-figure games. Copy the whole `stickkit/`
folder into another project **at `res://stickkit/`** (scenes reference that path).
It does not depend on any Bowman code, autoload or InputMap action. All scripts
have a `class_name` and are `@tool` where it helps, so they show up in "Add Node"
and preview live in the editor.

Suggested physics layers (only defaults; every node exposes them):
1 world, 2 characters, 3 birds/creatures, 4 projectiles.

## Rig: `rig/`
| File | What it is |
|---|---|
| `stick_figure.tscn` / `StickFigure` | `Node2D` with `Skeleton2D` of `Bone2D`s (Pelvis → Spine → Neck → Head, arms, legs). Every bone longer than 2 px is stroked; the `head_bone` is a circle. Exports: `facing`, `line_color`, `line_width`, `head_radius`, `head_filled`, headband `accent_color`, `hidden_bones`, `autoplay_animation`. Methods: `get_bone()`, `bone_tip()`, `bone_origin()`, `solve_two_bone_ik(upper, lower, target, bend)`, `play(anim)`. Includes three `Hurtbox`es (head ×2, body ×1, legs ×0.6). |
| `stick_animations.tres` | `AnimationLibrary`: `RESET`, `idle`, `walk`, `jump`, `hit`, `die`, `celebrate`. Tracks key bone rotations relative to the StickFigure, so any figure with the same bone names can use it. Open the StickFigure scene and use the Animation panel to edit or add more. |
| `stick_stroke.gd` / `StickStroke` | Static drawing helpers: `segment`, `polyline`, `bezier`, `bone_segments`, `arrow`. Use them in any `_draw()` to keep the same look. |

**Posing:** open `stick_figure.tscn`, select a bone under `Skeleton2D` and rotate it.
All bones point along their local +X; length is the Bone2D *Length* (auto-calculate off).
To make a new creature, duplicate the scene and rearrange or rename bones; the
drawing follows the hierarchy.

## Weapons: `weapons/`
| File | What it is |
|---|---|
| `bow.tscn` / `Bow` | Drawn bow; origin = grip, aims along +X. `draw_amount` 0..1 pulls the string; `fire(direction, power, tip_global, shooter, exclude)` spawns `arrow_scene`. Exports ballistics (`min_speed`, `max_speed`, `gravity`) and look. |
| `arrow.tscn` / `Arrow` | Self-moving ballistic arrow (origin = tip). Ray-casts each physics frame (no tunnelling), damages `Hurtbox`es or calls `on_arrow_hit(arrow, point)`, sticks into what it hits. Signals `hit(target, point)` and `finished(arrow)`. `Arrow.world_wind` is a shared wind vector; `Arrow.simulate()` predicts a path with the same integration. |

## Components: `components/`
| File | What it is |
|---|---|
| `HealthComponent` | `max_hp`, `damage()`, `heal()`, `reset()`; signals `damaged`, `changed`, `died`. |
| `Hurtbox` | `Area2D` that forwards hits (× `damage_multiplier`) to the nearest `HealthComponent` up the tree; `part` tags it (e.g. `head`). |
| `AimController` | Player aim input with no InputMap needed. Mouse: press, drag back, release. Joypad: pull right stick back, let go (or RT) to shoot; B / right-click cancels. Signals `aim_started`, `aim_changed(dir, power)`, `aim_released(dir, power)`, `aim_cancelled`. `joypad_device` picks a pad (-1 = any). |
| `MoveInput` | Move input with no InputMap needed: A/D, arrow keys, left stick, d-pad; Space / pad A to jump; Shift / left-stick click to sprint. `get_axis()` returns -1..1, `consume_jump()` is true once per press (buffered), `is_sprinting()` (held by default; `sprint_toggle` makes a press switch it on until pressed again or movement stops). `joypad_device`, `deadzone`, `jump_key`, `jump_button`, `sprint_key`, `sprint_button`, `sprint_toggle`. |
| `TrajectoryPreview` | `Line2D` showing the first `preview_fraction` of the predicted path. |

## Archer: `archer/archer.tscn` / `Archer`
StickFigure + Bow + AimController + MoveInput + AIShooter + HealthComponent + TrajectoryPreview,
wired together. The arms follow the aim by two-bone IK each frame. A human archer
walks (playing `walk`, backwards when backpedalling) while active, also while drawing:
then the bow sways and the shot loses some accuracy.
Exports: `control` (HUMAN / AI / NONE), `facing`, `body_color`, `team_color`,
`reload_time`, `arm_reach`, `rest_angle_deg`, `show_trajectory`; Moving group:
`can_move`, `walk_speed`, `backpedal_factor`, `ground` (any node with `height_at(x)`),
`sprint_factor`, `jump_speed`, `jump_gravity`, `aim_walk_factor`, `walk_sway_deg`, `walk_spread_deg`, `walk_power_spread`;
Shooting group also has `full_draw_time` and `quick_draw_power` (a quick draw is weaker;
see `draw_charge()`, `effective_power()`).
API: `set_active(bool)`, `ai_take_shot(target)`, `aim_point()`, `launch_point(dir)`,
`play_celebrate()`, `set_move_range(min_x, max_x)`, `can_shoot()`,
`set_input_devices(keyboard_mouse, joypad)` (local multiplayer: joypad id, -1 any, -2 none). Signals: `fired`, `arrow_finished`, `damaged`, `died`.

## AI: `ai/ai_shooter.gd` / `AIShooter`
Emits the same signals as `AimController`. `take_shot()` searches angles and powers
with `Arrow.simulate()` (gravity and wind included), adds error (`error_deg`,
`error_power`) that shrinks with each shot at the same target (`error_decay`).
`set_difficulty(0..2)` sets presets.

## FX: `fx/`
`ShakeCamera` (trauma shake, `follow`, `focus_on(point, zoom)`),
`FloatingText.spawn(parent, pos, text, color)`, `HitSpark.spawn(parent, pos, color)`.
