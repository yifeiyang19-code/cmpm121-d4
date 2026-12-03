# Lantern Festival Dragon — Design

**Team:** Yifei Jason Yang / Aayan Abudullah

## Target

A red-and-gold festival dragon moves through a temple courtyard,
collecting peaches of immortality. Lanterns along its back give it
a warm glow against the darker ground.

Each peach adds one body segment and one point. Hitting a wall or
the dragon's own body ends the run. We want the game to feel festive
and deliberate: the challenge comes from planning a route as the
dragon grows.

Each text level defines its board size: Front Gate is 25 × 17 cells,
Lantern Rows is 25 × 16, and Inner Shrine is 27 × 16. The dragon waits
for a direction key before moving. After a crash, the player can
press Enter or Space to return to a fresh run of the current level.

## Menu choices

Our two extensions come from two different groups: Language and
Content. Both are now built; see "Current verification status" below
for what has been checked so far and what has not.

| Item | Group | Done when (in our words) |
| --- | --- | --- |
| Levels in text files | Language | We can play at least three temple courtyard layouts stored as text files in `levels/`. Each character represents one cell, and a documented legend maps characters to tile kinds. Adding another courtyard requires no code changes. Parser tests load every level and verify that the dragon starts on clear floor without overlapping walls. |
| Sound as code | Content | A script generates three distinct sound effects: a chime when the dragon eats a peach, a percussion hit when it crashes, and a bell when a run starts. Signals from the rules core trigger playback in the app. The core remains independent of audio nodes. We can regenerate the sounds and hear all three during play. |

The courtyard levels change the routes available to the player
while keeping the same movement and collision rules. The sounds
make eating, starting, and crashing easier to recognize.

- **Levels in text files.** Three courtyards live in `levels/`:
  `01_front_gate.txt`, `02_lantern_rows.txt`, and `03_inner_shrine.txt`.
  `core/level.gd` reads each file into a `Board` and a spawn cell. The
  game lists the folder when it starts, so a new file is a new level
  with no code change. Press **N** while waiting to start, or after a
  crash, to move to the next level. The order follows the file names.
- **Sound as code.** `scripts/sounds.ts` synthesizes `sounds/start.wav`
  (bell), `sounds/eat.wav` (chime), and `sounds/crash.wav` (percussion
  hit). `Session` emits `started`, `ate`, and `crashed`, and
  `app/main.gd` connects them to three `AudioStreamPlayer` nodes.

### Polish after the extensions

The dragon now speeds up as it eats: every peach trims a little time
off each step until it reaches a top speed at 13 peaches, so a long run
keeps getting harder. On a restart or level change the camera jumps
straight to the new dragon instead of gliding over from the old spot.
The HUD uses larger outlined text and shows a best score that lasts
across restarts and level changes until the game is closed.

## Words we use

| Word | Meaning | In code |
| --- | --- | --- |
| cell | One square of the board | `Vector2i` |
| board | The grid and the tile kind at each position | `Board` in `core/board.gd` |
| tile kind | A category of ground with shared rules, such as floor or wall | `Board.TILES` |
| dragon | The creature controlled by the player | `Dragon` in `core/dragon.gd` |
| body | An ordered list of occupied cells, with the head first | `Dragon.body` |
| piece | A head, straight body, turning body, or tail model | `Kit.Piece` and `PIECES` |
| session | One run, including its board, dragon, food, score, and state | `Session` in `core/session.gd` |
| tick | One discrete step of the rules | `Session.tick()` and `Dragon.tick()` |
| pace | How many seconds each tick takes; it shrinks as the score grows, down to a fixed fastest value | `Session.tick_seconds()` |
| food | One peach placed on an unoccupied floor cell | `Session.food` and the food model |
| score | The number of peaches eaten during the current run | `Session.score` |
| state | Whether a run is waiting, running, or over | `Session.State` |
| steer | Submit a direction; an accepted first direction starts the run | `Session.steer()` |
| crash | Attempting to enter a solid cell or a body cell that remains occupied | `Session.tick()` |
| seed | The starting value used to reproduce random food placement | The seed passed to `Session` |
| level | One courtyard layout, read from a text file in `levels/` | `Level` in `core/level.gd` |
| legend | Which tile kind each level character makes | `Level.LEGEND` |
| spawn | The cell marked `@`, where the dragon's head starts | `Level.spawn` |
| started, ate, crashed | What a session announces as it happens | Signals on `Session` |

## Where things live

### Rules

`core/` contains the rules and data.

- `core/board.gd` stores tile kinds and answers whether a cell is solid.
- `core/dragon.gd` handles movement, growth, and queued turns.
- `core/session.gd` owns the board, dragon, food, score, and run state.
  It decides when food is eaten, when a collision ends the run, and how
  fast the run moves.
- `core/kit.gd` chooses the model piece and rotation for each body cell.
- `core/level.gd` reads a level file into a board and a spawn cell, and
  reports a clear error for a bad file.

