class_name OcclusionCutout
extends Node3D
## Keeps the target of its probe visible: while the probe says it is hidden from the camera, the
## surfaces over it open in a circle on the ground around it, with a ring at the edge and a
## glow just inside. Instance occlusion_cutout.tscn anywhere in the tree, give it an
## OcclusionProbe with what the player must always see as its target, and include
## occlusion_cutout.gdshaderinc in every surface that may stand in front. SCN-07, ARC-07.
##
## When its probe's answer changes, a tween grows or shrinks the circle, over the config's
## fade time and along its curve. Every frame it follows its target, tells the shaders what
## to cut and draws the ring. It needs a camera that looks down on the target: the circle is
## measured on the ground round it.
##
## One at a time: the cutout owns one set of global shader parameters (ARC-16). A second one
## in the tree is ignored, with a warning, unless the first is about to be freed: then it
## takes over. A hidden cutout closes at once, one switched off with [member is_enabled] closes
## with its fade, and one without a probe never opens.
##
## The size and look come from [member config] and can be edited live (DBG-01). Set the
## config before the node enters the tree.

# The one that owns the shaders' parameters now.
static var _active: OcclusionCutout = null

## The size and look of the circle. Without one, the defaults of OcclusionCutoutConfig.
@export var config: OcclusionCutoutConfig
## Tells this cutout when its target is hidden, where it is and how big it is.
@export var probe: OcclusionProbe

## Whether it may open. Switched off, it closes with its fade and stays closed, whatever its
## probe says.
var is_enabled: bool = true:
	set(value):
		if value == is_enabled:
			return
		is_enabled = value
		if _active == self:
			_resize_circle()

## What the shaders were last told to cut.
var parameters := OcclusionCutoutParameters.new()

# How far the circle is open: 0 closed, 1 at its full radius. Its tween moves it.
var _open: float = 0.0
var _tween: Tween = null
var _centre: Vector3 = Vector3.ZERO

@onready var _ring: OcclusionCutoutRing = %Ring


func _enter_tree() -> void:
	if is_instance_valid(_active):
		if not _active.is_queued_for_deletion():
			push_warning("Only one occlusion cutout at a time: %s is ignored." % get_path())
			return
		# It leaves at the end of this frame: it hands over now.
		_active._deactivate()
	_active = self
	if config == null:
		config = OcclusionCutoutConfig.new()
	config.changed.connect(_apply_look)
	_watch_probe()
	# The first time, the ring is not there yet: _ready applies the look.
	if is_node_ready():
		_apply_look()


func _ready() -> void:
	if probe == null:
		push_warning("%s has no probe: it never opens." % get_path())
	if _active == self:
		_apply_look()


func _exit_tree() -> void:
	if _active == self:
		_deactivate()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _active == self:
		_resize_circle()


func _process(_delta: float) -> void:
	if _active != self:
		return
	_follow_target()
	_cut_surfaces()
	_draw_ring()


## Closes the circle at once and has the probe look again: for a target that was put somewhere
## else, which the open circle would follow there.
func start_again() -> void:
	if _tween:
		_tween.kill()
	_open = 0.0
	if is_instance_valid(probe):
		probe.forget()


# Listens to the probe, and opens at once if it already says the target is hidden.
func _watch_probe() -> void:
	if not is_instance_valid(probe):
		return
	probe.hidden_changed.connect(_on_probe_hidden_changed)
	probe.tree_exiting.connect(_on_probe_tree_exiting)
	_resize_circle()


func _on_probe_hidden_changed(_is_hidden: bool) -> void:
	_resize_circle()


func _on_probe_tree_exiting() -> void:
	_animate_circle(0.0)


# Opens the circle while the target is hidden, and closes it when it is back in view or the
# cutout is switched off.
func _resize_circle() -> void:
	var is_hidden: bool = is_instance_valid(probe) and probe.is_hidden
	var is_open: bool = is_enabled and is_hidden and is_visible_in_tree()
	_animate_circle(1.0 if is_open else 0.0)


# Moves the circle to [param open], from closed (0) to its full radius (1), over the config's
# fade time and along its curve. A hidden cutout jumps there. A circle that turns round half
# way takes only the time of the way left.
func _animate_circle(open: float) -> void:
	if _tween:
		_tween.kill()
	var time: float = config.fade_time * absf(open - _open)
	if time <= 0.0 or not is_visible_in_tree():
		_open = open
		return
	_tween = create_tween().set_trans(config.fade_transition).set_ease(config.fade_ease)
	_tween.tween_property(self, ^"_open", open, time)


# Keeps the circle where the target is drawn. Without its probe the circle is closing: it stays
# where it was.
func _follow_target() -> void:
	if is_instance_valid(probe) and probe.is_inside_tree():
		_centre = probe.get_drawn_centre()


# Tells the shaders to cut what is over the target, inside the circle.
func _cut_surfaces() -> void:
	var radius: float = _radius()
	# A closed circle cuts nothing wherever it is: nothing to tell while it stays closed.
	if radius == 0.0 and parameters.radius == 0.0:
		return
	parameters.position = _centre
	parameters.radius = radius
	# Without its probe the circle is closing: it keeps the height it had.
	if is_instance_valid(probe):
		parameters.min_height = _centre.y + probe.get_target_radius()
	parameters.write()


func _draw_ring() -> void:
	_ring.show_at(_centre, _radius())


func _radius() -> float:
	return config.radius * _open


func _apply_look() -> void:
	parameters.shade = Color(config.shade_color, config.shade_opacity)
	_ring.apply(config)


# Closes the circle and gives up the shaders' parameters.
func _deactivate() -> void:
	config.changed.disconnect(_apply_look)
	if is_instance_valid(probe):
		probe.hidden_changed.disconnect(_on_probe_hidden_changed)
		probe.tree_exiting.disconnect(_on_probe_tree_exiting)
	if _tween:
		_tween.kill()
	_open = 0.0
	parameters.clear()
	_draw_ring()
	_active = null
