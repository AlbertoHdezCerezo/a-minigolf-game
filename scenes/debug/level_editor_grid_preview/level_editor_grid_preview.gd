extends Node3D
## The level editor's grid over a biome and two blocks, to look at and to try: the cell
## under the mouse is highlighted, up and down change the layer, and accept shows or hides
## the grid. Debug only. EDIT-02, EDIT-04.

const TILE_LIBRARY: CourseTileLibrary = preload(
	"res://resources/core/tile_libraries/course_tiles.tres"
)
const LAYER_UP_ACTION: StringName = &"ui_up"
const LAYER_DOWN_ACTION: StringName = &"ui_down"
const GRID_ACTION: StringName = &"ui_accept"

@onready var _grid: LevelEditorGrid = %Grid
@onready var _camera: Camera3D = %Camera


func _ready() -> void:
	_grid.grid = TILE_LIBRARY.grid


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT and is_node_ready():
		_grid.clear_highlight()


# A debug scene has no loop, so it reads the mouse and the keys itself.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		_grid.highlight(_grid.cell_at_screen(_camera, motion.position))
	elif event.is_action_pressed(LAYER_UP_ACTION):
		_grid.layer += 1
	elif event.is_action_pressed(LAYER_DOWN_ACTION):
		_grid.layer = maxi(_grid.layer - 1, 0)
	elif event.is_action_pressed(GRID_ACTION):
		_grid.visible = not _grid.visible
