# Bowman (one-pager)

**Pitch:** a 2D stick-figure archery game. Walk a little, then shoot: drag back to aim and draw, let go to loose the arrow. Gravity and wind do the rest.

**Platform:** PC (Windows first), mouse or controller. Godot 4.7, GDScript, 1920×1080 base resolution.

## Controls
- **Mouse:** click anywhere, drag back (like a slingshot), release. The further you drag, the harder the shot. Right-click cancels.
- **Controller:** pull the right stick back to aim and draw, let it spring back to shoot (or press RT). B cancels.
- **Draw time:** the bow takes 0.6 s to come to full draw. Releasing sooner still shoots in the aimed direction but weaker: the shot has exactly the power the bow shows, down to 30% for an instant shot.
- **Sprint:** Shift, or the left-stick click. 1.7× walking speed; not while the bow is drawn. Settings (main menu) chooses Hold (default: sprint while held) or Toggle (a press turns it on until pressed again or you stop).
- **Crouch:** (a low, hunched half-kneel, back shin on the ground) hold S / down, d-pad down, or push the left stick down. Lower, so arrows aimed at your head can fly over; you creep at 35 % speed (stick down and a little sideways). Settings sets the stick's crouch cone: Narrow 45°, Normal 90° (default), Wide 135°.
- **Kick:** right mouse button, or RB on a controller. The front leg snaps out to about 100 px in front (a third of a second, then 0.5 s before the next). Another archer it reaches takes 10 damage and is thrown back (and off a ladder); a loose box, keg or fruit flies off (a small box about 500 px, a heavy one much less); a fixed block (merlon, ice, beam) cracks as if shot. Not while climbing or sliding; works in the air. The computer kicks anyone who comes within reach. There is no invisible line between the players: on every level but Cabins (walled rooms) and Pirate Ships (two ships) they can walk right up to each other - and past: each archer turns to face the other once they have crossed. With the mouse, a right click while drawing also lets the arrow down.
- **Taunt:** tap down (S / stick down) twice quickly. The archer dances for a second; an arrow that hits mid-taunt does 5 extra damage.
- **Slide:** crouch while sprinting forward to slide: lower still, about 180 px in half a second, ending in a crouch. Jump to cancel it.
- **Jump:** Space, or A on a controller. You can shoot in the air, but it counts as moving flat out for accuracy.
- **Walk:** A/D (or the arrow keys) on the keyboard, the left stick or d-pad on a controller. You can walk while drawing, but slower, and the bow sways: a shot loosed on the move leaves along the sway plus a little random spread, so stand still for the best accuracy. In Duel you can walk up to 300 px either side of your starting spot.
- No trajectory preview: judge the shot yourself.
- Esc / P / Start pauses.
- **Full screen:** on or off in Settings (saved). Wider or taller screens than 16:9 show more of the scene instead of black bars.
- **After a duel:** Rematch (same level), Random map (same players and options on a random other level; the Moon only once found) or Main menu.

## Modes
| Mode | Players | Goal |
|---|---|---|
| Hunt | 1, or 2 local players at once (same join lobby as Duel; an empty card means nobody) | Shoot as many birds as possible in 90 s. With two players a wooden wall splits the field; each player has their own half, score, combo and health bar (100 HP, as in Duel). Arrows hurt both hunters: the other player's, and your own once it has been in the air 0.25 s (a shot straight up comes back down on you). Being shot down loses on the spot; otherwise the higher score wins when time runs out. Consecutive hits build a combo (up to ×5); a miss resets it. Best score is saved. |
| Duel | 2 local players at once, 1 vs computer, or computer vs computer. Lobby: two player cards side by side; Enter (keyboard & mouse) or A (a controller) joins the next free card, pressing it again starts, Esc / B leaves. An empty card is the computer. | Real time: both archers walk, jump and shoot whenever their bow is loaded (1 s reload). Body 34 damage, head ×2, legs ×0.6, 100 HP. The wind shifts every 8 s (optional). The lobby picks the level (saved). |