The rules do not depend on engine nodes, keyboard input, audio
playback, or the screen.

### Presentation and input

`app/main.gd` receives keyboard events and passes directions to the
session. It advances the session at the pace `Session.tick_seconds()`
reports and draws the resulting body, food, score, best score, and
status message.

`app/stage.gd` handles the environment, lighting, ground, and model
loading.

Presentation reads the session's state after each update. Events
that need a reaction at the moment they happen arrive as signals:
`Session` emits `started` when the first accepted direction starts a
run, `ate(cell)` when the head enters the peach's cell, and `crashed`
when the next cell is solid or part of the body that stays. The app
connects these to sound playback each time it creates a session. A
restart or level change replaces the session, and the old session's
connections go with it, so sounds never double up.

### Generated assets

`tools/build_art.py` creates the dragon, courtyard tiles, peach,
and materials through Blender's Python API.

`deno task art` generates:

- `art/dragon_kit.glb`, which Godot loads and we commit.
- `art/dragon_kit.blend`, which is generated for inspection and ignored by Git.

`deno task sounds` runs `scripts/sounds.ts`, which rewrites
`sounds/start.wav`, `sounds/eat.wav`, and `sounds/crash.wav`. We
commit the `.wav` files and the `.wav.import` files Godot creates
for them, because the web export needs them.

We change the script and regenerate the assets rather than editing
the generated GLB or WAV files by hand.

### Tests

`tests/` checks the rules without opening a game window. The runner
executes files ending in `_test.gd` and methods beginning with `test_`.

## Adding a tile kind

A teammate adding a tile kind should:

1. Add its name and rule properties to `Board.TILES` in `core/board.gd`.
2. Add a matching model builder in `tools/build_art.py`.
3. Register the builder under the same name in the script's `TILES` registry.
4. Arrange for the board to use that tile kind.
5. Add tests for any new rule behavior.
6. Run `deno task art` to regenerate the model kit.
7. Inspect the tile in Godot and run `deno task ci`.

To use the new kind in levels, also add a character for it to
`Level.LEGEND` in `core/level.gd` and to the legend table under
"Level format". A new layout that uses existing tile kinds needs only
a new file in `levels/`.

## Level format

One character per cell. Every row must be the same width; blank lines
are ignored.

| Character | Tile kind | Notes |
| --- | --- | --- |
| `#` | wall | solid |
| `.` | floor | |
| `@` | floor | the dragon's head at the start; exactly one per level |

The dragon starts heading right, so the three cells left of `@` (the
rest of its body) and the cell right of it (its first step) must be
floor. A file that breaks a rule fails to load with an error naming
the file. Unknown characters and blocked spawns report a row and
column; width errors name the row, and missing or duplicate spawns
report the number found.

To add a level, save a new `.txt` file in `levels/` using these
characters, then run `deno task test`. `tests/level_test.gd` loads every
file in the folder and checks that it parses, that the whole starting
body and first step are on floor, and that the first peach lands on
free floor.

## Sounds

| Sound | File | Plays when | Signal |
| --- | --- | --- | --- |
| bell | `sounds/start.wav` | the first accepted direction starts a run | `Session.started` |
| chime | `sounds/eat.wav` | the head enters the peach's cell | `Session.ate(cell)` |
| percussion hit | `sounds/crash.wav` | the dragon runs into a wall or its body | `Session.crashed` |

All three are 16-bit mono WAV at 22,050 Hz, built from sine waves,
envelopes, and a fixed-seed noise generator. Running
`deno task sounds` again produces byte-identical files.

## Patterns, and what they bought us

### Separation of rules and presentation

The rules live in `core/`, while `app/` handles input and presentation.
This lets us test collisions, growth, and food placement without a
window.

It also keeps responsibilities clear: the session decides whether
the dragon crashed, and the app decides how to show that result.

### Command queue

`Dragon` queues direction changes and applies them on successive
ticks. This preserves short key presses and handles two quick turns
without applying both within the same movement step.

The queue also rejects direct reversals and has a fixed maximum size.

### Type Object

`Board.TILES` describes tile kinds through data. Collision rules ask
whether a tile is solid instead of checking a particular tile name.

This makes another tile with existing behavior easier to add.
A tile with genuinely new behavior may still require new rules.

### Flyweight

The app reuses the loaded meshes across body segments and ground
instances. Each segment has its own position and rotation while
sharing its model resource.

### Observer

`Session` emits `started`, `ate`, and `crashed`, and the app subscribes.
The rules report what happened without knowing that sound exists, so
the core stays free of audio nodes and a new reaction, such as a
particle effect, is a new connection rather than an edit to the rules.

### Data-driven levels

Each courtyard is data in `levels/`, and the game finds the files at
run time. Adding a layout means adding a file, not editing code
(open/closed). The cost is that a bad file is only caught when it is
loaded, which is why every level is loaded by a test.

### Scripted asset pipeline

