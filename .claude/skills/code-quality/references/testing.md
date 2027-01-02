# Testing

The reasoning behind §2 of the checklist. Based on the godot-testing guidance of the community skills, the gdUnit4 project, and Sandi Metz's rules for unit tests (the talk "The Magic Tricks of Testing" and chapter 9 of *Practical Object-Oriented Design*), told here in our own words for GDScript.

## What to test

The rules the game depends on (CODE-04), which a playtest can miss or a refactor can break quietly:
- ball physics: rolling and slowing down, ramps and rolling back, wall bounces, flight and landing;
- ball rest detection (a slow ball, the top of a failed climb, jitter);
- shot maths: the cancel distance, the power curve, the maximum;
- holed and lost: a slow ball drops in, a fast one rolls over the rim, a ball off an open side is lost;

Scene tests also cover the input gestures (QA-02): a press and drag, a double press and drag, a tap with two fingers, a cancelled drag.

Later prototypes add theirs under the same rule: stroke counting and the stroke limit, the last lie, unlock order, save and load.

Make them testable by keeping each rule in code that runs without the whole game: a `RefCounted` class (`ShotMath`, `LevelGameState`) or a Resource method, called by the node that uses it. A rule buried in `_physics_process` of a big scene can only be tested by playing.

The ball is the exception: the engine moves it, so its tests fire shots at the `Ball` scene on a small hole built in code and wait for physics frames. To run fast and still step at 1/60 s, they raise `Engine.time_scale` and `Engine.physics_ticks_per_second` by the same factor, and put both back after each test.

What not to test: the engine itself (that `add_child` works, that an export shows), private members, rendering output, one-line getters, every invalid input.

Feel, visuals and juice are checked by playing; the PR says how and where (editor, phone, web build).

## Which messages to test

Read the unit under test as an object that receives messages (its public methods), sends messages to itself (its private `_` methods) and sends messages to others (calls on collaborators, signals it emits, errors it pushes). Each message is a **query**, which returns something and changes nothing, or a **command**, which changes something and returns nothing that matters. What to test follows from that:

| Message | Test it by |
|---|---|
| Incoming query | asserting what it returns |
| Incoming command | asserting its direct, public side effect: the value read back through the public interface |
| Sent to self (`_private`) | nothing: it is covered through the public methods, and testing it pins the implementation |
| Outgoing query | nothing: stub the answer if the test needs one, but don't assert that it was asked |
| Outgoing command | asserting that it was sent: the signal emitted (`assert_signal(...).is_emitted()`), the call on a mock (`verify()`), the error pushed (`assert_error(...).is_push_error()`), not what the receiver did with it |

```gdscript
# Incoming command: the public side effect, and the outgoing command it sends.
func test_set_value_changes_the_setting() -> void:
	config.set_value(&"max_speed", 5.0)

	assert_float(config.max_speed).is_equal_approx(5.0, 0.0001)


func test_set_value_announces_the_change() -> void:
	monitor_signals(config)

	config.set_value(&"max_speed", 5.0)

	await assert_signal(config).is_emitted(config.changed)
```

- **Test the interface, not the implementation.** A test breaks when behaviour changes, never because a private method was renamed or split.
- **The receiver tests its own effects.** When A tells B to do something, A's test checks that the message was sent and B's test checks what B does with it; neither checks the other's state.
- **Role tests.** When several classes play the same role (every `*Config` is an `EditableConfig`, every biome part is a `BiomePart`), one test runs the role's contract over all of them, found by class or by folder, so a new one is checked without a new test.
- **Doubles honour the contract.** A double must not drift from what it stands in for. Metz keeps hand-written doubles honest by running the role's test on them too; this project goes further and prefers `mock()` and `spy()` of the real class, and allows a hand-written stand-in only when the role test runs on it.
- **Few, fast and stable.** The aim is the fewest tests that prove the contract. A test that keeps failing on refactors that change no behaviour is testing the implementation: rewrite it against the interface.

## Good tests

- **They can fail.** Assert on what the code produces, not on the double you set up. Remove the code under test and the test goes red.
- **Doubles stop at the boundary.** Replace dependencies (save storage, time, input), never the thing being tested.
- **One behaviour each**, named for it in plain words: `test_slow_ball_drops_into_the_cup`. The name may start with the public message, and then says what that message does (`test_set_value_announces_the_change`), not how. No requirement IDs in test names: they go once in the suite's `##` doc comment.
- **Arrange, act, assert.** Set up, do one thing, check its results, with a blank line between the three parts. Shared setup goes in `before_test()`; a fixture class used only by tests lives next to them.
- **Deterministic.** Step physics a known number of ticks, seed random generators, never wait on real time for a result. The one short wait allowed is proving that a synchronous sender did *not* emit a signal (`assert_signal(...).wait_until(50).is_not_emitted(...)`).
- **Floats with a tolerance** (`is_equal_approx`).
- **Clean up.** Nodes a test adds are freed by the framework (`auto_free()`); signals are watched (`monitor_signals()`) before the action that emits them.
- **Async with limits.** Awaited signals have a timeout.

## Three levels

QA-02 asks for three levels of tests:

- **Unit tests** check logic: the drag thresholds, the power curve, the camera framing.
- **Simulation tests** fire shots without a screen and check the outcome: the ball climbs a ramp, bounces off a bank wall, rolls across joins without a bump, drops into the cup.
- **Scene tests** drive a drag with simulated input and check the HUD and the shot states.

Each test suite names the requirement IDs it checks, such as BALL-05, in its `##` doc comment (CODE-05).

## Loops and controllers

- A `Loop` is tested in its own scene: instantiate it, give it the focus by hand (`loop.has_focus = true`, as the main loop would) and call `start()`. Assert how it ends through `ended` and its outcome.
- A `LoopController` is tested by pushing real input events through the viewport and asserting the requests it emits, with the focus and without it.
- The main loop is tested with small fake loops for the transitions, and `Game` with the real ones. No test lets the game reach `get_tree().quit()`, which would end the test run: disconnect it and assert `finished`.
- A scene built without its loop gets its input by hand: add a `DragInputRouter` and call `Draggable.connect_all_in(scene, router)`.
- A test of reduced motion puts a pretend device in place, `_device = PretendDevice.put_in_place(self)` in `before_test()`, and sets `_device.is_motion_reduced`. The real one is back by itself after each test.

## Layout

`tests/` mirrors `scenes/`, `utils/` and `lib/` (ARC-02), with one test file per script or scene under test: `scenes/core/world/ball/ball.gd` → `tests/scenes/core/world/ball/test_ball.gd`. A suite is never split over several files. Fixtures sit beside the test that uses them, named after it (`test_editable_config_fixture.gd`), without a `class_name`. Tests there check the one-way dependencies: `utils/` and `lib/` never use core, core never refers to `scenes/debug/`, and each group of core uses only the groups it may.

## The framework

gdUnit4 ([`addons/gdUnit4/`](../../../../addons/gdUnit4), MIT, pinned to a release that supports the engine's version, listed in `CREDITS.md`).

- A test file `extends GdUnitTestSuite`; test methods start with `test_`.
- Assertions are typed: `assert_int`, `assert_float(...).is_equal_approx()`, `assert_str`, `assert_array`, `assert_object`, `assert_signal` after `monitor_signals()`, `assert_error(...).is_push_error()`.
- Doubles: `mock()` and `spy()` of real classes, with `verify()` for outgoing commands.
- Nodes: `auto_free()`; scenes and input: `scene_runner()`.
- `tools/test.sh` runs every test headless, the same way locally and in CI.