## Duel levels
| Level | Layout |
|---|---|
| Hills | Open ground, new random terrain each match (distance 1300–2000 px). Both archers may walk the whole valley, up to and past each other. |
| Cabins | Two two-storey log cabins facing each other, 1300–1700 px apart. Each archer is in the upper room and can walk, crouch and jump inside it; the walls, floor, ceiling and roof stop arrows, so you shoot out of the window (sill 125 px, top 320 px above the floor). Standing, only head and shoulders show above the sill; crouching right under the window hides you completely, while further back an arrow dropping in through the window can still reach you. |
| Warehouse | One brick hall, archers 1100–1400 px apart on the same concrete floor, with stacks of wooden boxes between them and a two-box stack of cover in front of each archer. The ceiling stops high lobs and there is no wind indoors. Each arrow pushes the box it hits (small boxes fly, big ones barely move) and sticks in it; the third hit breaks it into planks. Boxes block walking, pile against archers and can be jumped onto (one box high); a box that hits an archer fast does 3–15 damage. Over each archer is a raised wooden walkway (280 px up, from the back wall to just past their start) with four boxes on it, two stacked at the front edge for cover; a ladder at the back wall leads up. Up (W, up arrow, d-pad or left stick up) climbs, down (S / stick down) climbs down, also from the top; jump lets go. The walkway is solid: arrows stick in it, so standing under it is cover from lobs. |
| Building Site | Outdoors (with wind), towers 1700–2000 px apart. Each archer starts in front of a scaffold tower: a lower deck 240 px up (ladder from the ground at the back) and a shorter top deck 480 px up (ladder from the lower deck). Boxes as cover on the ground, the lower deck's front edge and the top deck. A yellow tower crane stands in the middle (arrows fly through its lattice); from its jib a rope holds a pallet of bricks over each top deck. Shoot a rope and its pallet drops: 40–60 damage to an archer it lands on, it smashes the top deck (everything on it falls to the lower deck) and comes to rest there as new cover. |
| Pirate Ships | Two ships rocking on the sea (the deck carries you as it moves), 1500–1800 px apart. A rope ladder climbs to each crow's nest. Barrels at the bow for cover; gunpowder kegs explode when shot (35 damage at the middle, less further out), throwing boxes and archers and setting off other kegs. Fall overboard: 20 damage and you climb back aboard. |
| Treehouse Wars | A big tree each with two treehouse floors (250 and 500 px up) joined by ladders, and a rope bridge to a smaller tree. Archers start on the lower floor. Each bridge plank breaks with one arrow. Beehives hang from branches over the bridge and the ground in front: shoot the rope and the hive falls and a swarm stings anyone near (about 6 HP a second for 7 s). |
| Gold Mine | A mine cut away from the side (no wind): a rock ledge over each side with a ladder at the back wall. Mine carts on the rails roll when shot (low friction) and hurt whoever they run into (up to 30). TNT crates explode. A boulder is wedged in the roof over each archer's spot on a wooden beam: two arrows break the beam and the boulder drops (40–60 damage). |
| Castle Siege | Two stone castles; archers start on the battlements (540 px up) behind stone merlons that crack and break (two hits each). Ladders link the ground, first floor and battlements. The gate is closed by a raised drawbridge on a chain: shoot the chain and it slams down over the moat (30 damage to anyone it lands on) and opens the way into that castle. Archers can walk the whole field. |
| Haunted Library | Indoors. Tall and low bookcases you stand on, each with a rolling library ladder: while on one, left/right rolls it along its rail. Stacks of books for cover. Chandeliers hang from chains over the tall bookcase and over each archer's spot: shoot the chain and it crashes down (35–50 damage) and shatters. |
| Market Day | Two shops with a balcony (ladder at the side) and a roof. Market stalls' striped awnings are trampolines: land on one and you fly about 490 px up (onto the balcony or the roof); hold down to stand on it. Fruit crates burst into rolling fruit that is slippery underfoot. |
| Frozen Fort | Two ice forts on a frozen field: the ground is slippery (you speed up and slow down slowly). Each archer starts under their fort's ice shelf with four icicles over their head: shoot the other side's icicles to drop them (20–30 damage). Ice blocks crack, then shatter (two hits); snowmen are cover. Ice ladders up to the shelf and the top. |
| Moon (secret) | Found in the lobby (see Easter eggs). Cratered grey ground, a lander and a flag; low gravity (jumps about 3× as high and floaty, arrows drop a third as fast), no wind. |
| Big Top | A circus tent (no wind). Archers start on high platforms (480 px up, ladder from the ring). A trapeze swings out from each platform: jump on and it carries you; leap off and you keep its speed - across to the other trapeze, if you time it. Balloons hold sandbags over the platforms: pop one to drop the bag (40–60). A trampoline in the ring. |
| Wild West | A saloon and a bank with balconies and ladders, barrels for cover, and a water tower in the middle on two wooden legs (three hits each; you can walk past them, but arrows hit them). Break a leg and the tank topples that way and a wave sweeps the street on that side: 15 damage and a knock-down to anyone on the ground (balconies are safe). |

