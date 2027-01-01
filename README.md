# Open Football

An open source American football game for [Godot 4](https://godotengine.org), in the style of console football sims: call a play, read the defense, throw to a receiver with his button, and make people miss after the catch.

You can play a full game against the computer, play a friend on the same screen or online, practise on offense one drive at a time, work on one skill at a time in the skills trainer, or run a franchise: make a league of your own teams, draft the players, and play season after season. It is still early: the football is complete enough to play a game from kickoff to final whistle, but there are almost no penalties, no fumbles after a tackle, and no sound yet from the players or the ball.

The teams, players and art are fictional and made for this game, and nothing is taken from any commercial game. The typeface is IBM Plex, under its own open license.

## What is in it

- 11-on-11 football in 3D with a behind-the-offense camera.
- Six ways to play: **1 Player vs CPU**, **2 Players head to head** on one screen, **Online** against somebody on another computer, a **Practice drive** (offense only or defense only, no clock), a **Franchise**, and a **Skills Trainer**.
- A skills trainer with twelve short drills at three levels, scored rep by rep, with personal bests.
- Franchise mode: a league of 4 to 1000 teams that you name, place and colour; a fantasy draft of 53-man rosters; depth charts; seasons with a schedule, division alignment, playoff seeding and playoff bracket you set yourself; and a rookie draft every offseason.
- Full games: four quarters with a clock that runs between plays, timeouts, two-minute warnings, a no-huddle, a spike, a kneel, chewing the clock, halftime, and sudden-death overtime.
- Offense and defense are both playable. On defense you see which personnel the offense has sent on, call the play, pick a defender, and chase, dive, shed blocks and play the ball yourself.
- Keyboard, Xbox controllers and PlayStation controllers, with the right button names on screen for each. In a two-player game each person has their own device. The controller vibrates when the player you are steering bumps into somebody, is blocked, or is in a tackle; the harder the hit, the stronger.
- A play-call screen with play diagrams. Forty-six offensive plays from four formations with four personnel groupings, and twenty-four defensive calls from nine formations. Ten real playbooks come on top of those: the 98 plays of the [1975 Delaware](#1975-delaware) Wing-T, the 239 passes of the [2000 Florida](#2000-florida) Fun 'n' Gun, the 496 plays of the [2016 Cardinals](#2016-cardinals), the 137 plays of the [2006 Cowboys](#2006-cowboys), the 221 passes of the [1981 Eagles](#1981-eagles), the 38 plays of the [1966 Packers](#1966-packers), the 47 plays of the [1983 Chargers](#1983-chargers), the 32 calls of the [1985 Chicago Bears](#1985-chicago-bears)' 46 defense, the 77 calls of the [2008 Alabama](#2008-alabama) defense and the 38 calls of the [1998 Wisconsin](#1998-wisconsin) defense. You can keep yourself to a smaller [playbook](#playbook) of your own.
- Pass protection you can change at the line (slides, half-slides, man, fan, naked, boot and more), hot routes, and pass rushers with their own gaps, techniques and moves.
- A play designer for both sides of the ball: make your own formations, passes, runs, option plays, play action passes and defensive calls, save them, and call them in the game.
- Any play flipped to the other side, when you call it or at the line.
- Runs you block yourself: 37 kinds of block, with a direction, a gap, a target and a next job for each man, or one of 13 ready-made schemes.
- Option plays: handoff options, pitch options, RPOs, and RPOs with a keeper. The defender to read is marked.
- Pre-snap motion, drawn into a play in the designer.
- Passing with a button per receiver: tap to lob, hold for a bullet. The ball is led to where the receiver will be.
- Three ways to catch it (aggressive, on the run, possession) and three ways to defend it (intercept, swat, hit the receiver). Whoever gets his hands to the ball first makes the play on it.
- Pocket movement on the right stick, with a sidestep to make a rusher miss.
- Ball-carrier moves: sprint, juke, spin, truck, dive.
- On defense: strafe, a big hit or a sure wrap-up tackle.
- Blocking, pass rush, man and zone coverage, pursuit and tackling, all driven by player ratings. Zone defenders with nobody to cover come up on a quarterback who leaves the pocket.
- Computer defenses with an identity: each is built on Tampa 2, Cover 3, Cover 4 or man coverage and mixes in the rest.
- Everybody's ratings on the field before the snap, at the press of a button.
- Special teams that are played: kickoffs, punts and field goals with a three-press meter, wind, live returns, blocks, muffs, fair catches and fair catch kicks, onside and squib kicks, pooch and rugby punts, drop kicks, and fakes. Interceptions are run back live as well.
- A stadium you can hear: a crowd that murmurs through the whole game and jumps up cheering for a touchdown or an interception, and loudspeakers on the video boards. Before a full game your team runs in to "High School Hero"; any button cuts it short.
- Players and the stadium in play built and animated entirely in code. The only pictures are the menu backgrounds and icons.

Not in yet: penalties other than delay of game, fumbles on ordinary tackles, audibles, sounds from the players and the ball. In the franchise: injuries, trades, contracts and player statistics.

## Run it

You need **Godot 4.8** or newer (standard build, not .NET).

```sh
godot --path .            # play
godot --editor --path .   # open in the editor
```

The first time, let Godot import the project once (opening the editor does this, or run `godot --headless --import --path .`).

The game opens with a splash screen, which any key or button skips, and then a menu. Options after `--` skip it or change how it runs:

| Option | What it does |
|---|---|
| `--mode=1p`, `--mode=2p`, `--mode=online`, `--mode=practice`, `--mode=franchise`, `--mode=trainer` | Start straight in that mode |
| `--side=offense` or `--side=defense` | With `--mode=practice`, the side of the ball you play. Offense if left out |
| `--quarter=N` | Quarter length in seconds (the menu offers 2, 3, 5 and 8 minutes) |
| `--team=0` or `--team=1` | Which team player one takes |
| `--autoplay` | The computer plays every side: `godot --path . -- --autoplay --mode=1p` watches a whole game |
| `--seed=N` | Fixed random seed |
| `--playbook=PATH` | Use a different file for your saved plays |
| `--franchises=DIR` | Keep franchise saves in a different folder |
| `--drill=ID`, `--side=ID`, `--level=1` to `3` (`4` is All-Pro Runner-Up, in `qb_passing` only) | With `--mode=trainer`, go straight to a drill: `oklahoma` (`carrier`, `defender`), `pass_defense` (`man`, `zone`), `qb_passing`, `pocket`, `pass_protection` (`rusher`, `blocker`), `db_break`, `defending_seams`, `pursuit`, `jump_ball` (the Dogfight), `field_goals` (`place`, `drop`), `wacky_kicks` (`place`, `drop`) or `coffin_corner` |
| `--trainer=PATH` | Keep the trainer's personal bests in a different file |
| `--server=ADDRESS` | Use this server for online games instead of the saved one |
| `--online=PATH` | Keep the online settings in a different file |
| `--settings=PATH` | Keep the display and camera settings in a different file |
| `--sliders=DIR` | Keep the custom sliders in a different folder |
| `--players=DIR` | Keep the players you made in a different folder |
| `--no-entrance` | Straight to the kickoff, without your team running in before a full game |
| `--no-splash` | Open on the menu, without the splash screen and its fanfare |

## Two players

Choose **Play Now**, then **2 Players, head to head**. Each person then presses Enter on the keyboard, or A (Cross on a PlayStation controller) on their own controller, to join. Any mix works: two controllers, or one controller and the keyboard. The first to join is player one and picks the team.

When it is time to call a play the screen splits: player one's cards are on the left, player two's on the right, each with a cursor in that player's colour. The offense calls first. Until it has, the defense can look through its calls but not choose one; then it is told the offense's personnel, and picks. The cards themselves are visible to both, as they would be on a shared couch. The teams line up once both have called.

If a controller comes unplugged during a game, the game pauses until it is back.

## Online

Choose **Online Head to Head** on the menu. The first time, put in the address of a server under **Server**; it is remembered.

- **Host a game**: pick your team and the quarter length, and you get a six-character code to give to a friend.
- **Join with a code**: type it, or pick the letters with a controller.
- **Quick match**: play whoever comes along. Quarters are three minutes.

Both players need the same version of the game. Each has the whole screen to himself: the play-call cards, the play art, the calls at the line and the ratings are shown only to the side they belong to. Plays you made in the designer come with you and are sent to the other player's computer, though his screen never lists them. The designer itself is closed during an online game, and the pause menu does not stop the clock.

What you press counts a few hundredths of a second later, more the further away the other player is, so that both computers have it in time. If a connection drops the game waits up to 30 seconds for it to come back. If a player leaves, the game is over.

**The server.** It only introduces the two players and passes messages between them; the game is played on their computers. It is a separate project: [docs/online/server-prompt.md](docs/online/server-prompt.md) describes the protocol and how it is hosted. To try online play on your own machine or network, use the stand-in that the tests use, which has no protection against misuse and does not belong on the internet:

```sh
godot --headless -s tests/stub_relay.gd -- --port=8080
godot --path . -- --server=localhost:8080      # twice
```

Because each computer runs the whole game, somebody with a modified copy could see your play before the snap. Play for fun, not for stakes.

## Franchise

Choose **Franchise Mode** on the menu, then **New league**. A league is saved after every change, in `franchises/` in Godot's user data folder, and you can keep as many as you like.

The pages run along the top. **Q / E** (LB / RB) change page and **Esc** (B / Circle) goes back.

**Setting up.** Before the first draft you decide what the league is:

- **Teams.** From 4 to 1000 of them: press − or +, or type the number in the box. Each has a location, a name, an abbreviation and two colours; type your own or step through the ready-made ones. One team is yours and the computer runs the rest. Find a team by typing part of its name or abbreviation, or list one conference or division at a time. **Conferences and divisions** on the same page adds, names and removes them (up to 8 conferences, each with as many divisions as you like) and moves teams between them. **Use one conference** puts every division into a single conference: conferences then disappear from every page, and you step or type the number of divisions; what you set up is kept when you change the number of teams.
- **Alignment.** The same conferences and divisions with every team laid out (with one conference, the divisions sit side by side): add and remove them, rename them, and move or swap teams between them.
- **Games.** How many games each team plays, how many of them against each division rival and each other conference team (up to eight meetings), how many against other conferences (a number, none at all, or whatever is left over), weeks off, quarter length, whether a level regular-season game goes to overtime, and how the rookie draft is run. The four game numbers can be the same for the whole league or set for each conference on its own, so one conference can play a closed double round robin while two others also play each other. A conference with a single division has no "other conference" games to set. Asking for more meetings lengthens the season to hold them.
- **Schedule.** The season as drawn. Any game can be changed by hand: flip home and away, or trade opponents between two games of the same week.
- **Seeding.** How many teams reach the playoffs, whether division winners always qualify, how many places are kept for the best teams of each conference in a bracket that conferences share, whether teams owed a place are seeded first, and how teams are ranked: by record (with your own points for a win, tie and loss), or by a formula you build from weighted numbers such as win percentage, point difference and strength of schedule. Below that is the list of tiebreakers, which can be switched on and off and put in any order. The page shows who would be seeded where right now.
- **Bracket.** One bracket for the whole league, one per conference, or (with three or more conferences) brackets shared as you choose, such as two conferences in one bracket and the third on its own; the bracket winners then play a championship. Also how many teams; fixed or reseeded after every round; who is at home; and the first-round pairings, which you can rearrange by swapping any two seeds. Conferences in the same bracket are seeded together, so the places not owed to anybody are wild cards open to all of them and teams from different conferences can meet in any round.
- **The odd team out.** When the field is not a power of two, either top seeds get byes, or you switch on the **rescue**: nobody is given a bye to fill the bracket, and whenever a round leaves an odd number of teams, the loser of that round who played the best game (beaten by the fewest points, or scored the most, as you choose) comes back as the lowest seed and the next round is drawn best against worst. It is kept away from the team that just beat it where possible, and a team can be rescued once. The same applies to the championship: three bracket winners are joined by the best of the beaten finalists.

**Uniforms.** Every team wears the same pattern, made from its primary and secondary colour: a primary helmet with a secondary stripe; at home a primary jersey with secondary numbers and sleeve stripes over secondary pants; away a white jersey with primary numbers over primary pants. The Teams page shows both on the real player figure. Numbers that would be hard to read turn white or black, and when the home team's jersey is close to white the visitors wear their colours instead.

**The fantasy draft.** Every team builds its whole roster from one pool of players: 53 rounds in a random order that turns round every round (a snake draft). The computer teams pick the moment it is their turn. Take the player you have selected, let the computer pick for you, or let it finish the whole draft. A full roster is 3 QB, 4 RB, 6 WR, 3 TE, 4 OT, 4 OG, 2 C, 5 DE, 4 DT, 7 LB, 6 CB, 4 S and 1 K; you may stray from that, but not so far that you cannot field a team.

**The roster.** Each of the 23 places on the field has a depth chart. The first name starts. Players can back up several places but start in only one, and each place takes only certain positions (a guard can play tackle; a receiver cannot play quarterback).

**The season.** Each week you can **play** your game on the field or **simulate** it. Every game you do not play is decided at once from the two line-ups, drive by drive, with scores to match what the real engine produces. Leaving a game from the pause menu puts it back unplayed. After the last week the playoffs are seeded by your rules; playoff games cannot end level.

**One side of the ball.** Next to *Play the game* is **You play**: offense and defense, offense only, or defense only. With one side chosen the computer runs your other unit, and those possessions are run through in a few seconds while a panel lists each play. They are played by the same rules as the rest of the game, not simulated. The kicks belong to the offense, and if a pass is intercepted you play the return whichever side you chose. The choice is saved with the league and can be changed before any game.

**Base defenses.** Every team's defense is built on one coverage: Tampa 2, Cover 3, Cover 4 or man. The computer teams get the one that suits their starters best compared with the rest of the league, and may change it after an offseason. The page for the week's game says what your opponent plays. Under **Base defense** you can choose your own team's, or leave it at the best fit; it is used whenever the computer calls your defense. Simulated games are worked out from the ratings alone and do not look at it.

**The offseason.** Everybody is a year older. Young players grow toward their potential, players past thirty slow down, and some retire. Then comes the **rookie draft**, a snake draft with the worst record first and the champions last (or a random order), and after it every roster is cut back to 53: release players, sign free agents, or let the computer sort yours out. The other teams do their own. Then it is the preseason again, where the alignment, the games, the seeding rules and the bracket can all be changed before the next season starts. They are fixed while a season is being played.

## Skills trainer

Choose **Skills Trainer** on the menu, a drill, a side and a level (Rookie, Starter, All-Pro; QB passing also has All-Pro Runner-Up). A set is 8 to 10 reps of a few seconds each. Every rep ends with whether you won it, why, and up to 100 points; the set ends with a summary. The best score for each drill, side and level is kept in `trainer.json` in the game's user folder. Nothing here changes a player's ratings or touches a franchise.

| Drill | You are | You win a rep by | Also measured |
|---|---|---|---|
| Oklahoma drill | The ball carrier or the defender | Getting out of the far end of the lane, or bringing him down before he does. Choose one to five blockers and one to five defenders: the more men, the wider the lane, and each size has its own best | Yards gained |
| Pass defense | A cornerback in man, or a linebacker in a zone | An interception, a breakup or a tight-coverage incompletion. Tackling him after the catch is half points, in yellow. Miss him and he runs it in, for none | Separation when the ball arrives |
| QB passing | The quarterback, with two receivers against two defenders | Finding the receiver to throw to, and completing it to him. At Rookie he is wide open. At Starter there is a man on him, but a step or two off. At All-Pro he is covered well and there is only a small window. All-Pro Runner-Up, just before it, has the same defenders, but a ring on the grass marks the receiver who has the window. Forcing it to the other one seldom works, and is worth little when it does. The receivers do the catching | Accuracy, whether the pass fitted, and whether it was put in the right place |
| QB pocket awareness | The quarterback, with nobody blocking | Completing a pass once somebody comes open. There is no scrambling: you move with the right stick only. The ball cannot be thrown for the first 3 seconds, and the receivers run a different passing concept each rep | Time in the pocket, rushers beaten |
| Pass Protection | The pass rusher or the pass blocker | Reaching the dummy before time runs out, or keeping him from it. A rusher who gets there takes it down in one of five ways, by how he arrives | Time |
| DB break drill | A defensive back | Backpedaling to the marked spot, then being at the receiver before the ball and not letting him catch it. A catch is worth nothing, however good the break | Time from the look to your break, distance from the spot |
| Defending Seams | A free safety, alone against two slot receivers running straight up the field | Being at the receiver before the ball. The quarterback looks at one and throws, or looks at one and then goes to the other; the harder the level, the more often he does that | Time from the look to your break, how near you got before the ball |
| Pursuit | A linebacker, alone against a quarterback, a halfback and two receivers. None of them blocks | Tackling the runner before he gets to the line on the field. It is a pitch, a handoff or a jet sweep, to the left or the right. From Starter on, any of the three may be a reverse or a fake one, or the quarterback may have kept it and gone the other way. A fake looks just like the real thing until the ball does or does not change hands | Yards gained |
| Dogfight | One of four under a jump ball, every man for himself | Coming down with it. Being under the ball, holding your ground and jumping on time all count, and there is some luck in it | How far you were from under it, how well you timed the jump |
| Field goals | The kicker, off the ground or with a drop kick | Putting it through, from a different distance and hash each time. The nearer the middle of the posts, the more it is worth. Nobody rushes it: there is only a snapper, a holder and you | Length of the ones you made, distance from the middle |
| Wacky Kicks | The kicker, off the ground or with a drop kick | Putting it through from places nobody kicks from (out by the sideline, almost level with the posts, very far away) in a wind of 15 to 33 miles an hour. At All-Pro it blows 50 to 60, and the kick is from a random spot 55 to 85 yards out (45 to 72 for a drop kick), with a leg strong enough to get it there. Every one of them can be made | Length of the ones you made, distance from the middle |
| Coffin corner | The punter, from around midfield | Having it go out of bounds or be downed inside the 10 (Rookie), the 7 (Starter) or the 5 (All-Pro). Inside the 20 is half points. In the end zone is nothing | Where they start |

In the break drill, the quarterback turns to a receiver the moment you reach the marked spot. You go back square to him without holding strafe. Watch his head **and** shoulders: on the harder levels he throws in look-offs (only his head turns) and pump fakes (his arm too) while you are on your way, but his shoulders turn once, to the man he is throwing to. Only Rookie marks that receiver on the ground. Breaking before the spot loses the rep. Going for a fake does not: the quarterback has to turn to the real one, and there is just time to get back.

How you get back is what counts, there and in Defending Seams. At speed, **bring the stick round in a curve** and he bends his run and keeps going. Throw it straight across and he has to plant and all but stop, and the ball beats him to it.

In QB passing you also choose where to put the ball. Hold the high or the low button as you throw, with any of the three passes, so there are high and low lobs, touch passes and bullets. A **high** pass goes over a defender who is between you and the receiver, who has to go up for it. A **low** one is out of reach of a defender behind him. Put it the wrong way and it goes right to the defender. With nobody near, throw it at his chest. This is only in the drill: in a game every pass goes to the chest.

There is no wind in Field goals and Coffin corner at Rookie, a light one at Starter and a proper one at All-Pro.

When you have a block to get off, in Pass Protection or as the Oklahoma defender, the button for it is shown over your man's head: tap it over and over. The ring round it fills as you work free.

The controls are the game's own, listed below and shown for your device before each set. These are the trainer's:

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Start a set; snap the ball | Space or Enter | A | Cross |
| See the routes before the snap (hold; pass defense and both quarterback drills) | Shift | RT | R2 |
| Get off a block (tap) | K | A | Cross |
| QB passing: high pass (hold as you throw) | Space | LB | L1 |
| QB passing: low pass (hold as you throw) | Ctrl | LT | L2 |
| Backpedal (break drill) | W or up arrow | Left stick up | Left stick up |
| Skip to the next rep | Enter | A | Cross |
| Start the set again, at any time | Backspace | View | Create |
| Pause: controls, back to the drills, main menu | Esc | Start | Options |

As a pass blocker you move the man yourself, which the game does not let you do in a match: that side of the drill is for learning how a rusher works.

## Creation Center

**Creation Center** on the menu holds the **Playbook**, the **Custom Sliders** and the **Player Creator**.

### Playbook

Every play you can be offered in a game, for the offense and the defense, listed by formation with its diagram.

- **New play** opens the [play designer](#play-designer).
- **Copy and edit** opens a copy of a built-in play in the designer under a new name. Nothing is kept until you save it. Some built-in plays have things the designer cannot draw, such as play fakes; the copy gets the nearest thing, and the designer says what is different.
- **Hide in games** leaves a built-in play off your play-call screen, and **Show in games** or **Show all built-in** puts it back. The computer and online opponents can still call it. At least one play stays on each side.
- **Rename formation** gives the formation of the play you are on another name, on either side of the ball. All its plays go with it. A built-in formation can have its first name back the same way. Typing a name needs a keyboard.
- Your own plays can be edited and deleted here.

**Playbooks.** A playbook is a named list of some of these plays. You choose one for your offense and one for your defense, and they need not be the same. While one is in use, you are offered only its plays on that side of the ball in games and practice drives.

- **Offensive playbook** at the top of the page, or **Defensive playbook** when the defense is up, chooses the one that side plays from, or **All plays**. New playbooks are made there too, and can start empty or with every play. Typing a name needs a keyboard.
- **Add to playbook** and **Take out of playbook** change the playbook in use one play at a time, and **Add formation** and **Take out formation** a whole formation. Plays in it have a dot, the others are dim.
- You can also choose both before a game, on the **Offensive playbook** and **Defensive playbook** rows, and under **Options** in the pause menu, except online.
- Each side is offered only the playbooks that have something for it. The 1985 Chicago Bears, 2008 Alabama and 1998 Wisconsin books have no offense, so they are not a choice for yours; the 1975 Delaware, 2000 Florida, 2016 Cardinals, 2006 Cowboys, 1981 Eagles, 1966 Packers and 1983 Chargers books are not a choice for your defense. One of your own with plays for both sides is a choice for both.
- A playbook of your own with nothing in it for a side can still be chosen for that side on the Playbook page, so that you can add to it. Until you do, you are offered every play there. Hidden plays stay hidden even if they are in the playbook.
- In a game for two on one computer, the playbooks count for both players. The computer is not held to them.

**Practice** is one side of the ball at a time. **You play** on the way in changes between **Offense** and **Defense**, and the playbook row under it is the one for that side, with only that side's playbooks. On defense the computer has the ball and calls what it calls in a game, you call the defense and play it, and the pause menu has the defensive playbook only. On offense it is the other way round.

#### 1975 Delaware

**1975 Delaware** is a playbook that comes with the game: Tubby Raymond's Wing-T, from the coaches' manual of that year. It has 98 plays, each drawn to both sides, from the Wing-T formations. With **All plays** you are offered them along with the rest. The computer does not call them.

A call is three digits, sometimes with a word on either side:

- The first is the formation: 1 puts the wing on the right, 9 on the left.
- The second is what the backs do, such as 2 for the buck sweep, 3 for the power and 8 for the belly.
- The third is where it goes, from 1 round the right end to 9 round the left.
- A word in front changes the formation (**Spr** is spread), and one behind changes the blocking.

Everything in these plays is in the [play designer](#play-designer) too. **Copy and edit** opens any of them exactly as it is.

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Offense or defense | Q / E | LB / RB | L1 / R1 |
| Hide or show a built-in play, delete your own; with a playbook in use, add the play to it or take it out | J | X | Square |
| New play | I | Y | Triangle |

#### 2000 Florida

**2000 Florida** is the passing game of Steve Spurrier's Fun 'n' Gun, from the coaches' book of 2000. It has 239 passes from 12 formations. The book has no runs, so there are none here. A play is drawn one way, and the Flip button turns it round. The computer does not call these plays.

A call is the protection and then the pattern:

| Protection | What it is |
|---|---|
| 90s | One step and throw |
| 50s | Both backs stay in to block |
| 60s | A back and the tight end stay in |
| BS, BD (Blue Slide, Blue Draw) | A back stays in alone |
| F12, F13, 14 to 18 | A fake to a back first |
| 70s, 80s | The quarterback rolls out |
| Naked | A bootleg |

An even number goes right and an odd one left. The pattern is a name, such as Mills or Kresser, or a second number: 5-Semi is a pair of curls.

The formations are Tiger (five receivers), Quads and Quads Trips (four), Bandit, B Over and B Trips (three and a tight end), Tech and Tech Twins (two tight ends), and Slot, Regular, Over and Flex (two backs).

#### 2016 Cardinals

**2016 Cardinals** is Bruce Arians' Arizona offense, from the install book of that year: 452 passes and 44 runs from 28 formations. The passes are read off the book's own diagrams, so each is run from where the book draws the men for that call. A call to the left is drawn from the left; the Flip button turns any of them round. The computer does not call these plays.

A call is the formation and its side, any motion, the protection, and then the pattern. On a card the formation is left off, and a call to the left starts with **Lt**:

| Part of the call | What it is |
|---|---|
| G | The quarterback is in the gun |
| Z Pl, F Mo, Y Fl, Z Sh, Zip | Motion: who goes, and whether he peels back, comes across, or closes in |
| 50s | Five block, and all five receivers go out |
| 60s, 70s | Six block |
| 80s | Seven block |
| Kick, Act, K, T.P., Blunt PS, F and a number | A fake to the halfback first |
| Waggle, Naked | A bootleg |
| Dash, Reach, Roll | The quarterback moves out |
| Scr, Screen, Jailbreak, Exit | A screen |
| Two figures and a word (36 Power, 22 Dbl, 40 Draw) | A run |

An even number goes right and an odd one left. The words after the protection name the pattern (Go, Drive, Devil, Dixie), or one man and the route he runs in place of his usual one: "F Raider X Shave" gives F an out at ten yards and X a shallow cross. The line under a play's name says what the last such word means.

The book's F is the second tight end, the slot receiver or the fullback, whichever the men on the field make him: he is H here. Its H is the halfback.

The formations all have **AZ** in front of their names, because the names are ones you might give a formation of your own: AZ Trips, Trey and Bunch (three on a side), Trouble, Troy, Trout, Trump and Toy (three on a side, stacked or switched), Dice, Deuce, Dbl, Duo, Duke and Doc (two and two), Str, Wk, I, Fax, Firm, Flip, Fred, Pro and Wing (two backs or a second tight end), Box, Tix and Tex (the gun with a back beside the quarterback), Over and Empty.

The runs are Dbl, Power, Pike, Part, Truck, Taxi, Slash, Zone, Safety, Blunt, Stretch, the draws (Draw, Sprint Draw, Jackie, Mike, Sam, Bob) and the Dive, from the formations the book's practice scripts call them in. One of them, 25 Blunt Bubble, can be thrown to the slot instead.

Not everything in the book is here:

- **Shifts** (Explode, Zelda, Bomb, Hop and the rest). A play starts in the formation it would shift to.
- **Hot throws and sight adjustments.** A route changes with the coverage only where the game has such a route: the seam read, the choice route and the back's option route.
- **The pistol runs, and the three reverses.**
- **Eight diagrams** the formation or the men could not be read from, five of them a page of patterns with no formation.
- **Protections.** Each is the game's nearest: drop back, fake, boot, move out, quick.

#### 2006 Cowboys

**2006 Cowboys** is the Dallas offense of that year, from its install book: 104 passes and 33 runs from 19 formations. It is a power and lead running game out of two backs or two tight ends, the play action that goes with it, and a dropback game. Each play is run from where the book draws the men for it. The book draws most calls once from each side; they are here the one way, mostly to the right, and the Flip button turns any of them round. The computer does not call these plays.

A call is the formation and its side, any motion, a number, and then the pattern. On a card the formation is left off:

| Part of the call | What it is |
|---|---|
| Ride, Slant, Slash | The back goes downhill |
| Sprint, Toss | The back goes wide |
| Mid, Jab | The back steps the other way first |
| H, 40 | A draw |
| 50s to 80s | A dropback, by the protection |
| Qk | The ball is out at once |
| 130s, 140s | A fake of that run, and a pass from the pocket |
| 200s | The quarterback rolls out |
| 300s (Stay, Naked) | A bootleg, with help or without |
| 500s | A screen |

An even number goes right and an odd one left. The words after the number name the pattern (Hank, Topper, Sunoco, Exxon), or one man and his route: "X Flag" gives X a corner.

The book's F is the fullback, the second tight end or the third receiver, whichever the formation makes him: he is H here. Its H is the halfback.

The formations all have **DAL** in front of their names: DAL I, Weak, Strong, Slot, Out, Out Slot, Flood, Trump, On, Half, Box, Off, Wide, Wk Over, Goal Line, Spread, Trips, Jet and Empty.

Not everything in the book is here:

- **The same call from another formation, and most calls to the left** where the one to the right is here.
- **Shifts, and the motion across and back** (Fig).
- **Routes that change with the coverage**, apart from the ones the game has: the seam read and the back's option route. The others are the route the book draws first.
- **The end-arounds after a fake, and the screen to the tight end.**
- **A few diagrams** that could not be read for certain, and the weekly game plans at the front of the book.
- **Protections.** Each is the game's nearest.

#### 1981 Eagles

**1981 Eagles** is the Philadelphia passing game of that year, as Sid Gillman wrote it down: 221 passes from 11 formations, and no runs. Most of it is two backs, two receivers and a tight end, with a number for every route and a word for what each back does. The book draws the strength on either side; here it is always on the right, and the Flip button turns any play round. The computer does not call these plays.

A call is the formation, any motion, the series, three digits and then the flares, as in "Flare 866 Fan/Under". The digits go from the weak side to the strong one: the split end, the inside man on the strong side, the man outside him. Odd ones break out and even ones in.

| Digit | Route |
|---|---|
| 1 | A quick out |
| 2 | A slant, or a cross by an inside man |
| 3, 5 | Comebacks, 5 the deeper |
| 4 | A hook |
| 6 | An in |
| 7 | The corner |
| 8 | The post |
| 9 | Straight up |

"Dble" and two digits is the same pair of routes on both sides. The flares are the weak back's and then the strong one's, and "Backs" in front means they both run it.

| Series | What it is |
|---|---|
| Quick (Qk) | Three steps |
| Firm | Five steps |
| Flare | Seven steps, with both backs out |
| East, Buck | The strong back stays in, or blocks first |
| Stub | The strong back leaves at once |
| West, South | Both backs go to the weak side, or to the strong one |

The book's HB is H here and its FB is RB. In the I the front man is H.

The formations all have **PHI** in front of their names: PHI Red, Brown, Blue and I (two backs, set four ways), Slot, Twin Split, Ace and Ace Slot (one back), Duce, Double and Dual.

Not everything in the book is here:

- **Hot throws, audibles and the scramble rules.**
- **Routes that change with the coverage**, apart from the backs' option routes. The others are the route the book draws first.
- **How deep the quarterback drops.** The game has a quick drop and a full one. One play that differed from another only in its drop is left out.
- **Depths.** Each route is the game's nearest, so a hook or an in may be a few yards off the book's.
- **About a dozen diagrams** that could not be read for certain.


#### 1966 Packers

**1966 Packers** is Vince Lombardi's Green Bay offense, from the playbook of that year: 13 runs and 25 passes from four formations. It is a small book built around the sweep, the trap and the power play, with two backs, two receivers and a tight end. The tight end is always on the right here, and the Flip button turns any play round. The computer does not call these plays.

A run is two digits, as in "49 Sweep". The first is the back: 4 or 2 for the halfback, 3 for the fullback. The second is the hole. The passes come in two kinds:

| Call | What it is |
|---|---|
| Words, as in "Fan Circle R Slant Out Wing Post" | A man and his route, one after the other: L is the left end, R the right end, W or Wing the flanker, A the halfback and B the fullback. With a run's number in front, or "Fire", that run is faked first |
| 90 to 97, and 99 | Called at the line. They go to the strong side, and the fullback may get out. They are the book's passes 0 to 7 and 9 under another number |
| 80 to 85, and 87 | Called at the line. The halfback goes out, mostly to the weak side, and the fullback stays in. The tight end checks his man before he goes |

On 95, 96, 99 and 85 the line is aggressive: it fires out and the ball goes at once.

The book's left end is X here, its right end Y and its flanker Z. The halfback is H and the fullback RB.

The formations all have **GB** in front of their names: GB Red (a back behind each tackle), Brown (the fullback behind the quarterback), Green (Red with the backs switched) and Goal Line (Red with the split end in tight).

Not everything in the book is here:

- **Routes that change with the coverage.** Most of the passes called at the line have one route against man and another against a zone. The one against a zone is drawn, and the card says what changes.
- **Blocking against other fronts.** The book has rules for several. The runs are blocked as it draws them against four linemen and three linebackers.
- **The halfback pass off the sweep**, since only a quarterback can throw on these plays.
- **86 and 89**, which are the same as 96 and 99.
- **The formations it names but draws no play from**, and the runs it only names as the other side of one that is drawn.

#### 1983 Chargers

**1983 Chargers** is Don Coryell's San Diego offense, from the playbook of that year: 21 runs and 26 passes from seven formations. It is a passing book with a number for every route, two backs who block first and then get open, and a few runs to go with it. The tight end is always on the right here, and the Flip button turns any play round. The computer does not call these plays.

A pass is called by its routes, as in "X 929 Red Check 35":

| Part | What it is |
|---|---|
| A letter in front | The man to look for first |
| Three digits | The routes of the three receivers. On most of the sheets they are read across the drawing from right to left, so the flanker's comes first, then the tight end's, then the split end's |
| Red, Green, White, Black | The protection. In Red the backs block first and go out if nobody comes, in Green and White they go at once, and in Black they stay in |
| Lee, Ray | One back stays in to block |
| Two more digits | The backs' routes, the halfback's first |

A wide man's numbers are 1 a slant, 2 a quick out, 3 a quick post, 4 a deep out that comes back to the sideline, 5 a hook, 6 the corner, 7 in, 8 take off and 9 the post. A back's are 0 flare, 2 flat, 3 circle, 5 hook, 6 flag and 8 up. A number from 51 to 57 in front is a run faked first, as in "54 Y 719". The numbers in the 70s and 90s are the short names the passes are called by at the line.

A run is two digits: 2 for the left back, 3 for the one behind the quarterback, 4 for the right back and 1 for the quarterback, then the hole, with the even ones on the right. From the I it is the hole alone.

The book's A is the halfback, H here, and its B is the fullback, RB.

The formations all have **SD** in front of their names: SD Right (a back behind each tackle), I, Pro and Strong (the fullback behind the quarterback, with the halfback to his left or right), Slot (the flanker inside the split end), Goal Line (the split end in tight) and Gun (the shotgun, with a man in the slot on both sides).

Not everything in the book is here:

- **The flanker's reverse and the split end's run around**, since a wide man can only take a handoff from motion here, and the book gives him none.
- **The Blast runs**, whose page is missing from the copy this was made from, along with the other goal line plays and the sheet of the tight end's deeper routes.
- **Plays it only names.** The lists of calls for the line, and passes it says can be run from every formation, are here only where they are drawn.
- **Blocking against other fronts.** The runs are blocked as the book draws them against four linemen and three linebackers.
- **Motion**, which the book describes without drawing a play that uses it.

#### 1985 Chicago Bears

**1985 Chicago Bears** is Buddy Ryan's 46 defense, from that season's coaches' book: 32 calls from the 46 and the fronts that went with it. Most of them send more rushers than usual and leave the rest in man coverage. The book has no offense, so it is a choice for your defensive playbook only. The computer does not call these either.

- **Bear** is the front people call the 46: a man on the center and both guards. Each front faces the tight end.
- **Nickel** and **Buffalo Nickel** take a linebacker off for a fifth defensive back.
- **Dog** and **Blitz** send linebackers; **Cover 3** and **Cover 33** play zone behind the rush.

#### 2008 Alabama

**2008 Alabama** is Nick Saban's defense, from the coaches' book of that year: 77 calls from seventeen fronts. It is the first of the game's books to play the match zones (see **Match coverage** under [Play designer](#play-designer)), which is what most of its coverages are: a zone until a receiver runs the route the defender is reading for, then man to man on him. The book has no offense, so it is a choice for your defensive playbook only. The computer does not call these.

The fronts all begin with **Bama** and each faces the tight end:

| Front | Men | What it is |
|---|---|---|
| Base, Tite, Under, Split | 3-4-4 | Three linemen. **Sam** stands on the tight end and **Jack** on the other end of the line; **Mike** and **Will** are behind them |
| Green, 40, 40 Point, 49 | 4-3-4 | Four linemen and the usual three linebackers |
| Flex, Even, Okie | 4-2-5 | The nickel. **Star** is the fifth back, over the slot receiver; **Mac** and **Money** are the linebackers |
| Dime | 4-1-6 | Star and Money are both backs, and Mac is the one linebacker |
| Dime Odd | 3-2-6 | Three linemen, with Mac and **Buck** standing behind them |
| Nickel Base | 3-3-5 | The Base with Star on for Sam |
| Hippo, Hippo Diamond | 4-4-3 | Four linebackers for two tight ends and short yardage |
| Elephant | 5-4-2 | Five linemen on the goal line |

- **Fire Zone** calls send five and play three under, three deep. **Jack**, **Sam** or an end drops where the blitz came from.
- **Cover 7** calls (7 Mod, 7 Switch, Dbl 7 Meg, 77 Mod) are quarters that match: the corner and safety on a side sort out the two receivers there by what routes they run.
- **Rip/Liz** three deep is the **6** and **Zone** calls: the men on the seams carry the second receiver up the field.
- **Cone**, **Cut**, **Clip** and **Lock** double a receiver or jump a route.
- **Tom** is a twist by the two tackles; **Peel** and the green dogs send a man who covers a back only if the back stays in to block.

What the book has that is not in it:

- **The check to another formation.** Most pages draw the call a second time against another set, with a list of adjustments. The game has the first drawing, and lines each front up to the tight end it finds.
- **Calls that come out the same.** A call that differs from another only in a check the game cannot make is in once. The 41 front is part of the 40, Under Shade of Under, and Closed of Base.
- **Pages with no jobs drawn**, the two-minute notes, the field goal block and the pages of coaching points.
- **Pattern reading past the match zones.** Where the book gives a man a second and third thing to look for, he has the first.

#### 1998 Wisconsin

**1998 Wisconsin** is the Badgers' defense, from the coaches' book of that year: 38 calls from six fronts. It is an eight-man front that plays man to man, three deep and quarters behind it, and walks a linebacker or two up to the line. The book has no offense, so it is a choice for your defensive playbook only. The computer does not call these.

A call is the front, the blitz if there is one, and the coverage: **Tight Boss C-0** is the Tight Eagle front, the blitz Boss, and man coverage with nobody free. The fronts all begin with **Wis** and each faces the tight end:

| Front | Men | What it is |
|---|---|---|
| Tight Eagle | 4-3-4 | The base. Four linemen, with the strong safety down as an eighth man |
| Split Eagle | 4-3-4 | Four linemen, the **Drop End** on the tight end and two linebackers behind |
| Bear | 4-3-4 | The center and both guards covered, and three more men on the line outside them |
| Cobra | 5-3-3 | Five linemen and a hard corner on the weak side |
| Goal Line | 5-4-2 | Five linemen and four linebackers |
| Badger 33 | 4-4-3 | Seven men on the line, for two tight ends and short yardage |

- **C-0** and **C-1** are man to man, with nobody and with one man free. **C-3** is three deep. **C-4** has deep quarters over twins and a half on the other side, and **C-5** and **Cover 6** split the field in halves, with the free safety robbing.
- **Robber** and **Rat** free a man in the middle; **Combo** is a safety over a man-to-man defender.
- **Check** calls are what the front turns into against one formation. The call says which.
- **Tex**, **Ted** and **Ram** are the Bear's twists: linemen slant inside and the nose loops round them. **Cas** and **Out** send linemen outside.

Not everything in the book is here:

- **Line movements with no coverage.** The pages of stunts for Tight and Split Eagle name none, so they are not calls by themselves.
- **Pinches past a nose tackle.** In Pinch, Double Bullets and Double Shoot three men go through the two gaps beside the center. In the game each rusher has a gap to himself.
- **The Field Eagle and Strong fronts**, which are drawn with no coverage.
- **The same call drawn against another formation**, the stems and disguises, the two-minute notes and the chapters of technique.
- **Banjos and two-ways.** Where the book has two men sort out two receivers, or two linebackers share a back, each man here has one job.

### Player Creator

Make a player and decide everything about him: name, number, position, age, 27 ratings, and 125 settings for his body, face, hair, beard, tattoos, gear and demeanor. The player on the right changes as you go. There are 44 hair styles, from a buzz cut and a low taper fade to a mullet, a pompadour, an afro and locs.

- The sections are on the left and their settings on the right, and the controls are those of the custom sliders below.
- Height, weight and BMI go together: change one and the others follow. The sizes of his neck, shoulders, chest, belly, arms, hands, legs, feet and head are set one by one.
- His demeanor is how he carries himself: his expression, where he looks, how he stands, how much he fidgets and how he celebrates. It only shows; it does not change how he plays. Neither do his height, weight and build. His ratings do.
- **Randomise** and **Reset** do one section or all of him.
- **Save** keeps him. To see him in practice and exhibition games, give him a team and a place in it. If two saved players have the same place, the one whose file comes last by name gets it. Online games leave them out, because both sides have to have the same players.
- **Import** reads players from YAML files, one or several, and **Export** writes one wherever you like. **Folder** opens the folder the saved ones are in; delete a file there to remove a player.
- In a franchise, **Edit the selected player** on the roster page opens the same screen for anyone on a roster, and the changes stay in that franchise. Import and export work there too.
- **Scan a face** and **Face from a picture**, at the top of the settings, make him look like somebody. They are described below.

A player file needs only the lines you care about; the rest keep their usual value, and a value out of range is brought in. An exported file has every line, with its range and what it does:

```yaml
name: "Grant Castellan"
number: 12
position: QB
exhibition:
  team: BHH
  role: QB
ratings:
  speed: 73
  throw_power: 92
body:
  height: 6'2"      # or 74, or 188 cm
  bmi: 27           # or weight: 210, or 95 kg
  shoulders: 20
eyes:
  eye_colour: "3f6b8a"
```

#### A face from a camera or a picture

In the Player Creator, at the top of the settings, is **Make him look like somebody** with two buttons. They are there too when you edit a man in a franchise:

- **Scan a face** uses a camera. Look ahead, then turn your head left and right and tip it up and down as it asks. Each picture is taken by itself once you hold still, and every one but the first can be skipped. This is for Linux and macOS; the button is not there on Windows, because Godot cannot use a camera there yet. A voice reads out every step and everything that is not right yet, such as moving closer or turning a little further, and says when you are done, so you need not look at the screen. **Voice** under the picture turns it off. It is your computer's own voice: on Linux that needs Speech Dispatcher, and without it the scan is silent.
- **Face from a picture** takes a PNG, JPG or WebP file, or one dropped on the window. A sharp picture from straight ahead, with even light and a closed mouth, works best. If there are several faces it asks which.

You then see the picture beside the new head, with the hair and beard to put right, and nothing changes until you choose **Use this face**. Only his face, hair, beard and their colours are set, with the same settings you can change by hand afterwards.

It is a resemblance, not a copy. No photo goes on the head. A scan does better than one picture, which cannot show how far a nose or a chin sticks out. The hair and beard are a broad guess: it cannot tell braids, locs, cornrows or waves from other short hair. Ears, wrinkles and scars stay as they were.

**Privacy.** Pictures are read on your computer. They are never sent anywhere and never saved. Ask people before you scan them.

**The face detector** is not part of the game. The first time, the game asks to fetch it: 120 MB, from github.com and storage.googleapis.com. About 60 MB or less is kept, in `face` in the game's user folder, and after that no internet is needed. Each file is checked against a fingerprint in [face_parts.gd](scripts/face/face_parts.gd) before it is used. It is [GDMP](https://github.com/j20001970/GDMP) (MIT license) with two [MediaPipe](https://github.com/google-ai-edge/mediapipe) models from Google (Apache 2.0 license). On Linux it needs glibc 2.38 or later.

If you export the game for macOS, fill in the camera usage text in the export settings, or macOS will not let it use the camera. With the hardened runtime on, also turn on the entitlements for the camera and for disabling library validation, or the detector will not load.

### Custom Sliders

There is a slider for nearly every number that decides how the game plays: blocking, pass rushing, coverage, running, throwing, catching, tackling, kicking, play calling and more. They are grouped by the file in `scripts/` that uses them, and each one shows what it does, its default and its range.

- The files are on the left and their sliders on the right. Going up and down the files shows the sliders of each; right, or A (Cross), goes to them. Left and right then move a slider, and B (Circle, or Escape) goes back to the files, and from there to the buttons along the top. LB and RB (Q and E) change the file from anywhere.
- **Save** and **Save as** keep the sliders as a set with a name. **Load** takes up another set, or the defaults. **Reset all** puts every slider back; the saved file stays as it is until you save.
- A change counts from the next game or drill, and in all of them: practice, exhibition, franchise and the skills trainer. Online games always use the defaults, because both sides have to play by the same numbers.
- The game remembers which set you used last.

Each set is a YAML file in the `sliders` folder of the game's user folder (**Open folder** takes you there). Put a number in place of the word `default`, or delete the lines you do not need:

```yaml
sliders:
  ai/defender:
    DRIVE:
      bull_rush: 1.4
    ZONE_PAR: default
```

You can edit the file while the game is running. It is read again when the next game or drill starts, unless you have unsaved changes in the game. A name the game does not know is skipped, and a number out of range is moved to the nearest one allowed. Any other `.yaml` file you put in the folder appears under **Load**. Saving in the game writes the whole file again, without comments you have added.

Far from the defaults the football gets strange, and now and then a play only ends when its time limit runs out.

## Controls

A PlayStation controller uses the same positions with its own names: Cross for A, Circle for B, Square for X, Triangle for Y, L1 / R1 for LB / RB, L2 / R2 for LT / RT. **Controls** in the pause menu shows all three sets side by side.

**Offense**

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Move | WASD or arrows | Left stick | Left stick |
| Sprint | Shift | RT | R2 |
| Pick a play | Arrows, then Enter or Space | Stick or D-pad, then A | Stick or D-pad, then Cross |
| Open the play designer (while picking a play) | F | Y | Triangle |
| Flip the play (while picking one, or at the line) | T | X | Square |
| Snap | Space | A | Cross |
| Show play art before the snap | Tab (hold) | LT | L2 |
| Show everybody's ratings before the snap | V (hold) | Y (hold) | Triangle (hold) |
| At the line: protection menu | Q | LB | L1 |
| At the line: hot route menu | E | RB | R1 |
| At the line: joker (flip the slide) | R | Click right stick | R3 |
| Handoff option or RPO keeper, after the snap: keep it | F | A | Cross |
| Pitch option: pitch it | F | LB | L1 |
| Throw to a receiver | J K L I O | X A B Y RB | Square Cross Circle Triangle R1 |
| Step around the pocket | WASD, in the pocket drill only | Right stick (hold) | Right stick (hold) |
| Sidestep a rusher | Q / E | Right stick (flick) | Right stick (flick) |
| Throw the ball away | R | Click right stick | R3 |
| Ball in the air: aggressive catch | I | Y | Triangle |
| Ball in the air: catch on the run (RAC) | J | X | Square |
| Ball in the air: possession catch | K | A | Cross |
| Juke left / right | Q / E | Right stick | Right stick |
| Spin | L | B | Circle |
| Truck | K | A | Cross |
| Dive | J | X | Square |
| Pause: stats, depth chart, controls, options, quit | Esc | Start | Options |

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

**Calling the defense.** The offense always calls first. Against the computer it has already called by the time the screen comes up. The strip over your calls then says who is on the field:

| It says | On the field | Formation |
|---|---|---|
| 11 personnel | 1 back, 1 tight end, 3 receivers | Singleback, most of Shotgun |
| 12 personnel | 1 back, 2 tight ends, 2 receivers | Ace |
| 21 personnel | 2 backs, 1 tight end, 2 receivers | I-Form |
| 10 personnel | 1 back, 4 receivers | The four-receiver plays in Shotgun |
| Any other two figures | The first is the backs, the second the tight ends, the rest are receivers | A formation of your own |

It does not name the play or the formation. When a kick is coming it says which kicking team is on, and a fake or an onside kick looks like the real thing. You get at least six seconds after the offense has called before a call is made for you, and the play clock waits. The computer's own defense does not change its call for the grouping yet.

The extra backs, tight ends and receivers come off the bench; in a franchise they are the next men on your depth chart who do not start. If a franchise team has too few at a position, the usual man stays on, and the strip counts who is really there. A defensive formation of your own brings its extra linemen, linebackers and backs on in the same way.

**Defense.** Your defender has a ring under him. He plays his assignment by himself until you move the stick or press one of his buttons; from then on he is yours until you switch to someone else. Running into the ball carrier tackles him. The two tackle buttons are a choice:

- An **aggressive** tackle leaves his feet, in the direction of the stick or the flick. If it lands the runner is stopped where he stands and driven back, and a receiver who has only just caught the ball may lose it. Jukes and spins work better against it, and a miss leaves the defender on the ground.
- A **conservative** tackle breaks down and wraps up. It reaches a little further than a plain tackle, is surer, and is hard to juke, but the runner falls forward for an extra yard. A miss only leaves the defender off balance.

Holding **strafe** keeps him square to the ball and shuffling: slower, but he changes direction at once. Add sprint for a faster shuffle.

With the ball in the air the same three buttons play the pass, for as long as one is held. Holding one also runs him there unless you steer him yourself.

They are shown over your defender with the same closing ring a receiver has. Press as it reaches the green band and the play is **perfect**: he leaps at the ball instead of wherever he was drifting, and picks off, knocks down or jars loose more of them. The pale band is **good**, which is some of that. Early or late costs nothing next to holding the button all along. Only the first press on each pass is graded.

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

**Flipping.** The flip button mirrors a play: formation, routes, blocks, motion and protection. While you are choosing, it flips every diagram on the screen. At the line the players walk over to the new formation, and the ball cannot be snapped until they are set. A receiver keeps his button and his route. The defense's call mirrors with it. A play cannot be flipped once its man has gone in motion.

**Option plays.** One defender is left unblocked, with a **READ** marker over him. Watch what he does.

| Kind | Do nothing | Keep (F / A / Cross) | Pitch (F / LB / L1) | A receiver's button |
|---|---|---|---|---|
| Handoff option: Zone Read, Power Read | Hands off | The quarterback keeps it | | |
| Pitch option: Speed Option, Orbit Option | The quarterback runs with it | | Pitches, any time until he is tackled | |
| RPO: RPO Slant, RPO Bubble | Hands off | | | Pulls it and throws |
| RPO with a keeper: RPO Flat Keeper, RPO Stick Keeper | Hands off | Keeps it, and can still throw until he crosses the line | | Pulls it and throws |

To keep it, press the button once, any time between the snap and the handoff. The press that snapped the ball does not count, even if you are still holding it. On an RPO with a keeper no receiver is on A / Cross; a slot who would be gets RB / R1 instead. If the man you read goes for the back, keep it or throw it; if he waits for the quarterback, hand it off. The more aware he is, the harder he is to fool. A pitch always goes backward and is always caught.

**Motion.** A man in motion goes by himself about a second after the team lines up, and waits while a line menu or the ratings are open. Snap early and the ball comes when he reaches his spot. In man coverage his defender follows him; in zone the defense only slides over, so motion tells you which it is.

**Pass rush.** Every rusher has a gap (A to D, from the center out) and a technique, worked out from where he lines up. He goes through his gap with a bull rush, a speed rush, a swim or a rip, whichever suits him, and tries another if the first one stalls. How long a block lasts depends on both men's ratings, the move, the protection, and whether the blocker got square in front of him.

**Catching.** Once the ball is away, the receiver it is going to shows three buttons. Press one before it arrives to tell him how to catch it; press nothing and he makes an ordinary catch.

*When* you press matters. A ring closes on the buttons as the ball comes in. Press with it inside the green band (about a third of a second before the ball gets to his hands) for a **perfect** call: the catch is a little surer and he puts the ball away sooner. Inside the pale band is **good**, which is the catch as described below. Earlier or later than that and the call is worth less than half: an early jump is already coming down when the ball arrives. The word under the buttons tells you which you got. The computer times its own calls by the receiver's awareness.

- **Aggressive**: he jumps and meets the ball early. Much the best in a crowd and against a defender in front of him, slightly worse when he is open, and he lands flat-footed.
- **Run after catch**: he takes it in stride and keeps his speed. Costs nothing in space; in a crowd it is the likeliest to be dropped or knocked loose.
- **Possession**: the surest hands, and the best when he has to stretch. He goes to ground with the ball, so the play ends where he caught it.

What the receiver does with his body follows from where the ball actually is. His head finds it first (sooner with better awareness), then his hands go to it: out in front, above his head, down at his shins, over his shoulder on a deep ball he is running under, out to one side, or one hand for a ball he cannot get two to. A man reaches much less far behind him than in front, so a deep ball has to drop in over his shoulder rather than be plucked from behind his head.

- **Securing it.** The ball is not safe the moment he touches it. It takes between about a tenth and four tenths of a second to put away, less with good hands and a well-timed call, more for a one-handed or diving catch. A tackle that lands in that window can **jar it loose**, a big hit more than a wrap, and he does not turn upfield or reach full speed until it is done.
- **Bobbles.** A throw that was nearly dropped, or nearly caught, is bobbled first: it comes up off his hands and he either finds it again or does not.
- **Diving.** A ball thrown more than a stride and a half past where he can run to, he lays out for. If he catches it he is down where he lands.
- **The sideline.** Running out of bounds within a step of the line, a catch only counts if he gets his feet down: likelier with good hands and agility, with a possession catch, and with good timing; least likely with a catch on the run. Already out of bounds, it is incomplete.
- **Incompletions.** A dropped or deflected ball stays live until it hits the ground, so a defender who has not had his go can still pick it off.
- **Jump balls.** A covering defender with a play on the ball goes up when the receiver does.

**Computer defenses.** A defense calls its base coverage about half the time and mixes in the others, both man coverages and a blitz: more man and blitzing in short yardage, more Cover 4 when it is long. Regular Cover 2 leaves the deep middle open, so the computer only calls it with three yards or less to go. The numbers are in [def_scheme.gd](scripts/ai/def_scheme.gd). In an exhibition game the Herons are a Tampa 2 team and the Stags a Cover 3 team.

**Route running and coverage.** Each has a rating of its own.

- **Route running**: how soon a receiver gets into his cut, how much speed he keeps through it, and how long it fools the man on him.
- **Man coverage**: how closely a defender follows a receiver's movement and how soon he recovers from a cut. It counts in man coverage, once a vertical hook is running with a slot, and once a man in a match zone has taken his receiver.
- **Zone coverage**: how early a defender sees a route coming into his zone, how tightly he sits on it, and how soon he breaks on the throw. In a match zone it also counts, with play recognition, for how soon he sees that a route is his to take.

Whichever coverage rating fits what the defender is doing also decides how well he contests the catch. None of this makes anybody faster. Linemen have **footwork**, which counts in speed rushes and swim moves, for the blocker as well as the rusher.

**Ratings before the snap.** Hold the ratings button at the line to see every player's overall, with three ratings beside it that fit the play you called:

| | Pass | Run |
|---|---|---|
| Quarterback | Speed, throw power, accuracy | The same |
| Running back | Speed, route running, catching | Speed, agility, break tackle |
| Receivers, tight end | Speed, route running, catching | Speed, strength, run block |
| Offensive line | Strength, pass block, footwork | Strength, run block, footwork |
| Defensive line | Strength, pass rush, footwork | Strength, tackle, footwork |
| Linebackers, defensive backs | Speed, man coverage, zone coverage | Speed, strength, tackle |

**Speed.** Players come in three groups that do not overlap: linemen, then linebackers, tight ends and quarterbacks, then receivers and defensive backs. A linebacker can stay with a tight end but not with a receiver. The limits for each position are `SPEED_BAND` in [ratings.gd](scripts/franchise/ratings.gd).

**Footwork.** A player on the move who changes direction carries on the old way for a moment first: about 0.02 seconds for the best, 0.12 for the worst, by agility and awareness, or by route running for a receiver on his route (`TURN_DELAY_BEST` and `TURN_DELAY_WORST` in [player.gd](scripts/players/player.gd)). Strafing avoids it. Receivers sink and plant the outside foot to cut. In coverage, linebackers take short read steps up and defensive backs pedal before going to their assignment, sooner the more aware they are, and both plant and drive when they break on a pass or a runner.

**Tuning the passes.** The ball speed for each kind of pass, and how long a button has to be held for each, are in [scripts/core/pass_tuning.gd](scripts/core/pass_tuning.gd). Change the numbers there and the next run uses them.

**Who gets the ball.** Whoever's hands the ball reaches first makes the play on it. A defender standing in front of the receiver on the ball's path gets it first; one behind him does not. Defenders in coverage work out whether they can beat the ball to a point on its path and step in front of it if they can; otherwise they break on where it is coming down. A ball coming down over a man's head is out of his reach unless he has gone up for it, which is what the aggressive catch, the interception and the swat do. A defender who gets there first with the receiver fighting him for it makes fewer plays than one with a clean look. If he misses, the receiver still has his chance, and a ball the receiver drops can still be picked off by a defender who has not had his go.

**Running.** A juke only fools a tackler if you juke away from him just before contact. A dive gains an extra yard or two and ends the play.

**Kicks**

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Aim | A / D or arrows | Left stick | Left stick |
| The meter: start, power, accuracy | Space or K | A | Cross |
| At the line: turn it into a fake run / fake pass | Q / E | LB / RB | L1 / R1 |
| Rugby punt or drop kick, with the ball: run | WASD | Left stick | Left stick |
| Kick coming down: get under it / fair catch | WASD / I | Left stick / Y | Left stick / Triangle |
| With the ball in your own end zone: take a knee | J | X | Square |

**Between plays**

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| No-huddle (hold after the whistle) | I | Y | Triangle |
| Spike the ball (hold after the whistle) | L | B | Circle |
| Chew the clock, on or off (while choosing a play) | Tab | LT | L2 |
| Timeout, on either side of the ball | Backspace | View | Create |

**The kicking meter.** Three presses. On a place kick or a kickoff the snap is the first of them. The second stops the power bar: on a try at goal a white line shows how much is enough, and in the red at the top the accuracy band shrinks. The third stops the marker as it runs along the lower bar. In the green the ball goes exactly where you aimed; early pulls it left and late pushes it right. A longer kick has a narrower band and a quicker marker, and so does a less accurate kicker. Take too long and the rush gets there.

**Wind.** Every game has some, up to 20 miles an hour, a little different each quarter. The arrow beside the meter shows which way it blows and how hard, and it pushes any ball that has been kicked for as long as it is in the air: ten miles an hour across moves a 45-yard field goal about two yards. The white line on the power bar allows for a wind behind you or in your face. The aim does not allow for one from the side, so aim into it. Passes are not affected.

**Blocks.** Whether a punt or a field goal is blocked is decided at random as it is kicked, and no button changes it. It is rare when everybody is matched up. A rusher who is clearly better than the man blocking him makes it more likely, and one whom nobody has makes it more likely still, which is what calling a block is for. The numbers are the `BLOCK_` ones in [kick_play.gd](scripts/game/kick_play.gd).

**Fakes.** Call one from the menu, or line up for a punt or a field goal and turn it into a fake with LB or RB; the same button again turns it back. The line-up, the camera and the meter stay just as they were, and nothing on the screen gives it away to somebody next to you. A defense that called a block bites on it. One that stayed safe usually does not.

**Rugby punt.** The punter takes the snap on the move. Run with him, kick at any time before the line, or keep it and go for the first down.

**Returns.** Playing alone, the camera goes behind your returner and the stick turns round with it. With two players on one screen it stays where it is. After a fair catch the call screen offers a kick at the posts from that spot, placed or dropped, with the other team ten yards away.

## Game rules

- Four quarters. The clock runs during a play and between plays. An incomplete pass, a score and a change of possession always stop it. A runner going out of bounds stops it only after the two-minute warning of the second quarter, in the fourth quarter and in overtime. A play that starts in time is finished.
- The two-minute warning comes in the second and fourth quarters. Quarters of two minutes have none, and the whole second quarter counts as after it.
- You have 40 seconds to snap the ball, or 25 when the clock was stopped. Too late is a delay of game, five yards. A huddle uses at least 15 seconds. While you are chewing the clock it runs the play clock down to 10.
- Three timeouts a half, and two in overtime.
- In the last two minutes of either half, or at any time when you are 17 or more points behind, you can go without a huddle: hold the button after a play, and choose from the plays of the formation you are in while both teams run to the line. The defense keeps its formation too.
- A spike costs a down and stops the clock. It can be done when a no-huddle can, but not on fourth down.
- The quarterback can take a knee on any down that was huddled for. It costs the down and a yard or two, the clock keeps running, and it is nobody's carry and nobody's rushing yards. In your own end zone it is a safety.
- Kickoffs are from the 35, and from the 20 after a safety. A touchback comes out to the 25. One that goes out of bounds is the other team's 25 yards from where it was kicked. The kicking team may have the ball once it has gone ten yards or the other team has touched it.
- On fourth down the play-call screen starts with the kicks and their fakes, and the calls against them. On any other down they are together in the last formation, "Special teams". A missed field goal gives the ball to the other team where it was kicked from, or at the 20 if that is closer to their goal line. A punt into the end zone comes out to the 20.
- A blocked kick is live. Behind the line either team can pick it up and run; the kicking team still needs the first down.
- A punt that is dropped belongs to whoever falls on it.
- Nobody may touch a man who has signalled for a fair catch, and he may not run. His team may try a fair catch kick for three on the next down, even if time has run out in the half.
- After a touchdown, choose **Extra Point** (a kick, one point) or run any play from the 2 for two points.
- Failing on fourth down gives the ball to the other team at that spot. An interception is live until the returner is tackled, goes out of bounds or scores.
- A safety is two points, and the team that gave it up kicks off from its own 20.
- Level after four quarters: one overtime period, first score wins. Still level at the end of it is a tie.

## Play designer

Press **F** (gamepad **Y** / Triangle) on the play-call screen, or open it from the **Playbook** in the [Creation Center](#creation-center). In a game it opens on the side of the ball you are calling for; the **Offense** and **Defense** buttons at the top switch sides. Your plays appear after the built-in ones.

**Offense**

- **Formations tab.** Press **+ New formation**, then pick how many **Backs**, **Tight ends** and **Receivers** it is for in the drop-down lists at the top right. Any mix of five will do: when you change one number, the others make up the difference. They come out in a legal formation; drag players, or pick one with Q / E (LB / RB) and move him with the arrows, D-pad or stick. You need one receiver on the line on each side; the designer says what is wrong until the formation is legal. Until you have moved somebody, changing the men lays the formation out again; after that everybody stays where he is. The formation keeps its men, and plays you make in it are run with them. A play you have already made keeps the men and spots it was saved with.
- **Plays tab.** Choose a formation, then **Pass**, **Run**, **Option** or **Play action**. For a pass, give each receiver a route. The Wing-T formations are there with the others: Wing-T, Spread, Split, Slot, Tight, I and Pro, each to the right and the left. So are Florida's, from Tiger to Flex, the Cardinals', which all begin with AZ, the Cowboys', which begin with DAL, and the Eagles', which begin with PHI.
- **Motion**, under the diagram, works with all four. Pick the man (he has to start off the line), the kind, and for some kinds where he ends up: across and set, short, out and back, jet, orbit (round behind the quarterback), extended (flat behind the deepest back), or one step.

The routes on offer depend on where a player lines up:

| Player | Routes |
|---|---|
| Every receiver | 5- and 10-yard in, 5- and 10-yard out, slant, curl, go, crosser, drag, corner, skinny post, fat post, hitch, snag, 8-, 12-, 15- and 20-yard out, 14-yard hook, weave and hook, seam, deep cross, post at 5 yards, angle flag, waggle flag, 12- and 15-yard in, post at 15 yards, inside then post, corner or in, bend to the middle, stick and cross, curl and slant, hitch and under, zig in, zig out, out and up, stay, receiver screen, middle, far and deep middle spot, read: curl or corner, read: in or post, slant and go, hitch and go, 8-yard hitch, 18-yard hook, read: seam or post (he bends to the post when both safeties stay deep), read: out or in (away from the man on him) |
| Wideout (widest on his side) also gets | comeback, goalline fade, 18-yard comeback |
| Slot or tight end also gets | wheel, flat, block then drag, block then delay, near spot |
| Running back | swing left/right, flat left/right, go, corner, angle, bump and release, curl, wheel, slide left/right, flare and up left/right, cross left/right, screen left/right, hook left/right, through then left/right, up the middle, read: in or out, screen middle |

A player lined up next to the tackle always counts as a tight end. He and the back can also stay in to pass block.

When the ball is on or inside the opponent's 5, every wideout's go route becomes a goalline fade, in built-in plays too.

**Runs.** Choose the kind of run (handoff, toss, draw, sneak, quarterback run, jet sweep, or fake and keep), who carries it, his path and the hole. A handoff can go to another back first, who hands it on. Belly and inside reverse are among the paths. The quarterback can watch the play afterwards, or fake a bootleg, a keep pass or the option. Then start from a blocking scheme and change any man, or set every man yourself. The schemes are Inside Zone, Outside Zone, Split Zone, Duo, Power, Counter, Trap, Iso, Sweep, Pin and Pull, Toss, Draw and Sneak. You can save your own under a name and use them on other runs.

| Group | Blocks |
|---|---|
| At the line | Drive, inside zone, reach, down block, turn out, scoop, hinge, cut, wedge, fan set, influence |
| Two men | Double team, combo (a double team, then on to a linebacker), cross block |
| On the move | Trap, kick out, pull and lead, log, fold, gut, wall off, wham |
| Second level | Climb, cut off downfield |
| Backs, tight ends, receivers | Lead, sift across, arc release, crack, stalk, run him off, fake the run, the dive, the sweep, the counter or the pitch |
| Other | Draw set (looks like a pass first), leave him |

Which blocks a man is offered depends on his position. Each also has a direction, a gap, a target (automatic, first man in the gap, a lineman, a linebacker or a defensive back) and what to do next (look for work, stay on him, climb). If the man he was meant for is not there, he takes the nearest threat.

**Option plays** are a run with three more settings: the kind, the defender to read, and either the pitch man or the routes an RPO can be thrown to.

**Play action** is a pass thrown off a fake or from a pocket that moves. Set these for the whole play:

- **Quarterback:** drop back, sprint out, keep pass, bootleg / waggle, fake and set up, one step and throw, or sprint and throw back.
- **Comes out:** the side he goes to.
- **Fakes to:** the back he fakes a handoff to, or nobody.

Then set each man. A receiver gets a route, and can carry out a fake or a block first. A man without a route gets a pass block: linemen can step and cup, fire out, set outside, drop, pull and lead, or block and then release for a screen; the others can step up in the middle, block the edge or lead a screen.

**Defense**

- **Formations tab.** Press **+ New formation**, then pick how many **Linemen**, **Linebackers** and **Backs** it is for in the drop-down lists at the top right. Any mix of eleven will do, and the numbers make up the difference as they do on offense. The eleven come out in a legal formation for you to move. Nobody may be offside, more than 20 yards deep, or on top of a teammate. As on offense, the formation keeps its men and the plays you make in it are run with them. The places keep their names (SLB, SS and so on) whoever is in them; the designer shows what kind of man has each. With fewer than four linemen, a linebacker takes the open place on the line. The formations that come with the game all use the usual four linemen, three linebackers and four backs.
- **Plays tab.** Choose a formation, then a job for each defender. The Bears' fronts, Alabama's and Wisconsin's are on the list with the rest:

| Job | What he does |
|---|---|
| Rush | Goes after the quarterback |
| Man on X, H, Z, Y or RB | Covers that player. He lines up across from him, at the depth you gave him, wherever the offense puts him |
| Deep third (left, middle, right), deep half (left, right) | Drops into a deep zone |
| Vertical hook left, right | A hook that runs with a slot receiver or tight end who goes straight up through it, and lets him go if he breaks his route off short (the outside linebackers in Tampa 2) |
| Deep middle, alone | The whole deep middle, for the only safety back there |
| Deep middle hole | Runs back down the middle to 20 yards, under the safeties (the Tampa 2 linebacker) |
| Flat (left, right), hook (left, right), middle hook, short middle | Drops into a short zone |
| Curl, curl to flat, hook to curl (each left, right) | The same, in the spaces between the flat and the hook |
| Match zones (see below) | Plays a zone until the receiver he reads runs a certain kind of route, then covers that receiver man to man |

A play can be saved once all eleven have a job. The diagram shows rushers in red, man coverage in purple, deep zones in blue and short zones in yellow. A match zone has a broken edge, and a dotted line to the receiver its man starts out reading.

**Match coverage.** A match zone is a zone with a rule for turning into man coverage. The receivers on each side of the ball are counted from the sideline in: #1 is the widest, then #2, then #3. A back in the backfield is not counted until he comes out, and then he is the next man on the side he comes out to. Once a defender has taken a receiver he stays with him for the rest of the play, and nobody else in a match zone takes the same man. Against a run, and until he takes somebody, he plays it as the zone it is.

| Job (each left, right) | His zone | Who he takes |
|---|---|---|
| Match third | Deep third | #1, if #1 goes deep |
| Match quarter | Deep outside quarter | #1, if #1 goes deep |
| Match safety | Deep inside quarter | The first inside receiver to go deep, reading from the innermost out. If none does, he helps over the top of #1 |
| Bracket #1 | Deep half | Nobody man to man: he stays over the top and inside of #1 whatever #1 runs |
| Match seam | Curl to flat | #2, if #2 goes deep or breaks out |
| Match cut | Hook to curl | #2, if #2 goes deep or breaks in |
| Match flat | Flat | The first receiver on his side to break out short |
| Match #3 (also middle) | Hook | #3, if #3 goes deep |
| Match crosser | Hook | The first receiver to cross from the other side, or a back who comes out to his side |

Cover 3 played this way is match thirds for the corners, a match seam on each side, a match crosser and a match #3 for the two hooks, and the deep middle for the free safety. Quarters is a match quarter and a match safety on each side, with match flats and a match #3 underneath. A receiver a teammate already has man to man is left to that teammate. The designer shows what the selected defender's match job does under his name.

Plays are saved in `playbook.json` in Godot's user data folder (on Linux, `~/.local/share/godot/app_userdata/Open Football/`). Use `godot --path . -- --playbook=PATH` for a different file. Files from earlier versions still load, and the old file is kept as `playbook.json.bak` the first time the new version saves. The computer never calls your saved plays.

Bindings live in [scripts/input/input_setup.gd](scripts/input/input_setup.gd).

## How it is put together

World units are yards. The offense always drives toward -Z. When the ball changes hands the rules do not turn round: the 22 players are rebuilt from the other team, the ball position is mirrored, and the stadium is rotated instead.

| Folder | What is there |
|---|---|
| [scripts/core](scripts/core) | Constants, field maths, player and team data, the uniform pattern, the two exhibition teams |
| [scripts/plays](scripts/plays) | Formations, route shapes, who may run which route, every kind of block, runs and option plays, motion, the built-in and custom playbooks |
| [scripts/game](scripts/game) | The match state machine, drive rules, the game clock and score, [one kick from the snap to the whistle](scripts/game/kick_play.gd) and its [meter](scripts/game/kick_meter.gd), [who is on the field for it](scripts/game/special_teams.gd), blocking and tackling rules, and [who blocks whom on a run](scripts/game/run_scheme.gd) |
| [scripts/players](scripts/players) | Player movement, the code-built figure and its joints ([figure_ik.gd](scripts/players/figure_ik.gd) aims arms and legs), and [catch_anim.gd](scripts/players/catch_anim.gd), which turns the catch being made into where the head, hands and ball go |
| [scripts/ai](scripts/ai) | Route running, blocking, pass rush, coverage, pursuit, returns and kick coverage, moving before the snap, pitches, CPU play calling (a quarter of its runs are options, an eighth of its passes RPOs, and half of its calls are flipped) |
| [scripts/ball](scripts/ball) | Ball flight, pass leading, catch odds ([catch_resolver.gd](scripts/ball/catch_resolver.gd)), and the catch as the rules see it: where and when each man will get his hands to the ball and what kind of catch that is ([catch_plan.gd](scripts/ball/catch_plan.gd), [catch_state.gd](scripts/ball/catch_state.gd)). None of it needs anything drawn |
| [scripts/face](scripts/face) | A face from a camera or a picture: [fetching the detector](scripts/face/face_parts.gd), [finding the face](scripts/face/face_finder.gd), [its shape from several views](scripts/face/face_shape.gd), [the dials that come nearest](scripts/face/face_fit.gd), and [the colours, hair and beard](scripts/face/face_colours.gd) |
| [scripts/input](scripts/input) | Input bindings per player, button names per controller, the human input provider, and the bot |
| [scripts/net](scripts/net) | Online games: [one tick of input](scripts/net/net_frame.gd), [a person whose input comes over the network](scripts/net/net_input.gd), [keeping two matches in step](scripts/net/net_session.gd), [correcting one that is not](scripts/net/checkpoint.gd), and [the connection](scripts/net/net_client.gd) |
| [scripts/trainer](scripts/trainer) | The skills trainer: a match with a few men in it ([drill_match.gd](scripts/trainer/drill_match.gd)), the drills, their personal bests, and a bot that can do them |
| [scripts/franchise](scripts/franchise) | The league: rules, schedule maker, standings, seeding, brackets, drafts, depth charts, aging, the quick game simulation, saving |
| [scripts/ui](scripts/ui), [scripts/camera](scripts/camera), [scripts/field](scripts/field) | Start menu, HUD, play-call screen, play designer, pause menu, camera, stadium. The colors, type and shared pieces every screen is built from are in [look.gd](scripts/ui/look.gd) and [menu_shell.gd](scripts/ui/menu_shell.gd) |
| [scripts/ui/franchise](scripts/ui/franchise) | The franchise screens, one file per page |
| [scripts/ui/trainer](scripts/ui/trainer) | The trainer's menu, and what is on the screen during a drill |
| [assets](assets) | The menu backgrounds, the picture shown while the game starts, the icons, and the IBM Plex fonts with their license |
| [sfx](sfx) | The sounds: the fanfare over the [splash screen](scripts/ui/splash_screen.gd) the [song in the menus](scripts/ui/menu_music.gd), and the [crowd and the loudspeakers](scripts/game/stadium_sound.gd) in a game |
| [tools/art](tools/art) | The scripts that model and render the backgrounds in Blender, and [the one](tools/art/boot_splash.gd) that makes the picture shown while the game starts. The game does not need them to run |

Seven design choices matter if you want to change things:

1. **The rules never touch rendering.** [FootballMatch.step](scripts/game/match.gd) advances the whole game by one tick and can run without a window. That is what makes the simulation tests below possible.
2. **Whoever controls a team is an `InputProvider`.** A person is [HumanInput](scripts/input/human_input.gd); the [BotInput](scripts/input/bot_input.gd) makes the same decisions in code. One provider runs its team's offense and its defense, and the game does not know whether it is a person.
3. **A practice drive is a match with no [GameState](scripts/game/game_state.gd).** The score, clock and possession live in that one class, which has no scene dependencies. Without it the match plays one drive at a time, as the first version of the game did.
4. **A franchise is plain data.** [Franchise](scripts/franchise/franchise.gd) and everything under it has no scene dependencies either, so a league can be drafted and played through whole seasons without a window. When you play a game it hands the match two ordinary `TeamData` objects (the 23 starters from each depth chart) and takes back the score; the match does not know it is part of a season.

5. **A drill is a match with fewer men.** [DrillMatch](scripts/trainer/drill_match.gd) runs the match's own live step, so movement, blocks, tackles, passes and catches are the game's and not a copy. A [Drill](scripts/trainer/drill.gd) says who is on the field, where they start and what counts as winning. To add one, write that file and list it in [drill_catalog.gd](scripts/trainer/drill_catalog.gd); the menus and the tests pick it up from there.
6. **An online game is the same match run twice.** Both computers start [FootballMatch](scripts/game/match.gd) from the same seed and give it the same input on every tick, so nothing but input has to be sent ([net_session.gd](scripts/net/net_session.gd)). This only works while the match depends on nothing else. In anything `step` reaches, take chance from the match's own `rng`, and never use the time of day, the frame rate, or what is drawn. State that lasts from one play to the next belongs in [checkpoint.gd](scripts/net/checkpoint.gd) too; `net_tests.gd` fails when something is missing. Raise `config/version` in `project.godot` with every change to how the game plays: only equal versions can meet.
7. **A number that can be tuned is a `static var`, not a `const`.** [tuning_catalog.gd](scripts/core/tuning_catalog.gd) lists each one with its range and what it does, and [tuning.gd](scripts/core/tuning.gd) changes them and reads and writes the YAML. To add a slider, make the number a `static var` and give it a line in the catalog; the default is whatever the script says, and `sliders_tests.gd` checks the line. Do not copy such a number into a `const` or keep it from one game to the next, or the slider will not reach it.

Each player in a two-player game gets a private copy of the input actions (`p1_snap`, `p2_snap`, ...) bound to their own device; see [input_setup.gd](scripts/input/input_setup.gd). Godot already maps Xbox and PlayStation controllers onto the same buttons, so only the names differ, and those are in [glyphs.gd](scripts/input/glyphs.gd).

Adding a play is a few lines in [offense_playbook.gd](scripts/plays/offense_playbook.gd): pick a formation and give each player a route or a block. The CPU calls the plays in `all()`, which includes the `REPERTOIRE` of passes first drawn in the designer; plays saved in the designer are never added to it, nor are those in [delaware_playbook.gd](scripts/plays/delaware_playbook.gd), [florida_playbook.gd](scripts/plays/florida_playbook.gd) and, for the defense, [bears_playbook.gd](scripts/plays/bears_playbook.gd). The play-call screen draws its diagram automatically, and the tests check it is a legal formation.

## Tests

```sh
godot --headless -s tests/run_tests.gd      # unit tests for the rules and maths
godot --headless -s tests/special_tests.gd  # the same for the clock and special teams
godot --headless -s tests/sim_drives.gd     # the bot plays 300 drives; checks the stats look like football
godot --headless -s tests/sim_games.gd      # two bots play 20 full games; checks they finish and the totals are sane
godot --headless -s tests/sim_kicks.gd      # kicks and returns by the hundred; checks distances, blocks and returns
godot --headless -s tests/input_smoke.gd    # plays a practice drive and makes plays in the designer through simulated keyboard and gamepad input
godot --headless -s tests/game_smoke.gd     # menu, a two-player game on two devices, the defensive designer, one player vs CPU
godot --headless -s tests/sim_franchise.gd  # leagues of 4, 7, 12 and 32 teams: draft, two seasons, playoffs, rookie draft, saving
godot --headless -s tests/splash_smoke.gd   # the splash screen: the fanfare, the menu after it, and cutting it short with a key, a controller or a click
godot --headless -s tests/music_smoke.gd    # the song in the menus: there with the menu, gone in a game, and back after it
godot --headless -s tests/stadium_smoke.gd  # the crowd and the loudspeakers in a game, and the team running in before it
godot --headless -s tests/franchise_smoke.gd  # the franchise screens from new league to a second preseason, with one game played on the field
godot --headless -s tests/sliders_tests.gd  # custom sliders: every one is found, changes its number and goes back; reading and writing YAML
godot --headless -s tests/sliders_smoke.gd  # the creation center: change, save, load and reset sliders with the keyboard and then a controller
godot --headless -s tests/playbook_smoke.gd # the playbook: hide, copy, edit and delete plays, rename formations, and make and choose playbooks for the offense and for the defense with the keyboard and then a controller, practice on defense
godot --headless -s tests/designer_smoke.gd # opens and saves every Delaware, Florida, Cardinals, Cowboys, Eagles, Bears, Alabama and Wisconsin play in the play designer, and draws a play action pass from nothing
godot --headless -s tests/player_tests.gd   # the player creator's files: every setting out and back, units, mistakes in a file, and joining a team
godot --headless -s tests/creator_smoke.gd  # the player creator: make, save, export and import a player with the keyboard and then a controller, edit one in a franchise, and give him a face from a stand-in camera and a picture
godot --headless -s tests/face_tests.gd     # faces from pictures: the shape, the dials, the colours and the file checks, on made-up faces; needs no detector
godot -s tests/face_roundtrip.gd            # photographs made-up players, makes their faces again and measures how near they come; needs a screen and the detector
godot --headless -s tests/trainer_smoke.gd  # main menu, a drill, its summary, the next level and back, with the keyboard and then a controller
godot --headless -s tests/net_tests.gd      # online: two matches over a bad line stay the same, and checkpoints put a stray one right
godot --headless -s tests/online_smoke.gd   # online: two copies of the game, through the menus and a stand-in server that keeps hanging up
```

The smoke tests run in real time (up to about two minutes each; with `--fixed-fps 60` after `--headless` they take seconds) and ignore any real controller that is plugged in. They show the game responds to each device's events; they cannot show that a particular physical controller works.

The franchise simulation takes `-- --seed=N --sizes=4,12`. Its points-per-team figure is the quick simulation's; compare it with the game simulation's when tuning [quick_sim.gd](scripts/franchise/quick_sim.gd).

The game simulation prints points per team, punts, field goals, extra points, interceptions and returns. Pass `-- --games=N --seed=N --quarter=S --verbose` to vary it. To share the games out between several processes give each `--part` and its own `--from=N`.

The kick simulation takes `-- --kinds=punt,kickoff --n=200 --seed=N`, and `--from=77,67` for the yard lines tries at goal are made from.

The drive simulation prints completion rate, yards per attempt, yards per carry, sack rate, interception rate and the share of drives that score, and fails if any of them leaves a sanity range. Use it when tuning: change a number, run it, see what moved. Pass `-- --drives=N --seed=N` to vary it.

To see why a single play went the way it did:

```sh
godot --headless -s tests/trace_play.gd -- --play="PA Post" --defense="Cover 3" --seed=3 --watch=X,CB1
```

If you change how the head is drawn, work out again what each face dial does to what the detector sees. This needs a screen and the detector, and writes [face_measures.gd](scripts/face/face_measures.gd):

```sh
godot --path . -s tools/face_calibrate.gd -- shoot /tmp/heads 400 1    # made-up heads; run it several times at once with other seeds
godot --headless --path . -s tools/face_calibrate.gd -- work /tmp/heads
```

To look at catches rather than count them, the catch lab stages each situation (in stride, high, low, over the shoulder, one hand, diving, toe-tap, drops, bobbles, contested balls, picks, hits) with the real match code, finds a seed that gives the outcome it is meant to show, and saves contact sheets from a side camera, a front camera and the game camera:

```sh
godot --path . --fixed-fps 60 res://tools/catch_lab.tscn -- --out=/tmp/catches            # every case
godot --path . --fixed-fps 60 res://tools/catch_lab.tscn -- --out=/tmp/catches --cases=dive,toe_tap --tight
godot --path . --fixed-fps 60 res://tools/catch_lab.tscn -- --list
```

It opens a small window (it has to draw), and prints for each case how far the hands were from the ball, the largest jump of the ball or a hand between frames, and how far planted feet slid. The cases are in [catch_cases.gd](tools/catch_cases.gd).

## Roadmap

Roughly in order: penalties and fumbles, changing the play at the line, line stunts, a bigger playbook, injuries, trades and player statistics in the franchise, real models and animation, sounds from the players and the ball.

## Contributing

Issues and pull requests are welcome. Please keep contributions original: no names, logos, rosters, art, audio or code from real leagues or commercial games.

## License

[MIT](LICENSE).

## Credits

"Victory Fanfare (Sky Hound) Enhanced" by SilverIllusionist (Freesound)
"Ska Band Trumpet Solo" by SilverIllusionist (Freesound)
"High School Hero" by Silent Partner
"Crowd Cheering" by u_xg7ssi08yr
"General Crowd Commotion" by arunangshubanerjee
"Black and White" by Max Surla/Media Right Productions