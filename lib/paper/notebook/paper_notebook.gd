class_name PaperNotebook
extends Node3D
## A hardcover notebook on a PaperStage: its cover turns over the wire, a page lies under it with
## room for more and sometimes a blank leaf over it that turns too, a pen lies loose in the wire,
## and it leans towards a finger. Its origin is the middle of its wire. Whoever holds it says where
## it goes and when its cover turns. FRONT-02, FRONT-06.

const LOOK: PaperLookConfig = preload("res://lib/paper/paper_look.tres")
const CONFIG: NotebookConfig = preload("res://lib/paper/notebook/notebook.tres")
## The page lies this much over the block under it, and the label over the cover.
const _PAGE_GAP: float = 0.6
const _LABEL_GAP: float = 0.4
## How far behind the page's back the turned cover lies.
const _BEHIND_GAP: float = 6.0
## How thick the loose leaf is, and how far in front of the turned cover it goes behind.
const _LEAF_THICKNESS: float = 0.4
const _LEAF_GAP: float = 3.0
## From how far turned the cover, or the leaf, shows what is on the page.
const _PEEP: float = 0.004
## Where the corner of the page starts to rise.
const _PAGE_CURL := Vector3(0.42, 0.58, 0.84)

@export var data: NotebookData
## What is printed on its page and on its label.
@export var page_print: PaperPrint
@export var label_print: PaperPrint
## How far in front of the screen it lies: a notebook that covers another lies further out. It
## looks as large as it was designed all the same.
@export var layer: float = 0.0

## How far down the screen its top is, in design pixels.
var height := ParameterSequence.new(0.0)
## How far its cover has turned: 0 closed, 1 behind the pages.
var cover := ParameterSequence.new(0.0)
## How far the blank leaf over the page has turned: 0 it covers the page, 1 it is gone.
var leaf := ParameterSequence.new(1.0)
## How much further down it still is, before it first comes in.
var drop := Spring.new(0.0, CONFIG.lean_rate)
## Whether it lies and leans as an open one.
var is_open: bool = false:
	set(value):
		is_open = value
		_apply_lean()

## Whether it slides into view, and is heard to.
var is_coming_in: bool = false
## Where the finger is that it leans to: -1 to 1 across it, and up the screen.
var _finger := Vector2.ZERO
var _has_finger: bool = false
var _lean_x := Spring.new(0.0, CONFIG.lean_rate, CONFIG.lean_damping)
var _lean_y := Spring.new(0.0, CONFIG.lean_rate, CONFIG.lean_damping)
var _twist := Spring.new(0.0, CONFIG.lean_rate, CONFIG.lean_damping)
var _rise := Spring.new(0.0, CONFIG.lean_rate, CONFIG.lean_damping)
var _swing: Spring
var _shown_turn: float = -1.0
var _shown_leaf_turn: float = -1.0
## Whether its cover lies closed, with nothing under it drawn.
var _is_shut: bool = false

## What lies on the page.
@onready var content: Node3D = %Content
## What a finger takes it by.
@onready var drag: NotebookDrag = %NotebookDrag
@onready var _back: Node3D = %Back
@onready var _page: PaperSheet = %Page
@onready var _leaf_sheet: PaperSheet = %Leaf
@onready var _cover_sheet: PaperSheet = %Cover
@onready var _label: PaperSheet = %Label
@onready var _label_shadow: PaperShadow = %LabelShadow
@onready var _corner_shadow: PaperShadow = %CornerShadow
@onready var _pen: NotebookPen = %Pen
@onready var _wire: MeshInstance3D = %Wire


## Its parts take their shape before they are ready, which is before this is.
func _enter_tree() -> void:
	if is_node_ready():
		return
	if data == null:
		push_error("%s needs its data." % get_path())
		data = NotebookData.new()
	_shape_boards()
	_shape_pages()
	_shape_label()
	(%Pen as NotebookPen).config = CONFIG
	(%Pen as NotebookPen).data = data.pen if data.pen else PenData.new()
	_swing = Spring.new(data.closed_turn, CONFIG.swing_rate)


