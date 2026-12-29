class_name NotebookConfig
extends EditableConfig
## How every notebook is made and how it moves: its boards, pages and wire, how it leans to a
## finger, how it swings as it is pulled, and how the pen in its wire follows. Lengths are design
## pixels, angles degrees, times seconds. FRONT-02, FRONT-06, CODE-04.

@export_group("Boards")
## As high for its width as a sheet of A5 or A6.
@export var size: Vector2 = Vector2(374.0, 530.0)
@export_range(0.0, 40.0, 0.5) var corner_radius: float = 10.0
@export_range(0.0, 20.0, 0.5) var board_thickness: float = 5.0
## How much of the back shows at the right and at the foot.
@export var back_shown: Vector2 = Vector2(4.0, 8.0)
@export_range(0.0, 1.0, 0.01) var board_grain: float = 0.1
## The inside of the cover.
@export var inside_color: Color = Color("efe9db")
## How much the cover bends as it turns.
@export_range(0.0, 1.0, 0.01) var turn_bend: float = 0.42
## How high the cover lies on the page.
@export_range(0.0, 5.0, 0.1) var cover_height: float = 0.8

@export_group("Pages")
@export_range(1.0, 60.0, 0.5) var pages_thickness: float = 26.0
## How thick each sheet in the block looks.
@export_range(0.5, 20.0, 0.5) var leaf: float = 5.0
## How much of the board shows round the page, and over it.
@export_range(0.0, 20.0, 0.5) var rim: float = 5.0
@export_range(0.0, 20.0, 0.5) var top_rim: float = 3.0
@export var pages_color: Color = Color("f1ecdf")
@export var pages_side_color: Color = Color("f3eee2")
@export var page_color: Color = Color("fbfaf6")
## The tint of the page's corner away from the light, and how much of the grain the page has.
@export var page_tint: Color = Color("f8f3ee")
@export_range(0.0, 1.0, 0.01) var page_grain: float = 0.18
## How high the corner of the open page stands.
@export_range(0.0, 60.0, 0.5) var page_curl: float = 20.0

@export_group("Wire")
@export_range(1, 40) var rings: int = 13
## How far from the side the first and the last ring are.
@export_range(0.0, 100.0, 0.5) var ring_inset: float = 22.0
## How far apart the two loops of a ring are.
@export_range(0.0, 20.0, 0.5) var ring_gap: float = 6.0
@export_range(1.0, 60.0, 0.5) var wire_radius: float = 25.0
@export_range(0.1, 5.0, 0.1) var wire_thickness: float = 1.7
@export var wire_color: Color = Color("f3eff0")
## How far down the cover the holes are.
@export_range(0.0, 60.0, 0.5) var hole_depth: float = 18.0

@export_group("Lean")
@export_range(0.1, 30.0, 0.1) var lean_rate: float = 5.5
@export_range(0.1, 1.0, 0.01) var lean_damping: float = 0.95
## How far an open notebook leans with the finger at its edge: up and down, and sideways.
@export var open_lean: Vector2 = Vector2(1.8, 3.5)
## How far a closed one does, how much it twists, and how far it rises.
@export var closed_lean: Vector2 = Vector2(2.0, 4.5)
@export_range(0.0, 10.0, 0.1) var closed_twist: float = 0.9
@export_range(0.0, 60.0, 0.5) var closed_rise: float = 9.0

@export_group("Swing")
@export_range(0.1, 30.0, 0.1) var swing_rate: float = 4.5
## How far it swings for its speed, and at most.
@export_range(0.0, 0.05, 0.0001) var swing_per_speed: float = 0.0018
@export_range(0.0, 20.0, 0.1) var swing_most: float = 2.2

@export_group("Pen")
## Where the pen lies in the wire, up and out of the page.
@export var pen_place: Vector2 = Vector2(12.5, -9.0)
@export_range(0.1, 30.0, 0.1) var pen_rate: float = 7.0
@export_range(0.05, 1.0, 0.01) var pen_damping: float = 0.32
## How far it slides for each degree the notebook turns or leans sideways, and at most.
@export_range(0.0, 10.0, 0.1) var pen_slide: float = 2.4
@export_range(0.0, 10.0, 0.1) var pen_slide_by_lean: float = 0.7
@export_range(0.0, 60.0, 0.5) var pen_slide_most: float = 15.0
## How far it dips for each degree of lean and for the speed of the swing, and at most.
@export_range(0.0, 2.0, 0.01) var pen_dip: float = 0.28
@export_range(0.0, 1.0, 0.01) var pen_dip_by_swing: float = 0.05
@export_range(0.0, 10.0, 0.1) var pen_dip_most: float = 2.2
## How far it rolls for each degree of lean, each pixel it slides and the speed it is pulled at.
@export_range(0.0, 30.0, 0.5) var pen_roll: float = 9.0
@export_range(0.0, 10.0, 0.1) var pen_roll_by_slide: float = 3.0
@export_range(0.0, 1.0, 0.01) var pen_roll_by_speed: float = 0.03
@export_group("Finger")
## How far above its wire a finger still takes it.
@export_range(0.0, 60.0, 0.5) var grab_above: float = 12.0

var _wire: ArrayMesh


## Returns how far apart its rings are.
func get_ring_step() -> float:
	return (size.x - 2.0 * ring_inset) / maxi(rings - 1, 1)


## Returns its wire. It is made once: every notebook has the same.
func get_wire() -> ArrayMesh:
	if _wire == null:
		var places := PackedFloat32Array()
		for ring: int in rings:
			places.append(ring * get_ring_step() + ring_inset - size.x / 2.0)
		_wire = NotebookMesher.wire(places, ring_gap, wire_radius, wire_thickness, wire_color)
	return _wire
