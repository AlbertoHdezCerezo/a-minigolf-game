# Testing

The reasoning behind §2 of the checklist. Based on the godot-testing guidance of the community skills and the GUT and gdUnit4 projects. The framework itself is chosen in its own ticket; this file says what good tests look like in either.

## What to test

The rules the game depends on (CODE-04), which a playtest can miss or a refactor can break quietly:
- ball physics: rolling and slowing down, ramps and rolling back, wall bounces, flight and landing;
- ball rest detection (a slow ball, the top of a failed climb, jitter);
- shot maths: the cancel distance, the power curve, the maximum;
- holed and lost: a slow ball drops in, a fast one rolls over the rim, a ball off the kicker is lost;

Scene tests also cover the input gestures (QA-02): a press and drag, a double press and drag, a tap with two fingers, a cancelled drag.

Later prototypes add theirs under the same rule: stroke counting and the stroke limit, the last lie, unlock order, save and load.

Make them testable by keeping each rule in code that runs without the whole game: a `RefCounted` class (`BallPhysics`, `ShotMath`, `HoleRules`) or a Resource method, called by the node that uses it. A rule buried in `_physics_process` of a big scene can only be tested by playing.

What not to test: the engine itself (that `add_child` works, that an export shows), private members, rendering output, one-line getters, every invalid input.

Feel, visuals and juice are checked by playing; the PR says how and where (editor, phone, web build).

## Good tests

- **They can fail.** Assert on what the code produces, not on the double you set up. Remove the code under test and the test goes red.
- **Doubles stop at the boundary.** Replace dependencies (save storage, time, input), never the thing being tested.
- **One behaviour each**, named for it: `test_ball_off_the_kicker_is_lost`.
- **Deterministic.** Step physics a known number of ticks, seed random generators, never wait on real time.
- **Floats with a tolerance** (`assert_almost_eq`, `is_equal_approx`).
- **Clean up.** Nodes a test adds are freed by the framework (`add_child_autofree()` in GUT, `auto_free()` in gdUnit4); signals are watched before the action that emits them.
- **Async with limits.** Awaited signals have a timeout.

## Three levels

QA-02 asks for three levels of tests:

- **Unit tests** check logic: the drag thresholds, the power curve, the camera framing.
- **Simulation tests** fire shots without a screen and check the outcome: the ball climbs a ramp, bounces off a bank wall, rolls across joins without a bump, drops into the cup.
- **Scene tests** drive a drag with simulated input and check the HUD and the shot states.

Each test names the requirement IDs it checks, such as BALL-05, so CI can report which requirements have tests (QA-03).

## Layout

`tests/` mirrors `scenes/` and `utils/` (ARC-02): `scenes/core/ball/ball_physics.gd` → `tests/scenes/core/ball/test_ball_physics.gd`. Two tests there check the one-way dependencies: `utils/` never uses core, and core never refers to `scenes/debug/`.

## The frameworks

| | GUT | gdUnit4 |
|---|---|---|
| What | GDScript unit testing, MIT | GDScript and C# testing with a scene runner, MIT |
| Godot 4 | GUT 9.x; pick the release that matches the engine version | v6–v7; pick the release that matches the engine version |
| Tests | `extends GutTest`, files `test_*.gd`, methods `test_*` | `extends GdUnitTestSuite`, methods `test_*` |
| Doubles | `double()`, `stub()`, spies | `mock()`, `spy()` |
| Scenes and input | `add_child_autofree()`, input sender | scene runner (simulate touch, mouse, wait for signals) |
| Headless | `godot --headless -s addons/gut/gut_cmdln.gd -gexit` (exit 1 on failure, JUnit XML) | `addons/gdUnit4/runtest.sh -a res://tests`, or the `gdUnit4-action` GitHub Action |

Both are addons: once chosen, it gets a `CREDITS.md` row and its version is pinned to the engine's.
