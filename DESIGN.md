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

The board is 48 × 48 cells. The dragon waits for a direction key
before moving. After a crash, the player can press Enter or Space
to return to a fresh run.

## Menu choices

Our planned extensions come from two different groups: Language and
Content. Both are planned work rather than current game features.

| Item | Group | Done when (in our words) |
| --- | --- | --- |
| Levels in text files | Language | We can play at least three temple courtyard layouts stored as text files in `levels/`. Each character represents one cell, and a documented legend maps characters to tile kinds. Adding another courtyard requires no code changes. Parser tests load every level and verify that the dragon starts on clear floor without overlapping walls. |
| Sound as code | Content | A script generates three distinct sound effects: a chime when the dragon eats a peach, a percussion hit when it crashes, and a bell when a run starts. Signals from the rules core trigger playback in the app. The core remains independent of audio nodes. We can regenerate the sounds and hear all three during play. |

The courtyard levels will change the routes available to the player
while keeping the same movement and collision rules. The sounds
will make eating, starting, and crashing easier to recognize.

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
| food | One peach placed on an unoccupied floor cell | `Session.food` and the food model |
| score | The number of peaches eaten during the current run | `Session.score` |
| state | Whether a run is waiting, running, or over | `Session.State` |
| steer | Submit a direction; an accepted first direction starts the run | `Session.steer()` |
| crash | Attempting to enter a solid cell or a body cell that remains occupied | `Session.tick()` |
| seed | The starting value used to reproduce random food placement | The seed passed to `Session` |

## Where things live

### Rules

`core/` contains the rules and data.

- `core/board.gd` stores tile kinds and answers whether a cell is solid.
- `core/dragon.gd` handles movement, growth, and queued turns.
- `core/session.gd` owns the board, dragon, food, score, and run state.
  It decides when food is eaten and when a collision ends the run.
- `core/kit.gd` chooses the model piece and rotation for each body cell.

The rules do not depend on engine nodes, keyboard input, audio
playback, or the screen.

### Presentation and input

`app/main.gd` receives keyboard events and passes directions to the
session. It advances the session on a fixed tick interval and draws
the resulting body, food, score, and status message.

`app/stage.gd` handles the environment, lighting, ground, and model
loading.

At present, presentation reads the session's state after updates.
For Sound as code, we plan to add core signals for run start, food
collection, and crashes. The app will connect those signals to
sound playback.

### Generated assets

`tools/build_art.py` creates the dragon, courtyard tiles, peach,
and materials through Blender's Python API.

`deno task art` generates:

- `art/dragon_kit.glb`, which Godot loads and we commit.
- `art/dragon_kit.blend`, which is generated for inspection and ignored by Git.

We change the script and regenerate the assets rather than editing
the generated GLB by hand.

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

Once text-file levels are implemented, also add a character to the
level legend and document it. A new layout using existing tile kinds
should then require only a new level file.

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
| Lantern emission and strength across glTF export | [Blender 5.2 glTF exporter manual — Emissive](https://docs.blender.org/manual/en/5.2/addons/scene_gltf2.html#emissive) | The script sets Lantern emission to `#ffb347` with strength `3.0`, and the model generation task succeeds. During the deployed Godot web playtest on November 28, 2026, the exported lanterns visibly glowed. This confirms visible emission after export and import; the rendered intensity was not measured. |

## Current verification status

- The art generation task succeeds.
- GDScript formatting has been applied.
- The full local CI task passes.
- All 27 current rule tests pass.
- The current game passes a short headless startup check.
- The two menu extensions are planned, not implemented.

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

Two presentation improvements remain: the strong lantern glow washes
out some detail, and part of the dragon can be clipped by the edge of
a narrow browser window after restarting.

### Release status

The baseline was committed and pushed as
`a472770b5828ed5935980f9e652f3a889e2df329`. Its Deploy workflow succeeded,
and the deployed game passed the online checks above. The optional
ReviewBot run failed because `REVIEW_BOT_TOKEN` was missing; this did
not prevent deployment.

The online acceptance record was committed and pushed as
`8ad1362c76e9ec28ccadb38eeaff0feb9dd2da05` and is available on GitHub.
The two menu extensions remain future work.