func _ready() -> void:
	_wire.position.z = -CONFIG.wire_radius * 0.69
	_wire.mesh = CONFIG.get_wire()
	for piece: MeshInstance3D in [_wire, _pen]:
		# Each its own copy, for its own place in the order of the stage.
		piece.material_override = piece.material_override.duplicate()
		(piece.material_override as ShaderMaterial).set_shader_parameter(
			&"lit_tint", Vector3(LOOK.lit_tint.r, LOOK.lit_tint.g, LOOK.lit_tint.b)
		)
		(piece.material_override as ShaderMaterial).set_shader_parameter(
			&"shade_tint", Vector3(LOOK.shade_tint.r, LOOK.shade_tint.g, LOOK.shade_tint.b)
		)
	_set_up_shaders()
	_cover_prints()
	_show_turn()


## Leans towards a finger at [param finger], -1 to 1 across the notebook and up the screen.
func lean_towards(finger: Vector2) -> void:
	_finger = finger.clamp(-Vector2.ONE, Vector2.ONE)
	_has_finger = true
	_apply_lean()


## Lies as it does without a finger.
func stand_back() -> void:
	_finger = Vector2.ZERO
	_has_finger = false
	_apply_lean()


## Returns how far it leans, in degrees: up and down, and sideways.
func get_lean() -> Vector2:
	return Vector2(_lean_x.value, _lean_y.value)


## Returns how far it is on its way to lean.
func get_lean_target() -> Vector2:
	return Vector2(_lean_x.target, _lean_y.target)


## Lies at once as straight as it does now that it is open, or closed.
func settle() -> void:
	_swing.animate_value(_turn_at_rest())


## Goes at once to where it was going.
func arrive() -> void:
	height.animate_value(height.target)
	cover.animate_value(cover.target)
	leaf.animate_value(leaf.target)
	settle()
	_cover_prints()
	_show_turn()


## Whether [param screen_position] is on it.
func has_point(screen_position: Vector2) -> bool:
	var point: Vector2 = PaperStage.point_on(self, screen_position)
	return (
		absf(point.x) < CONFIG.size.x / 2.0
		and point.y < CONFIG.grab_above
		and point.y > -CONFIG.size.y
	)


## Moves it by [param delta] seconds.
func step(delta: float) -> void:
	height.step(delta)
	drop.step(delta)
	var speed: float = height.velocity + drop.velocity
	cover.step(delta)
	leaf.step(delta)
	_lean_x.step(delta)
	_lean_y.step(delta)
	_twist.step(delta)
	_rise.step(delta)
	_swing.target = (
		_turn_at_rest()
		+ clampf(speed * CONFIG.swing_per_speed, -CONFIG.swing_most, CONFIG.swing_most)
	)
	_swing.step(delta)
	var lean := Vector2(_lean_x.value, _lean_y.value)
	_pen.follow(delta, _swing.value + _twist.value, lean, _swing.velocity, speed)
	_cover_prints()
	_show_turn()


## Puts it on [param stage], whose screen is [param screen] design pixels. Heights count from the
## top of a screen as high as [param designed_height], and keep their distance to the foot.
func place_on(stage: PaperStage, screen: Vector2, designed_height: float) -> void:
	var at := Vector2(
		data.shift, designed_height - height.value - drop.value - screen.y / 2.0 + _rise.value
	)
	var nearer: float = layer / stage.camera_distance
	var lean := Vector3(_lean_x.value, _lean_y.value, _swing.value + _twist.value)
	# It leans about its middle when it is open, and about its wire when it is closed.
	var forward: float = cover.value * CONFIG.size.y / 2.0 * sin(deg_to_rad(lean.x))
	var shown: Vector2 = at.lerp(stage.eye, nearer)
	position = Vector3(shown.x, shown.y, layer + forward)
	basis = (
		Basis
		. from_euler(
			Vector3(deg_to_rad(lean.x), deg_to_rad(lean.y), deg_to_rad(lean.z)), EULER_ORDER_XYZ
		)
		. scaled(Vector3.ONE * (1.0 - nearer))
	)
	# The back lies deep, yet seen from here its top and its left edge are the cover's. Its right
	# edge and its foot show how thick the notebook is.
	var middle := at + Vector2(CONFIG.back_shown.x, -CONFIG.size.y - CONFIG.back_shown.y) / 2.0
	var deeper: float = CONFIG.pages_thickness / stage.camera_distance
	var seen: Vector2 = middle + (middle - stage.eye) * deeper - at
	_back.position = Vector3(seen.x, seen.y, 0.0)


