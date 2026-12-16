# Testing

The reasoning behind §2 of the checklist. Based on the godot-testing guidance of the community skills and the GUT and gdUnit4 projects. The framework itself is chosen in its own ticket; this file says what good tests look like in either.

## What to test

The rules the game depends on, which a playtest can miss or a refactor can break quietly:
- stroke counting, the stroke limit and the score it gives;
- out of bounds: back to the last lie, plus one stroke;
- ball rest detection (on a slope, on an edge, jitter);
- cup capture (fast ball over the cup, ball on the lip);
- unlock order, secret cups, save and load (old versions, missing fields);
- input gestures: minimum drag, maximum power, cancel by dragging back.

Make them testable by keeping each rule in code that runs without the whole game: a `RefCounted` class or a Resource method, called by the node that uses it. A rule buried in `_physics_process` of a big scene can only be tested by playing.

What not to test: the engine itself (that `add_child` works, that an export shows), private members, rendering output, one-line getters, every invalid input.

Feel, visuals and juice are checked by playing; the PR says how and where (editor, phone, web build).

## Good tests

- **They can fail.** Assert on what the code produces, not on the double you set up. Remove the code under test and the test goes red.
- **Doubles stop at the boundary.** Replace dependencies (save storage, time, input), never the thing being tested.
- **One behaviour each**, named for it: `test_out_of_bounds_returns_ball_to_last_lie`.
- **Deterministic.** Step physics a known number of ticks, seed random generators, never wait on real time.
- **Floats with a tolerance** (`assert_almost_eq`, `is_equal_approx`).
- **Clean up.** Nodes a test adds are freed by the framework (`add_child_autofree()` in GUT, `auto_free()` in gdUnit4); signals are watched before the action that emits them.
- **Async with limits.** Awaited signals have a timeout.

## Layout

```
tests/
  unit/          # rules and Resources, no scene needed
  integration/   # a scene with its children, a hole played by a recorded Shot
```

Test files mirror what they test: `ball/ball_rest.gd` → `tests/unit/ball/test_ball_rest.gd`.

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
