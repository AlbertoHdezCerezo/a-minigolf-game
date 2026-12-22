# Input and mobile

The reasoning and examples behind §11 of the checklist. Based on Godot's notifications page and the input-handling and mobile-development guidance of the community skills, applied to a game played with one finger.

## One input layer

Every gesture comes from one input layer that turns touch and mouse into the same events (ARC-11). It knows nothing about golf: the drags are the library `lib/drag_input/`, the tap detector is in `utils/`. Gameplay code listens to it, never to raw events:

- **`LoopController`** is where a loop's input comes in (ARC-17). It holds the loop's `DragInputRouter` and `TapDetector`, and turns what the player does into requests (`reset_requested`). The main loop turns it on only while its loop has the focus.
- **`DragInputRouter`** reads the touch events and says what the finger does: a press and drag, or a double press and drag (two presses close in time and place). It knows no draggable.
- **`TapDetector`** reports a tap with two or more fingers.
- **`Draggable`** is a node added to whatever can be dragged. It is given its router and connects itself, says which gesture it answers to and where it can be grabbed, and bids for the drags it accepts; `Draggable3D` can only be grabbed within a circle around a 3D node on screen, at least `InputConfig.min_touch_size` across.

```gdscript
class_name Draggable
extends Node
## Lets its owner be dragged. It connects to the router it is given, bids for the drags it
## accepts, and passes on the one it takes.

signal drag_started(drag: DragData)
signal drag_moved(drag: DragData)
signal drag_ended(drag: DragData)
signal drag_cancelled(drag: DragData)

var router: DragInputRouter
```

```gdscript
# Whoever wires a part of the game hands its router to the draggables under it:
Draggable.connect_all_in(_level, level_controller.drag_input_router)
```

What the layer must handle:
- **One path.** Godot turns the mouse into touch events, so the router only handles touch and the desktop runs the phone's code. A tap never arrives twice.
- **Fingers.** One finger drags; a tap with two fingers resets (FLOW-03) and one with three opens the config panel (DBG-01). An extra finger during a drag is handled on purpose, not by accident.
- **Lost fingers.** A finger lifted outside the window still ends its drag, so a long pull can be released there. Losing focus or going to the background mid-drag cancels it (`drag_cancelled`).
- **Degenerate drags.** Zero length, very short (inside the cancel distance), very long (past the max-power distance).
- **Which gesture wins.** On each press, the router offers the drag; the connected, enabled draggables that accept it bid, and the highest priority takes it.
- **Focus.** New input is read in a loop's controller or under it, never in the loop or the level, so it goes quiet when the loop loses the focus. The shot answers to a press on the ball, the camera to a double press anywhere, so the two never mix (SCN-04).
- **UI first.** The router listens to unhandled input, so on-screen controls such as the config panel take their events first.

## Handling events

- `_unhandled_input()` for gameplay, so UI (`Control` nodes) gets events first; `get_viewport().set_input_as_handled()` once an event is used.
- Don't poll input in `_process`; events arrive only when something happens.
- Named actions in the Input Map for anything keyed (desktop testing, accessibility), and named constants for gestures; no hard-coded keys or buttons.
- State decides what input means: while the ball rolls or a hole transitions, aim input is ignored. A state machine makes this explicit.
- A paused tree stops input to nodes whose `process_mode` doesn't allow it; nodes that must work while paused set `PROCESS_MODE_ALWAYS`.

## The app's life on a phone

```gdscript
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_cancel_drag()  # and, from later prototypes on, save progress
		NOTIFICATION_APPLICATION_RESUMED:
			_resume_safely()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		_:
			pass
```

- **Paused** (sent to background, call, lock): cancel a drag in progress and don't leave a shot half-applied. Prototype I has nothing to save; from later prototypes on, save now, because iOS allows only a few seconds.
- **Resumed:** the game comes back in a consistent state: a rolling ball keeps rolling or settles; a transition completes or restarts.
- **Focus in and out** (`NOTIFICATION_APPLICATION_FOCUS_IN`/`_OUT`): end any gesture in progress.
- **Android back** (`NOTIFICATION_WM_GO_BACK_REQUEST`): does what the GDD says, never quits by surprise. There's no window close request on phones.

## Screen

- Portrait only, set in the project settings.
- Touch targets and anything that matters stay inside `DisplayServer.get_display_safe_area()`; notches and rounded corners come from `DisplayServer.get_display_cutouts()`. A `MarginContainer` alone doesn't know about the safe area.
- Test at several aspect ratios: tall phones, small phones, tablets, and a desktop browser window.

## Feedback

- Haptics through `Input.vibrate_handheld(duration_ms)` (Android needs the VIBRATE permission; iOS 13+), behind the player's setting.
- Sound and motion on every interaction, as the GDD describes, through signals, so gameplay doesn't call audio directly.

## Exports

- Android release builds are signed with a keystore that never enters the repo; a build machine passes it through secrets; device builds are local for now (QA-05) (Godot reads `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`). New Play Store uploads are AAB. "Export With Debug" is off for release.
- iOS exports need macOS and Xcode.
- Web exports use the Compatibility renderer; threads need special server headers, so the game shouldn't rely on them.
- Permissions are declared in the export preset and asked for at runtime with `OS.request_permission()` only when needed.
