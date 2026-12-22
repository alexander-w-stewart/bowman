# Bowman

A stick-figure archery game made with Godot 4.7. Two modes:
- **Hunt**: shoot birds against the clock.
- **Duel**: a real-time shoot-out against another archer: two local players at once (each joins the lobby by pressing Enter on the keyboard or A on a controller) or against the computer, on one of thirteen levels: Hills (open ground, new terrain each match), Cabins (two log cabins facing each other; shoot out of the window, crouch below the sill for cover) or Warehouse (one hall full of wooden boxes that arrows knock about and break, with a raised walkway over each archer: climb the ladder at the back wall with W / stick up, come down with S / stick down) or Building Site (two-deck scaffold towers with ladders and a tower crane holding a pallet of bricks over each top deck: shoot the rope to crush whoever is up there), Pirate Ships (rocking decks, exploding gunpowder kegs, fall overboard and splash), Treehouse Wars (rope bridges you can shoot out plank by plank, beehives), Gold Mine (mine carts that roll over people, TNT, boulders in the roof), Castle Siege (crumbling battlements, a drawbridge on a chain), Haunted Library (rolling library ladders, chandeliers on chains), Market Day (awnings you bounce on, fruit crates that spill slippery fruit), Frozen Fort (an icy floor you slide on, icicles over your head), Big Top (trapezes you ride and leap from, sandbags on balloons, a trampoline) or Wild West (a water tower that topples and sends a wave down the street). See docs/game-design.md for each level.
- Both modes start in a join lobby: press Enter (keyboard & mouse) or A (a controller) to take a player card, and again to start. Hunt can be played alone or by two players competing on score, with a wooden wall between them and health bars: get shot (even by your own arrow) and you lose.
- Controls: walk A/D or the left stick, sprint Shift or click the stick, crouch S or stick down (sprint into a crouch to slide), jump Space or (A), climb ladders W/S or the stick. Shoot by clicking near your archer, dragging back and letting go, or by pulling the right stick back and letting go. Kick with the right mouse button or RB: it hurts and throws the other archer if they're within reach and sends small boxes flying. Tap down twice to taunt.
- Every level has extra things to shoot or kick (windows, lanterns, chickens, a cannon, a seesaw and more) and a few easter eggs to find, plus a secret level. See "Easter eggs and extras" in docs/game-design.md.

The stick-figure pieces live in [`stickkit/`](stickkit/README.md) and are built to be reused in other games. See [docs/game-design.md](docs/game-design.md) for the design.

## Run
1. Download Godot 4.7.2 (Standard, Windows 64-bit) from https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip.
2. Extract it into `engine/`, then create empty `engine/.gdignore` and `engine/._sc_` files (self-contained mode). The `engine/` folder is not committed.
3. Run `run-editor.cmd` and press F5.

## Layout
```
stickkit/   reusable: rig, bow/arrow, aim, AI, health/hurtboxes, FX
game/       Bowman only: modes (hunt, duel), birds, world, UI, Game autoload
game/dev/   kit_showcase.tscn (gallery), sandbox.tscn (test bench), input_smoke_test.tscn
addons/     godot_mcp_toolkit (lets Claude Code drive the editor)
```

## Claude Code / MCP
The setup is the same as Laurasia's. `.mcp.json` starts the `godot-mcp-toolkit` server, and the editor plugin in `addons/godot_mcp_toolkit` must be enabled (it already is). Open the editor first, then start Claude Code in this folder. If Laurasia's editor is open at the same time, the plugin picks the next free port.

## Testing from the command line
```
engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://game/dev/input_smoke_test.tscn
engine\Godot_v4.7.2-stable_win64_console.exe --headless --path . --fixed-fps 60 --quit-after 9000 -- --duel-ai
```
The user arguments `--duel-ai`, `--duel` and `--hunt` (after `--`) jump straight into a mode; add `--cabins` or `--warehouse` to play the Duel on that level.
