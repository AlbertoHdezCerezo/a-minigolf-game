extends RefCounted
## The Tower Stair's fairway as the reference draws it (ART-02, layout F4): the centreline's
## corners in metres, so the course tests can find points along the fairway. Test data only.

## The corners of the centreline, from the tee end to the kicker's lip.
const CORNERS: Array[Vector3] = [
	Vector3(0.0, 0.0, -0.98),
	Vector3(-1.022, 0.0, -0.98),
	Vector3(-1.022, 0.0, 0.0),
	Vector3(0.0, 0.0, 0.0),
	Vector3(0.0, 0.0, -0.63),
	Vector3(-0.4494, 0.0, -0.63),
]
## Where along the centreline the walls end and the kicker starts.
const KICKER_START: float = 3.8514
## Half the fairway between the walls.
const HALF_PLAY: float = 0.119
## Half a corner's square, walls included.
const CORNER_HALF_SIZE: float = 0.1414


## Whether `distance` falls inside a corner's square, where one side opens onto the stretch
## the fairway comes from or goes to.
static func is_at_corner(distance: float) -> bool:
	var start: float = 0.0
	for index: int in range(1, CORNERS.size() - 1):
		start += CORNERS[index].distance_to(CORNERS[index - 1])
		if absf(distance - start) < CORNER_HALF_SIZE:
			return true
	return false


## The length of the centreline.
static func length() -> float:
	var total: float = 0.0
	for index: int in range(1, CORNERS.size()):
		total += CORNERS[index].distance_to(CORNERS[index - 1])
	return total


## The point `distance` along the centreline and `lateral` to its side, at height 0.
static func point(distance: float, lateral: float = 0.0) -> Vector3:
	var start: float = 0.0
	for index: int in range(1, CORNERS.size()):
		var leg: float = CORNERS[index].distance_to(CORNERS[index - 1])
		if distance <= start + leg or index == CORNERS.size() - 1:
			var along: Vector3 = direction(distance)
			return CORNERS[index - 1] + along * (distance - start) + side(distance) * lateral
		start += leg
	return CORNERS[-1]


## The way the fairway runs at `distance` along the centreline.
static func direction(distance: float) -> Vector3:
	var start: float = 0.0
	for index: int in range(1, CORNERS.size()):
		var leg: float = CORNERS[index].distance_to(CORNERS[index - 1])
		if distance <= start + leg or index == CORNERS.size() - 1:
			return (CORNERS[index] - CORNERS[index - 1]).normalized()
		start += leg
	return Vector3.ZERO


## The fairway's sideways direction at `distance` along the centreline.
static func side(distance: float) -> Vector3:
	return direction(distance).cross(Vector3.UP)


## The first ground surface straight below `from`: the ray's hit, or empty if there is none.
static func surface_below(space: PhysicsDirectSpaceState3D, from: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4.0)
	query.collision_mask = Course.GROUND_LAYER
	return space.intersect_ray(query)
