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
- A play-call screen with play diagrams. Six offensive plays from two formations, and seven defensive calls from a 4-3 front (Cover 2, Cover 3, Cover 1 Man, Man Blitz, Cover 4, Cover 2 Man, Goal Line).
- A play designer for both sides of the ball: make your own formations, dropback passes and defensive calls, save them, and call them in the game.
- Passing with a button per receiver: tap to lob, hold for a bullet. The ball is led to where the receiver will be.
- Ball-carrier moves: sprint, juke, spin, truck, dive.
- Blocking, pass rush, man and zone coverage, pursuit and tackling, all driven by player ratings.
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
| Throw to a receiver | J K L I O | X A B Y RB | Square Cross Circle Triangle R1 |
| Throw the ball away | R | Click right stick | R3 |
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
| Dive tackle | J | X | Square |
| Fight off a block (tap) | K | A | Cross |
| Run to where the pass is coming down (hold) | I | Y | Triangle |

In a two-player game the keyboard player moves with WASD or the arrows and everything else is the same.

**Defense.** Your defender has a ring under him. He plays his assignment by himself until you move the stick; from then on he is yours until you switch to someone else. Tackles happen on contact. A dive reaches further but leaves him on the ground if it misses. If you intercept a pass you run it back yourself, toward the camera.

**Passing.** Each receiver has a coloured icon over his head showing his button. A quick tap throws a lob, a short press throws a touch pass, and holding the button about a quarter of a second throws a bullet. The quarterback cannot throw once he crosses the line of scrimmage. If you leave the stick alone after the snap he takes his drop on his own.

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
| Every receiver | 5- and 10-yard in, 5- and 10-yard out, slant, curl, go, crosser, drag, corner, skinny post, fat post, spot curl |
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
| Flat (left, right), hook (left, right), middle hook | Drops into a short zone |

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

Roughly in order: live kickoff and punt returns, penalties and fumbles, timeouts and clock management, audibles and hot routes, a bigger playbook (and running plays in the designer), a season mode, real models and animation, sound.

## Contributing

Issues and pull requests are welcome. Please keep contributions original: no names, logos, rosters, art, audio or code from real leagues or commercial games.

## License

[MIT](LICENSE).
