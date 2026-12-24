class_name UiFinger
extends Node
## Follows one finger from the moment it presses the control it is a child of until it
## lifts, wherever it goes meanwhile. The controls of the library make their own, so a
## control answers to a press with nothing to wire. A press it takes stops there: what is
## behind the UI never gets it; turned off, it lets the press go on to what is behind.
## It is the one place the library reads touches, and the one node that reaches up its
## tree: the scrolling boxes above it are told of the press, and may take the finger from
## it to scroll, so nothing has to be wired. A press ends without a lift when its finger
## presses again (its lift was lost outside the page), the app loses the focus or pauses,
## or its control is hidden. Reads touch only: the mouse arrives as touch ("emulate touch
## from mouse"). ARC-21, ARC-11.

## The finger went down on the control, at [param at] on the screen.
signal went_down(at: Vector2)
## The finger moved to [param at].
signal moved(at: Vector2)
## The finger lifted at [param at].
signal lifted(at: Vector2)
## The press stopped before the finger lifted: the system took the touch, a scrolling box
## took the finger, or this was turned off.
signal called_off

## No finger.
const NONE: int = -1
## The group of every UiFinger, so the presses under a part of a UI can be called off.
const GROUP: StringName = &"ui_fingers"

## Whether it takes presses. Turned off, it calls off the press under way.
var enabled: bool = true:
	set(value):
		enabled = value
		if not enabled:
			call_off()
## Whether it keeps its finger when a scrolling box above it would scroll, as a slider
## does.
var keeps_finger: bool = false

## The finger it follows, or NONE.
var _finger: int = NONE
var _start: Vector2 = Vector2.ZERO


func _ready() -> void:
	set_process_input(false)
	add_to_group(GROUP)
	var control: Control = get_parent()
	control.gui_input.connect(_on_control_gui_input)
	control.visibility_changed.connect(_on_control_visibility_changed)


func _exit_tree() -> void:
	call_off()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			call_off()
		_:
			pass


## Calls off every press under way on what is under [param root], for whoever turns a
## part of a UI off.
static func call_off_all_in(root: Node) -> void:
	for node: Node in root.get_tree().get_nodes_in_group(GROUP):
		if root.is_ancestor_of(node):
			(node as UiFinger).call_off()


func _input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var motion: InputEventScreenDrag = event as InputEventScreenDrag
	if motion != null and motion.index == _finger:
		moved.emit(motion.position)
	elif touch != null and touch.index == _finger and touch.pressed:
		# Pressed again without its lift, lost outside the page: the press is over, and
		# this one is taken afresh by whatever is under it.
		call_off()
	elif touch != null and touch.index == _finger:
		if touch.canceled:
			call_off()
		else:
			_let_go()
			lifted.emit(touch.position)


## Whether a finger is down on its control.
func is_down() -> bool:
	return _finger != NONE


## Returns the finger it follows, or NONE.
func get_finger() -> int:
	return _finger


## Returns where its finger went down, on the screen.
func get_start() -> Vector2:
	return _start


## Follows [param finger], already down at [param at], as if it had pressed its control:
## how a scrolling box takes a finger from what is inside it.
func follow(finger: int, at: Vector2) -> void:
	if not enabled or is_down():
		return
	_finger = finger
	_start = at
	set_process_input(true)
	went_down.emit(at)


## Stops following its finger, and says the press was called off.
func call_off() -> void:
	if not is_down():
		return
	_let_go()
	called_off.emit()


func _let_go() -> void:
	_finger = NONE
	set_process_input(false)


func _on_control_gui_input(event: InputEvent) -> void:
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null or not touch.pressed or not enabled:
		return
	var control: Control = get_parent()
	# A second finger on it stops here too, though it is not followed.
	control.accept_event()
	if is_down():
		return
	var at: Vector2 = control.get_global_transform_with_canvas() * touch.position
	follow(touch.index, at)
	if not is_down():
		return
	# The boxes it scrolls with hear of the press, nearest first. What is laid out apart
	# from them, as a menu, does not scroll with them.
	var holder: Node = control
	while holder != null and is_down():
		if holder is Control and (holder as Control).top_level:
			break
		holder = holder.get_parent()
		if holder is UiScrollArea:
			(holder as UiScrollArea).watch(self)


func _on_control_visibility_changed() -> void:
	if not (get_parent() as Control).is_visible_in_tree():
		call_off()
