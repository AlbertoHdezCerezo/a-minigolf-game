# Input and mobile

The reasoning and examples behind §11 of the checklist. Based on Godot's notifications page and the input-handling and mobile-development guidance of the community skills, applied to a one-finger game.

## One input layer

Every gesture (aim, camera drag, restart swipe, course swipe) comes from one input layer that turns touch and mouse into the same events. Gameplay code listens to it, never to raw events:

```gdscript
class_name GestureInput
extends Node
## Turns one finger (or the mouse) into the game's gestures.

signal drag_started(at: Vector2)
signal dragged(at: Vector2, delta: Vector2)
signal drag_ended(at: Vector2)

var _finger: int = -1


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_drag(event as InputEventScreenDrag)
```

What the layer must handle:
- **One finger only.** The first finger down owns the gesture (`index`); other fingers are ignored until it lifts.
- **Mouse and touch together.** Godot can emulate mouse from touch and touch from mouse (Project Settings → Input Devices → Pointing). Pick one path, so a tap never arrives twice.
- **Lost fingers.** A finger lifted outside the window, or the app losing focus mid-drag, ends the gesture cleanly.
- **Degenerate drags.** Zero length, very short (below the minimum), very long (clamped at the maximum).
- **Which gesture wins.** When aim, camera and swipe could all start from one touch, one place decides, by where the touch starts and how it moves, and the rule is written down.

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
			_save_progress()
		NOTIFICATION_APPLICATION_RESUMED:
			_resume_safely()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		_:
			pass
```

- **Paused** (sent to background, call, lock): save now; iOS allows only a few seconds. Don't leave a shot half-applied.
- **Resumed:** the game comes back in a consistent state: a rolling ball keeps rolling or settles; a transition completes or restarts.
- **Focus in and out** (`NOTIFICATION_APPLICATION_FOCUS_IN`/`_OUT`): end any gesture in progress.
- **Android back** (`NOTIFICATION_WM_GO_BACK_REQUEST`): does what the GDD says (back to course select), never quits by surprise. There's no window close request on phones.

## Screen

- Portrait only, set in the project settings.
- Touch targets and anything that matters stay inside `DisplayServer.get_display_safe_area()`; notches and rounded corners come from `DisplayServer.get_display_cutouts()`. A `MarginContainer` alone doesn't know about the safe area.
- Test at several aspect ratios: tall phones, small phones, tablets, and a desktop browser window.

## Feedback

- Haptics through `Input.vibrate_handheld(duration_ms)` (Android needs the VIBRATE permission; iOS 13+), behind the player's setting.
- Sound and motion on every interaction, as the GDD describes, through the event bus so gameplay doesn't call audio directly.

## Exports

- Android release builds are signed with a keystore that never enters the repo; CI passes it through secrets (Godot reads `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `_USER` and `_PASSWORD`). New Play Store uploads are AAB. "Export With Debug" is off for release.
- iOS exports need macOS and Xcode.
- Web exports use the Compatibility renderer; threads need special server headers, so the game shouldn't rely on them.
- Permissions are declared in the export preset and asked for at runtime with `OS.request_permission()` only when needed.
