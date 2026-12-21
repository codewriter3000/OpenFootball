# Open Football

An open source American football game for [Godot 4](https://godotengine.org), in the style of console football sims: call a play, read the defense, throw to a receiver with his button, and make people miss after the catch.

You can play a full game against the computer, play a friend on the same screen, or practise on offense one drive at a time. It is still early: the football is complete enough to play a game from kickoff to final whistle, but there are no penalties, fumbles, seasons or sound yet.

Everything here is original. The teams, players and art are fictional, and nothing is taken from any commercial game.

## What is in it

- 11-on-11 football in 3D with a behind-the-offense camera.
- Three ways to play: **1 Player vs CPU**, **2 Players head to head** on one screen, and a **Practice drive** (offense only, no clock).
- Full games: four quarters with a running clock, score, changes of possession, halftime, and sudden-death overtime.
- Offense and defense are both playable. On defense you call the play, pick a defender, and chase, dive, shed blocks and play the ball yourself.
- Keyboard, Xbox controllers and PlayStation controllers, with the right button names on screen for each. In a two-player game each person has their own device.
- A play-call screen with play diagrams. Eight offensive plays from two formations, and eight defensive calls from a 4-3 front (Cover 2, Tampa 2, Cover 3, Cover 1 Man, Man Blitz, Cover 4, Cover 2 Man, Goal Line).
- Pass protection you can change at the line (slides, half-slides, man, fan, naked, boot and more), hot routes, and pass rushers with their own gaps, techniques and moves.
- A play designer for both sides of the ball: make your own formations, dropback passes and defensive calls, save them, and call them in the game.
- Passing with a button per receiver: tap to lob, hold for a bullet. The ball is led to where the receiver will be.
- Three ways to catch it (aggressive, on the run, possession) and three ways to defend it (intercept, swat, hit the receiver). Whoever gets his hands to the ball first makes the play on it.
- Pocket movement on the right stick, with a sidestep to make a rusher miss.
- Ball-carrier moves: sprint, juke, spin, truck, dive.
- On defense: strafe, a big hit or a sure wrap-up tackle.
- Blocking, pass rush, man and zone coverage, pursuit and tackling, all driven by player ratings. Zone defenders with nobody to cover come up on a quarterback who leaves the pocket.
- Punts, field goals and extra points, decided by the kicker's ratings. Interceptions are run back live.
- Players built and animated entirely in code. No art files.

Not in yet: live kickoff and punt returns, blocked kicks, penalties, fumbles, timeouts, audibles, running plays in the designer, seasons, sound.

## Run it

You need **Godot 4.8** or newer (standard build, not .NET).

```sh
godot --path .            # play
godot --editor --path .   # open in the editor
```

The first time, let Godot import the project once (opening the editor does this, or run `godot --headless --import --path .`).

The game opens on a menu. Options after `--` skip it or change how it runs:

| Option | What it does |
|---|---|
| `--mode=1p`, `--mode=2p`, `--mode=practice` | Start straight in that mode |
| `--quarter=N` | Quarter length in seconds (the menu offers 2, 3, 5 and 8 minutes) |
| `--team=0` or `--team=1` | Which team player one takes |
| `--autoplay` | The computer plays every side: `godot --path . -- --autoplay --mode=1p` watches a whole game |
| `--seed=N` | Fixed random seed |
| `--playbook=PATH` | Use a different file for your saved plays |

## Two players

Choose **2 Players** on the menu. Each person then presses Enter on the keyboard, or A (Cross on a PlayStation controller) on their own controller, to join. Any mix works: two controllers, or one controller and the keyboard. The first to join is player one and picks the team.

When it is time to call a play the screen splits: player one's cards are on the left, player two's on the right, each with a cursor in that player's colour. Both choices are visible, as they would be on a shared couch. The teams line up once both have called.

If a controller comes unplugged during a game, the game pauses until it is back.

## Controls

A PlayStation controller uses the same positions with its own names: Cross for A, Circle for B, Square for X, Triangle for Y, L1 / R1 for LB / RB, L2 / R2 for LT / RT. The pause menu shows all three sets side by side.

**Offense**

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Move | WASD or arrows | Left stick | Left stick |
| Sprint | Shift | RT | R2 |
| Pick a play | Arrows, then Enter or Space | Stick or D-pad, then A | Stick or D-pad, then Cross |
| Open the play designer (while picking a play) | F | Y | Triangle |
| Snap | Space | A | Cross |
| Show play art before the snap | Tab (hold) | LT | L2 |
| At the line: protection menu | Q | LB | L1 |
| At the line: hot route menu | E | RB | R1 |
| At the line: joker (flip the slide) | R | Click right stick | R3 |
| Throw to a receiver | J K L I O | X A B Y RB | Square Cross Circle Triangle R1 |
| Step around the pocket | | Right stick (hold) | Right stick (hold) |
| Sidestep a rusher | Q / E | Right stick (flick) | Right stick (flick) |
| Throw the ball away | R | Click right stick | R3 |
| Ball in the air: aggressive catch | I | Y | Triangle |
| Ball in the air: catch on the run (RAC) | J | X | Square |
| Ball in the air: possession catch | K | A | Cross |
| Juke left / right | Q / E | Right stick | Right stick |
| Spin | L | B | Circle |
| Truck | K | A | Cross |
| Dive | J | X | Square |
| Pause and control list | Esc | Start | Options |

**Defense**

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Move / sprint | WASD / Shift | Left stick / RT | Left stick / R2 |
| Pick your defender before the snap | Q / E | LB / RB | L1 / R1 |
| Switch to the defender nearest the ball | L | B | Circle |
| Strafe (hold); with sprint, a fast shuffle | Space | LT | L2 |
| Aggressive tackle | J | X, or flick the right stick | Square, or flick the right stick |
| Conservative tackle; fight off a block (tap) | K | A | Cross |
| Ball in the air (hold): go for the interception | I | Y | Triangle |
| Ball in the air (hold): swat it down | J | X | Square |
| Ball in the air (hold): let him catch it and hit him | K | A | Cross |

In a two-player game the keyboard player moves with WASD or the arrows and everything else is the same.

**Defense.** Your defender has a ring under him. He plays his assignment by himself until you move the stick or press one of his buttons; from then on he is yours until you switch to someone else. Running into the ball carrier tackles him. The two tackle buttons are a choice:

- An **aggressive** tackle leaves his feet, in the direction of the stick or the flick. If it lands the runner is stopped where he stands and driven back, and a receiver who has only just caught the ball may lose it. Jukes and spins work better against it, and a miss leaves the defender on the ground.
- A **conservative** tackle breaks down and wraps up. It reaches a little further than a plain tackle, is surer, and is hard to juke, but the runner falls forward for an extra yard. A miss only leaves the defender off balance.

Holding **strafe** keeps him square to the ball and shuffling: slower, but he changes direction at once. Add sprint for a faster shuffle.

With the ball in the air the same three buttons play the pass, for as long as one is held. Holding one also runs him there unless you steer him yourself.

- **Intercept**: he goes up for it. The best chance of a pick, few deflections, and if he comes down with nothing he stumbles.
- **Swat**: he goes up to knock it away. If he gets to the ball first it usually works, and it never catches it.
- **Hit the receiver**: he leaves the ball alone and tackles the receiver the moment he catches it, with a chance of jarring it loose.

If you intercept a pass you run it back yourself, toward the camera.

**Passing.** Each receiver has a coloured icon over his head showing his button. A quick tap throws a lob, a short press throws a touch pass, and holding the button about a third of a second throws a bullet. A ring fills round the icon while the button is down and names the pass you would throw by letting go. The quarterback cannot throw once he crosses the line of scrimmage. If you leave the sticks alone after the snap he takes his drop on his own.

The left stick runs with him. The right stick is for the pocket: held, he walks that way with his eyes downfield, and a throw from there is more accurate than one on the run. Flicked, he sidesteps. A sidestep away from a rusher roughly halves the chance of a sack; one toward him does nothing.

While he stands in the pocket he is going through his reads: ball up in both hands, head turning from one receiver to the next. He is slow to get moving like that, so the right stick is how he avoids a rusher. Sprinting out of the pocket or crossing the line ends it.

**Calls at the line.** Before the snap on any pass play the quarterback can change the protection and the routes. Left and right are always the offense's. The ball cannot be snapped while a menu is open, and everything goes back to normal for the next play.

In the protection menu, left, up and right make the calls on a page and down turns to the next one.

| Call | What it does |
|---|---|
| 5-0 Man | Each lineman takes a man and stays with him. The usual call |
| Slide Left / Right | All five linemen take the next gap that way. Strong on that side, weak behind it |
| Half-Slide Left / Right | The center and that side slide; the other guard and tackle block man, and a back who stays in helps them |
| Big on Big | Linemen take linemen, the back takes a blitzing linebacker |
| Fan | Guards and tackles block out. Strong on the edges, weaker inside |
| Tom | The tight end, or the back if there is none next to the line, bumps the edge rusher and then goes out |
| Stay | The back and tight end stay in to block |
| Scan | The back stays in and looks from the inside out on both sides |
| Free Release | The back goes straight out instead of blocking |
| Mike | Points out a linebacker, so the line is not late to him if he blitzes. Press again for the next one |
| Naked (play action) | The quarterback rolls away from the fake with nobody in front of him |
| Boot (play action) | The same with a guard pulling out to lead him |
| Joker (its own button) | Flips a slide or half-slide to the other side |

In the hot route menu, press a receiver's throw button, then left for a slant, right for an out, up for a go, down for a hitch, or K / A / Cross for a flat.

When there are more rushers than blockers, the one left free is always the one furthest from the ball. On a naked it is the edge rusher on the side the quarterback rolls to.

**Pass rush.** Every rusher has a gap (A to D, from the center out) and a technique, worked out from where he lines up. He goes through his gap with a bull rush, a speed rush, a swim or a rip, whichever suits him, and tries another if the first one stalls. How long a block lasts depends on both men's ratings, the move, the protection, and whether the blocker got square in front of him.

**Catching.** Once the ball is away, the receiver it is going to shows three buttons. Press one before it arrives to tell him how to catch it; press nothing and he makes an ordinary catch.

- **Aggressive**: he jumps and meets the ball early. Much the best in a crowd and against a defender in front of him, slightly worse when he is open, and he lands flat-footed.
- **Run after catch**: he takes it in stride and keeps his speed. Costs nothing in space; in a crowd it is the likeliest to be dropped or knocked loose.
- **Possession**: the surest hands, and the best when he has to stretch. He goes to ground with the ball, so the play ends where he caught it.

**Tuning the passes.** The ball speed for each kind of pass, and how long a button has to be held for each, are in [scripts/core/pass_tuning.gd](scripts/core/pass_tuning.gd). Change the numbers there and the next run uses them.

**Who gets the ball.** Whoever's hands the ball reaches first makes the play on it. A defender standing in front of the receiver on the ball's path gets it first; one behind him does not. Defenders in coverage work out whether they can beat the ball to a point on its path and step in front of it if they can; otherwise they break on where it is coming down. A ball coming down over a man's head is out of his reach unless he has gone up for it, which is what the aggressive catch, the interception and the swat do. A defender who gets there first with the receiver fighting him for it makes fewer plays than one with a clean look. If he misses, the receiver still has his chance, and a ball the receiver drops can still be picked off by a defender who has not had his go.

**Running.** A juke only fools a tackler if you juke away from him just before contact. A dive gains an extra yard or two and ends the play.

## Game rules

- Four quarters. The clock runs during a play and keeps running to the next snap (15 seconds come off, 7 in the last two minutes of a half). It stops for an incomplete pass, a runner going out of bounds, a score and a change of possession. A play that starts in time is finished.
- Kickoffs are not played out: the receiving team starts at its own 25.
- On fourth down the play-call screen adds **Punt** and **Field Goal**. Both are decided by the kicker: there is no rush and no return. A missed field goal gives the ball to the other team where it was kicked from, or at the 20 if that is closer to their goal line.
- After a touchdown, choose **Extra Point** (a kick, one point) or run any play from the 2 for two points.
- Failing on fourth down gives the ball to the other team at that spot. An interception is live until the returner is tackled, goes out of bounds or scores.
- A safety is two points, and the scoring team gets the ball at its own 35.
- Level after four quarters: one overtime period, first score wins. Still level at the end of it is a tie.

## Play designer

Press **F** (gamepad **Y** / Triangle) on the play-call screen. It opens on the side of the ball you are calling for; the **Offense** and **Defense** buttons at the top switch sides. Your plays appear after the built-in ones.

**Offense**

- **Formations tab.** Start from a built-in formation and drag players, or pick one with Q / E (LB / RB) and move him with the arrows, D-pad or stick. You need one receiver on the line on each side; the designer says what is wrong until the formation is legal.
- **Plays tab.** Choose a formation, then a route for each receiver.

The routes on offer depend on where a player lines up:

| Player | Routes |
|---|---|
| Every receiver | 5- and 10-yard in, 5- and 10-yard out, slant, curl, go, crosser, drag, corner, skinny post, fat post, hitch, snag |
| Wideout (widest on his side) also gets | comeback, goalline fade |
| Slot or tight end also gets | wheel, flat |
| Running back | swing left/right, flat left/right, go, corner, angle, bump and release, curl, wheel |

A player lined up next to the tackle always counts as a tight end. He and the back can also stay in to pass block.

When the ball is on or inside the opponent's 5, every wideout's go route becomes a goalline fade, in built-in plays too.

**Defense**

- **Formations tab.** Start from 4-3 Base, 4-3 Pressure or Prevent and move the eleven defenders. Nobody may be offside, more than 20 yards deep, or on top of a teammate.
- **Plays tab.** Choose a formation, then a job for each defender:

| Job | What he does |
|---|---|
| Rush | Goes after the quarterback |
| Man on X, H, Z, Y or RB | Covers that player. He lines up across from him, at the depth you gave him, wherever the offense puts him |
| Deep third (left, middle, right), deep half (left, right) | Drops into a deep zone |
| Deep middle hole | Runs back down the middle to 20 yards, under the safeties (the Tampa 2 linebacker) |
| Flat (left, right), hook (left, right), middle hook, short middle | Drops into a short zone |

A play can be saved once all eleven have a job. The diagram shows rushers in red, man coverage in purple, deep zones in blue and short zones in yellow.

Plays are saved in `playbook.json` in Godot's user data folder (on Linux, `~/.local/share/godot/app_userdata/Open Football/`). Use `godot --path . -- --playbook=PATH` for a different file.

Bindings live in [scripts/input/input_setup.gd](scripts/input/input_setup.gd).

## How it is put together

World units are yards. The offense always drives toward -Z. When the ball changes hands the rules do not turn round: the 22 players are rebuilt from the other team, the ball position is mirrored, and the stadium is rotated instead.

| Folder | What is there |
|---|---|
| [scripts/core](scripts/core) | Constants, field maths, player and team data, the two fictional teams |
| [scripts/plays](scripts/plays) | Formations, route shapes, who may run which route, the built-in and custom playbooks |
| [scripts/game](scripts/game) | The match state machine, drive rules, the game clock and score, kicking, blocking and tackling rules |
| [scripts/players](scripts/players) | Player movement and the code-built figure |
| [scripts/ai](scripts/ai) | Route running, blocking, pass rush, coverage, pursuit, interception returns, CPU play calling |
| [scripts/ball](scripts/ball) | Ball flight, pass leading, catch resolution |
| [scripts/input](scripts/input) | Input bindings per player, button names per controller, the human input provider, and the bot |
| [scripts/ui](scripts/ui), [scripts/camera](scripts/camera), [scripts/field](scripts/field) | Start menu, HUD, play-call screen, play designer, pause menu, camera, stadium |

Three design choices matter if you want to change things:

1. **The rules never touch rendering.** [FootballMatch.step](scripts/game/match.gd) advances the whole game by one tick and can run without a window. That is what makes the simulation tests below possible.
2. **Whoever controls a team is an `InputProvider`.** A person is [HumanInput](scripts/input/human_input.gd); the [BotInput](scripts/input/bot_input.gd) makes the same decisions in code. One provider runs its team's offense and its defense, and the game does not know whether it is a person.
3. **A practice drive is a match with no [GameState](scripts/game/game_state.gd).** The score, clock and possession live in that one class, which has no scene dependencies. Without it the match plays one drive at a time, as the first version of the game did.

Each player in a two-player game gets a private copy of the input actions (`p1_snap`, `p2_snap`, ...) bound to their own device; see [input_setup.gd](scripts/input/input_setup.gd). Godot already maps Xbox and PlayStation controllers onto the same buttons, so only the names differ, and those are in [glyphs.gd](scripts/input/glyphs.gd).

Adding a play is a few lines in [offense_playbook.gd](scripts/plays/offense_playbook.gd): pick a formation and give each player a route or a block. The play-call screen draws its diagram automatically, and the tests check it is a legal formation.

## Tests

```sh
godot --headless -s tests/run_tests.gd      # unit tests for the rules and maths
godot --headless -s tests/sim_drives.gd     # the bot plays 300 drives; checks the stats look like football
godot --headless -s tests/sim_games.gd      # two bots play 20 full games; checks they finish and the totals are sane
godot --headless -s tests/input_smoke.gd    # plays a practice drive through simulated keyboard and gamepad input
godot --headless -s tests/game_smoke.gd     # menu, a two-player game on two devices, the defensive designer, one player vs CPU
```

The two smoke tests run in real time (about a minute each) and ignore any real controller that is plugged in. They show the game responds to each device's events; they cannot show that a particular physical controller works.

The game simulation prints points per team, punts, field goals, extra points, interceptions and returns. Pass `-- --games=N --seed=N --quarter=S --verbose` to vary it.

The drive simulation prints completion rate, yards per attempt, yards per carry, sack rate, interception rate and the share of drives that score, and fails if any of them leaves a sanity range. Use it when tuning: change a number, run it, see what moved. Pass `-- --drives=N --seed=N` to vary it.

To see why a single play went the way it did:

```sh
godot --headless -s tests/trace_play.gd -- --play="PA Post" --defense="Cover 3" --seed=3 --watch=X,CB1
```

## Roadmap

Roughly in order: live kickoff and punt returns, penalties and fumbles, timeouts and clock management, changing the play at the line, line stunts, a bigger playbook (and running plays in the designer), a season mode, real models and animation, sound.

## Contributing

Issues and pull requests are welcome. Please keep contributions original: no names, logos, rosters, art, audio or code from real leagues or commercial games.

## License

[MIT](LICENSE).
