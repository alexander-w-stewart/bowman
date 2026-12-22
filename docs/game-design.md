# Bowman (one-pager)

**Pitch:** a 2D stick-figure archery game. Walk a little, then shoot: drag back to aim and draw, let go to loose the arrow. Gravity and wind do the rest.

**Platform:** PC (Windows first), mouse or controller. Godot 4.7, GDScript, 1920×1080 base resolution.

## Controls
- **Mouse:** click anywhere, drag back (like a slingshot), release. The further you drag, the harder the shot. Right-click cancels.
- **Controller:** pull the right stick back to aim and draw, let it spring back to shoot (or press RT). B cancels.
- **Draw time:** the bow takes 0.6 s to come to full draw. Releasing sooner still shoots in the aimed direction but weaker: the shot has exactly the power the bow shows, down to 30% for an instant shot.
- **Sprint:** Shift, or the left-stick click. 1.7× walking speed; not while the bow is drawn. Settings (main menu) chooses Hold (default: sprint while held) or Toggle (a press turns it on until pressed again or you stop).
- **Crouch:** (a low half-kneel, back knee almost on the ground) hold S / down, d-pad down, or push the left stick down. Lower, so arrows aimed at your head can fly over; you creep at 35 % speed (stick down and a little sideways). Settings sets the stick's crouch cone: Narrow 45°, Normal 90° (default), Wide 135°.
- **Slide:** crouch while sprinting forward to slide: lower still, about 180 px in half a second, ending in a crouch. Jump to cancel it.
- **Jump:** Space, or A on a controller. You can shoot in the air, but it counts as moving flat out for accuracy.
- **Walk:** A/D (or the arrow keys) on the keyboard, the left stick or d-pad on a controller. You can walk while drawing, but slower, and the bow sways: a shot loosed on the move leaves along the sway plus a little random spread, so stand still for the best accuracy. In Duel you can walk up to 300 px either side of your starting spot.
- No trajectory preview: judge the shot yourself.
- Esc / P / Start pauses.

## Modes
| Mode | Players | Goal |
|---|---|---|
| Hunt | 1 | Shoot as many birds as possible in 90 s. Consecutive hits build a combo (up to ×5); a miss resets it. Best score is saved. |
| Duel | 2 local players at once, 1 vs computer, or computer vs computer. Lobby: two player cards side by side; Enter (keyboard & mouse) or A (a controller) joins the next free card, pressing it again starts, Esc / B leaves. An empty card is the computer. | Real time: both archers walk, jump and shoot whenever their bow is loaded (1 s reload). Body 34 damage, head ×2, legs ×0.6, 100 HP. The wind shifts every 8 s (optional); new terrain each match. |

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
Sounds, more bird types and power-ups (split arrow, fire arrow), online duel, keyboard-only aiming (two players on one keyboard), a settings screen (volume, preview length).