The model script is the source of the art. Regeneration makes model
changes repeatable and keeps their construction visible in version
control.

The cost is that manual edits to generated output are not preserved
by the next build.

## One idea we carried over

### The problem

When game rules depend directly on keyboard input, scenes, and
drawing, it becomes difficult to test them in isolation. A rule
change may require launching the whole game just to check one case.

### The practice

Keep a small rules core apart from the presentation framework.
Pass input into it and inspect its resulting state. Test behavior
at that boundary.

This is the same separation used in our earlier TypeScript work.

### The Godot mechanism and what changed

Here, the core uses plain GDScript classes extending `RefCounted`.
The Godot app translates input events into session operations and
turns session state into visible meshes and labels.

The tests run through headless Godot rather than a TypeScript test
runner. They still need the Godot executable, but they do not need
a visible game window.

Godot's vectors and model resources are useful for this project.
However, scene-tree access must stay out of the core. The boundary
check catches obvious violations, while code review is still needed
to catch rules accidentally placed in the app.

## Sources we relied on

We use Godot 4.7 and Blender 5.2 references to match the project's
tool versions.

| Claim or question | Source | How we checked it |
| --- | --- | --- |
| Lantern emission and strength across glTF export | [Blender 5.2 glTF exporter manual — Emissive](https://docs.blender.org/manual/en/5.2/addons/scene_gltf2.html#emissive) | The script sets Lantern emission to `#ffb347` with strength `1.5`, and the model generation task succeeds. The November 28, 2026 deployed web playtest used the earlier strength `3.0`, and the exported lanterns visibly glowed; we lowered it to `1.5` on December 3, 2026 because that glow washed out detail. This confirms visible emission after export and import; the rendered intensity was not measured. |

## Current verification status

### Baseline (November 28, 2026)

- The art generation task succeeds.
- GDScript formatting has been applied.
- The full local CI task passes.
- All 27 rule tests pass.
- The game passes a short headless startup check.

### Menu extensions (November 30, 2026)

| Check | Status |
| --- | --- |
| Formal test runner (`deno task test`) | Passed in Godot 4.7.2: 40 tests, 0 failures. The 13 additions cover 9 level tests, 3 signal tests, and 1 level-session spawn test. |
| `deno task fmt` | Passed: 0 files reformatted, 15 left unchanged. |
| Full `deno task ci` (script checks, boundary, format, lint, import, tests, web export) | Passed on this version, including all 40 tests and the web build. |
| `deno task sounds` regenerates the three files | Checked: two runs produced byte-identical files. |
| Local gameplay with agent assistance | All three levels loaded and ran. N cycled through the levels and back to the first. Wall collisions ended runs; Enter and Space restarted into the waiting state with score zero. |
| Local sound playback | The player confirmed hearing the start, eating, and crash sounds. Agent checks covered generation, signal tests, and playback connections; the agent did not directly hear the speakers. |
| Web export contents | The build included all three text levels and the three imported sounds. |
| Same checks on GitHub Pages, including the bell on the first key press | Checked by Aayan on December 2, 2026 in Chrome: all three levels, N, scoring, crashes, restart, and all three sounds worked. |

### Online acceptance — November 28, 2026

The deployed [GitHub Pages game](https://yifeiyang19-code.github.io/cmpm121-d4/)
was played in a browser with agent assistance.

- Repeated 90-degree turns showed no obvious gaps, misalignment, or
  overlapping pieces at the tested corners.
- The red body, gold details, and lantern emission were visible in
  the deployed game.
- Eating a peach increased the score and added a body segment.
- Hitting a wall stopped the run and displayed the final score and
  restart instructions.
- Both Enter and Space restarted the game, reset the score to zero,
  and returned it to waiting for a direction key.
- No browser console warnings or errors were captured during this test.

Self-collision and entering the cell vacated by the tail were not
retested online in this session; their evidence remains the passing
local rule tests. The visual checks cover the observed play sequences,
not every possible body arrangement.

Both presentation issues found in this test are now fixed. The camera
used to glide slowly from its old position after a restart, which could
leave part of the dragon outside a narrow browser window; it now snaps
straight to the dragon on restart and level change. The lantern glow
that washed out detail was softened from strength `3.0` to `1.5`, and
the eye glow from `4.0` to `2.5`.

### Release status

The baseline was committed and pushed as
`a472770b5828ed5935980f9e652f3a889e2df329`. Its Deploy workflow succeeded,
and the deployed game passed the online checks above. The optional
ReviewBot run failed because `REVIEW_BOT_TOKEN` was missing; this did
not prevent deployment.

The online acceptance record was committed and pushed as
`8ad1362c76e9ec28ccadb38eeaff0feb9dd2da05` and is available on GitHub.
The two menu extensions pass local CI and the local checks recorded
above, and Aayan checked them on GitHub Pages on December 2, 2026 (see
"Current verification status"). The November 28 online checks above
apply to the earlier baseline.