func _apply_lean() -> void:
	var most: Vector2 = CONFIG.open_lean if is_open else CONFIG.closed_lean
	_lean_y.target = -_finger.x * most.y
	if is_open:
		_lean_x.target = _finger.y * most.x
	else:
		_lean_x.target = most.x if _has_finger else 0.0
	_twist.target = 0.0 if is_open else -_finger.x * CONFIG.closed_twist
	_rise.target = CONFIG.closed_rise if _has_finger and not is_open else 0.0


func _turn_at_rest() -> float:
	return data.open_turn if is_open else data.closed_turn


## Frees the pictures of what is printed under the cover while it lies closed. They are drawn again
## as soon as a turn is planned, before the cover lifts.
func _cover_prints() -> void:
	var is_shut: bool = cover.value <= 0.0 and not cover.is_moving()
	if is_shut == _is_shut:
		return
	_is_shut = is_shut
	for printed: PaperPrint in find_children("*", "PaperPrint", true, false):
		if printed != label_print:
			printed.is_covered = is_shut


## Shows how far the cover and the leaf have turned, when it changed.
func _show_turn() -> void:
	var turn: float = cover.value
	if turn == _shown_turn and leaf.value == _shown_leaf_turn:
		return
	_shown_turn = turn
	_shown_leaf_turn = leaf.value
	_leaf_sheet.visible = leaf.value < 1.0
	_leaf_sheet.set_parameter(&"turned", leaf.value)
	for sheet: PaperSheet in [_cover_sheet, _label, _page]:
		sheet.set_parameter(&"turned", turn)
	_label_shadow.set_parameter(&"turned", turn)
	var curled: float = smoothstep(0.0, 1.0, turn * 2.0 - 1.0)
	_page.curl.height = CONFIG.page_curl * data.page_curl_share * curled
	_page.set_parameter(&"curl", _page.curl.to_vector())
	_corner_shadow.visible = turn > 0.5
	content.visible = turn > _PEEP and leaf.value > _PEEP


func _shape_boards() -> void:
	var cover_sheet: PaperSheet = %Cover
	var board: PaperSheet = %BackBoard
	# The back lies deep, so it is made larger to look as large as it should.
	var larger: float = 1.0 + CONFIG.pages_thickness / _camera_distance()
	cover_sheet.size = CONFIG.size
	board.size = (CONFIG.size + CONFIG.back_shown) * larger
	board.position.z = -CONFIG.pages_thickness - CONFIG.board_thickness
	for sheet: PaperSheet in [cover_sheet, board]:
		sheet.corner_radius = CONFIG.corner_radius
		sheet.thickness = CONFIG.board_thickness
		sheet.side_color = data.edge_color
		sheet.grain = CONFIG.board_grain


func _shape_pages() -> void:
	var block: PaperSheet = %Block
	var page: PaperSheet = %Page
	var under: PaperSheet = %UnderCorner
	var size := CONFIG.size - Vector2(2.0 * CONFIG.rim, CONFIG.rim + CONFIG.top_rim)
	var middle: float = (CONFIG.rim - CONFIG.top_rim - CONFIG.size.y) / 2.0
	block.size = size
	block.position = Vector3(0.0, middle, -CONFIG.pages_thickness)
	block.thickness = CONFIG.pages_thickness
	block.color = CONFIG.pages_color
	block.side_color = CONFIG.pages_side_color
	page.size = size
	page.position = Vector3(0.0, middle, _PAGE_GAP)
	page.color = CONFIG.page_color
	page.grain = CONFIG.page_grain
	page.printed = page_print
	page.curl = PaperCurl.new()
	page.curl.direction = Vector2(_PAGE_CURL.x, _PAGE_CURL.y)
	page.curl.start = lerpf(1.0, _PAGE_CURL.z, data.page_curl_share)
	var loose: PaperSheet = %Leaf
	loose.size = size
	loose.thickness = _LEAF_THICKNESS
	loose.side_color = CONFIG.pages_side_color
	loose.grain = CONFIG.page_grain
	# What throws the shadow under the page's lifted corner. It is not drawn itself.
	under.size = size - Vector2(8.0, 12.0)
	under.position = Vector3(0.0, middle + 3.0, _PAGE_GAP + 0.1)