## Easter eggs and extras
Hidden things for players to find (all in `game/extras/`; `Extras` wires the common ones into Duel and Hunt).

**Everywhere**
| What | How |
|---|---|
| Golden arrow | About one match in three, one loose box glints gold now and then. Break it and a golden arrow drops; walk over it. Your next shot flies dead straight (no gravity, no wind) and does double damage. |
| Robin Hood | An arrow that lands within 16 px of the tip of an arrow already stuck there splits it: "ROBIN HOOD!". |
| The sun | Outdoors, hit the sun with three arrows: it puts on sunglasses and the sky turns to sunset. |
| Headband | A headshot knocks the headband off. Walk over it: the owner puts it back on, the other archer wears it as a trophy. |
| Kicked arrows | Kick an arrow stuck in the floor or a wall: it flies out again (8 damage). |
| Taunt / dance-off | Tap down twice to taunt (+5 damage if shot meanwhile). If both archers taunt within 2 s of each other, it becomes a dance-off with confetti (the computer joins in sometimes). |

**In the lobby**
| Code | Effect |
|---|---|
| Up up down down left right left right B A (keys or d-pad and pad buttons) | Party mode: party hats, confetti trails behind arrows. Again to turn off. |
| Wiggle the level picker left/right across Hills 10 times quickly | Unlocks the **Moon** (saved): low gravity for jumps, arrows and rocks, no wind, craters, the Earth in a starry sky, a lander and a flag. |

**Levels**
| Level | Extras |
|---|---|
| Hills | Three chickens. Kick one and it flies off squawking; shoot one and it goes up in feathers. |
| Cabins | Glass in the windows: the first arrow through shatters it. |
| Warehouse | Glass in the high windows. |
| Building Site | A seesaw in the middle (with a box on it). Land on one end from a height (or drop something heavy on it) and whoever stands on the other end flies up. |
| Pirate Ships | A cannon at each stern: kick it to fire a cannonball at the other ship (explodes, 30 damage near the middle; 10 s reload). Six arrows in a sail bring it down and that ship stops rocking. A parrot hops between the crow's nests when an arrow comes near. A rubber duck bobs between the ships: shoot it and it squeaks. |
| Treehouse Wars | Pine cones on the branch tips: shoot them and three drop (6 damage each, "BONK!"). |
| Gold Mine | Lanterns over the TNT and the middle: shoot one and it drops and sets the floor alight for 4 s (8 damage a second, sets off TNT). |
| Castle Siege | An iron portcullis hangs on a chain inside each gate. Shoot the chain and it slams down (25 damage to anyone under it) and shuts the way through for walking; arrows fly between the bars. |
| Haunted Library | Now and then a book flies off a shelf by itself (5 damage) and a ghost shows for 3 s nearby. Shoot it for +10 HP. |
| Market Day | Lanterns under the balconies; glass in the shop windows; two chickens. |
| Frozen Fort | Kick a snowman and its head rolls off across the ice, hurting whoever it runs into. |
| Big Top | A circus cannon beside each platform: stand at it and press up to be fired across the tent. A seesaw in the ring. |
| Wild West | Swinging saloon doors (kick them to slap whoever is on the other side: 5 damage); a hay cart on each side: climb in and crouch, and the computer can't see you to aim; glass windows; three chickens. |
| Hunt | A bird flying low over a hunter may land on their head and sit there until they jump. |

## Birds (Hunt)
| Bird | Points | Notes |
|---|---|---|
| Bird | 100 | Wavy flight |
| Swift | 200 | Small, fast, straight |
| Goose | 50 | Big, slow, needs two arrows |
| Golden | 500 | Rare, swoops |

Spawns speed up over the round.

## Computer opponent
Simulates the arrow's flight to find a shot, checks the best candidates for walls and ground in the way (so it shoots out of windows, and aims at the head when the chest is behind cover), then adds error. Each shot at the same target gets more accurate. Easy / Normal / Hard set the error and thinking time.

## Reuse
Everything generic lives in `stickkit/` (see its README) for future stick-figure games. Bowman-only code lives in `game/`.

## Later ideas
Sounds, more bird types and power-ups (split arrow, fire arrow), online duel, keyboard-only aiming (two players on one keyboard), a settings screen (volume, preview length).
