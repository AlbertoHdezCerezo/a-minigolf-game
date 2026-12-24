class_name UiBackdrop
extends BackBufferCopy
## The copy of the screen the materials of its panels read, as a glass does: one for all of
## them, and only around them, since a copy of the whole screen on every frame costs a phone
## too much. Put it before the panels in the tree. It follows them as they move, resize,
## come and go, and copies nothing while none shows. ARC-21, PLAT-06, PLAT-08.

## The panels whose material reads the screen. One that is freed is left out from then on.
@export var panels: Array[UiPanel] = []:
	set(value):
		_listen_to_panels(false)
		panels = value
		_listen_to_panels(true)
		if is_node_ready():
			_place()

## How far around a panel its material reads the screen: for a blur, how far it reaches.
@export_range(0.0, 512.0, 1.0, "suffix:px") var margin: float = 64.0:
	set(value):
		margin = value
		if is_node_ready():
			_place()


func _ready() -> void:
	copy_mode = COPY_MODE_RECT
	get_viewport().size_changed.connect(_place)
	_place()


## Covers every panel that shows, and its margin around it. The rect is given in the screen's own
## pixels, as the Compatibility renderer reads it.
func _place() -> void:
	var around := Rect2()
	for panel: UiPanel in panels:
		if not is_instance_valid(panel):
			continue
		var shown: Rect2 = panel.get_shown_rect()
		if shown.has_area():
			var needed: Rect2 = shown.grow(margin)
			around = needed if not around.has_area() else around.merge(needed)
	visible = around.has_area()
	if visible and is_inside_tree():
		rect = get_viewport_transform() * around


func _listen_to_panels(is_on: bool) -> void:
	for panel: UiPanel in panels:
		if not is_instance_valid(panel):
			continue
		if is_on and not panel.shown_rect_changed.is_connected(_place):
			panel.shown_rect_changed.connect(_place)
		elif not is_on and panel.shown_rect_changed.is_connected(_place):
			panel.shown_rect_changed.disconnect(_place)