func _shape_label() -> void:
	var label: PaperSheet = %Label
	label.size = data.label_size
	label.printed = label_print
	label.thickness = LOOK.sticker_thickness
	label.cut = LOOK.sticker_cut
	label.side_color = LOOK.sticker_side_color
	label.crease = LOOK.crease
	label.bend_shading = LOOK.bend_shading
	label.sheen = LOOK.sheen
	label.curl = PaperCurl.of_corner(
		data.label_size,
		data.label_corner,
		LOOK.sticker_reach * data.label_reach_share,
		LOOK.sticker_curl * data.label_height_share
	)
	(%LabelShadow as PaperShadow).lift = LOOK.sticker_thickness


## Gives the shaders what only a notebook has.
func _set_up_shaders() -> void:
	for sheet: PaperSheet in [_cover_sheet, %BackBoard as PaperSheet]:
		sheet.set_parameter(&"light_tone", _tone(data.light_tone))
		sheet.set_parameter(&"middle_tone", _tone(data.middle_tone))
		sheet.set_parameter(&"deep_tone", _tone(data.deep_tone))
	(%Block as PaperSheet).set_parameter(&"leaf", CONFIG.leaf)
	_cover_sheet.set_parameter(&"back_color", CONFIG.inside_color)
	_cover_sheet.set_parameter(&"cover_place", Vector3(0.0, -CONFIG.size.y / 2.0, 0.0))
	var step_between: float = CONFIG.get_ring_step()
	_cover_sheet.set_parameter(
		&"holes", Vector4(CONFIG.ring_inset, step_between, CONFIG.hole_depth, 0.35)
	)
	var page_holes := Vector4(
		CONFIG.ring_inset - CONFIG.rim, step_between, CONFIG.hole_depth - CONFIG.top_rim, 0.35
	)
	_page.set_parameter(&"holes", page_holes)
	_page.set_parameter(&"page_tint", _tone(CONFIG.page_tint))
	_page.set_parameter(&"cover_length", CONFIG.size.y)
	var corner := Vector2(-CONFIG.size.x / 2.0, 0.0)
	var middle: Vector2 = corner + (data.label_place + data.label_size / 2.0) * Vector2(1.0, -1.0)
	var on_cover := Vector3(middle.x, middle.y, CONFIG.board_thickness + _LABEL_GAP)
	var behind: float = -CONFIG.pages_thickness - CONFIG.board_thickness - _BEHIND_GAP
	var turning: Dictionary[StringName, float] = {
		&"cover_length": CONFIG.size.y,
		&"turn_bend": CONFIG.turn_bend,
		&"closed_height": CONFIG.cover_height,
		&"behind_height": behind,
	}
	for parameter: StringName in turning:
		_cover_sheet.set_parameter(parameter, turning[parameter])
		_label.set_parameter(parameter, turning[parameter])
		_label_shadow.set_parameter(parameter, turning[parameter])
	# As the page it covers: the same place, the same holes, and the same tint away from the light.
	_leaf_sheet.set_parameter(&"holes", page_holes)
	_leaf_sheet.set_parameter(&"cover_place", Vector3(0.0, _page.position.y, 0.0))
	_leaf_sheet.set_parameter(&"back_color", CONFIG.page_color)
	_leaf_sheet.set_parameter(&"light_tone", _tone(CONFIG.page_color))
	var deep: Color = CONFIG.page_color * CONFIG.page_tint
	_leaf_sheet.set_parameter(&"middle_tone", _tone(CONFIG.page_color.lerp(deep, 0.5)))
	_leaf_sheet.set_parameter(&"deep_tone", _tone(deep))
	for parameter: StringName in turning:
		_leaf_sheet.set_parameter(parameter, turning[parameter])
	_leaf_sheet.set_parameter(&"behind_height", behind + _LEAF_GAP)
	var angle := Vector2.from_angle(deg_to_rad(data.label_turn))
	_label.set_parameter(&"cover_place", on_cover)
	_label.set_parameter(&"cover_angle", angle)
	_label_shadow.set_parameter(&"cover_place", on_cover)
	_label_shadow.set_parameter(&"cover_angle", angle)


func _camera_distance() -> float:
	var stage := get_viewport() as PaperStage
	return stage.camera_distance if stage else PaperStage.USUAL_DISTANCE


## A shader's plain numbers, as they were picked.
func _tone(tone: Color) -> Vector3:
	return Vector3(tone.r, tone.g, tone.b)
