class_name RampShape
extends RefCounted
## The shape of a flexible ramp in a course: its middle line and its two edges, as a row of
## sections from the side it starts on to the side it ends on. The course builder sweeps a
## floor, its ground and its walls along them.
##
## [codeblock]
## var shape := RampShape.new(ramp, tileset.grid)
## shape.lefts[0]      # where the left edge leaves the first side
## shape.height_at(Vector2(0.6, 0.1))
## [/codeblock]
##
## The middle line is a curve from the middle of one side to the middle of the other. It
## leaves each side straight out, the further the more the ramp's curve is, so the first and
## the last section lie on the sides they join whatever the ramp does between them. The
## height goes from one layer's to the other's: evenly, or eased at both ends as the ramp's
## slope says. Left and right are those of someone walking the ramp from its start. Where
## the ramp bends tighter than it is wide, its inner edge turns round one point.

## How many pieces the ramp is cut in along its length, each as long as the others.
const SEGMENTS: int = 16
# How many short steps the curve is measured in.
const _SAMPLES: int = 64

## The middle of each section: [constant SEGMENTS] + 1 of them.
var centres := PackedVector3Array()
## The left end of each section.
var lefts := PackedVector3Array()
## The right end of each section.
var rights := PackedVector3Array()


func _init(ramp: LevelRamp, grid: CourseGridData) -> void:
	var start: Vector2 = ramp.from.middle() * grid.tile_size
	var end: Vector2 = ramp.to.middle() * grid.tile_size
	var reach: float = ramp.curve * start.distance_to(end)
	var start_handle: Vector2 = start + ramp.from.outward() * reach
	var end_handle: Vector2 = end + ramp.to.outward() * reach
	# The curve as many short steps, and how far along it each one ends.
	var places := PackedVector2Array()
	var lengths := PackedFloat32Array()
	for sample: int in _SAMPLES + 1:
		var place: Vector2 = start.bezier_interpolate(
			start_handle, end_handle, end, float(sample) / _SAMPLES
		)
		lengths.append(0.0 if sample == 0 else lengths[-1] + places[-1].distance_to(place))
		places.append(place)
	var low: float = ramp.from.layer * grid.height_step
	var high: float = ramp.to.layer * grid.height_step
	var half: float = ramp.width * grid.tile_size * 0.5
	var step: int = 0
	for section: int in SEGMENTS + 1:
		# Sections are the same distance apart, so the slope is what the ramp says.
		var along: float = float(section) / SEGMENTS
		var gone: float = lengths[-1] * along
		while step < _SAMPLES - 1 and lengths[step + 1] < gone:
			step += 1
		var stride: float = lengths[step + 1] - lengths[step]
		var share: float = (gone - lengths[step]) / stride if stride > 0.0 else 0.0
		var place: Vector2 = places[step].lerp(places[step + 1], share)
		# The two ends are the sides themselves, to the last digit: the builder gives the
		# tiles there the same corners.
		if section == 0:
			place = start
		elif section == SEGMENTS:
			place = end
		var heading: Vector2 = places[step + 1] - places[step]
		if section == 0 or heading.length_squared() == 0.0:
			heading = ramp.from.outward()
		elif section == SEGMENTS:
			heading = -ramp.to.outward()
		heading = heading.normalized()
		var eased: float = smoothstep(0.0, 1.0, along)
		var height: float = lerpf(low, high, lerpf(along, eased, ramp.slope))
		var to_left := Vector2(heading.y, -heading.x) * half
		centres.append(Vector3(place.x, height, place.y))
		lefts.append(Vector3(place.x + to_left.x, height, place.y + to_left.y))
		rights.append(Vector3(place.x - to_left.x, height, place.y - to_left.y))
	_unfold(lefts)
	_unfold(rights)


## Returns the height of the ramp beside [param place], a place on the ground (x, z): that
## of the nearest point of its middle line.
func height_at(place: Vector2) -> float:
	var nearest: float = INF
	var height: float = centres[0].y
	for section: int in SEGMENTS:
		var from := Vector2(centres[section].x, centres[section].z)
		var to := Vector2(centres[section + 1].x, centres[section + 1].z)
		var way: Vector2 = to - from
		var share: float = 0.0
		if way.length_squared() > 0.0:
			share = clampf((place - from).dot(way) / way.length_squared(), 0.0, 1.0)
		var distance: float = place.distance_squared_to(from + way * share)
		if distance < nearest:
			nearest = distance
			height = lerpf(centres[section].y, centres[section + 1].y, share)
	return height


## Returns the ground under piece [param segment] of the ramp, as four corners (x, z).
func outline(segment: int) -> PackedVector2Array:
	return PackedVector2Array(
		[
			_on_ground(lefts[segment]),
			_on_ground(rights[segment]),
			_on_ground(rights[segment + 1]),
			_on_ground(lefts[segment + 1]),
		]
	)


# On the inside of a bend tighter than the ramp is wide, an edge would run backwards and
# cross itself: there it stays where it is, height and all, and the ramp turns round that
# point. Were it to go on climbing in place, the floor would have a step across it. The two
# ends are left on the sides they join, so the last piece of a very tight bend may still
# run backwards.
func _unfold(edge: PackedVector3Array) -> void:
	for section: int in range(1, SEGMENTS):
		var ahead: Vector3 = centres[section] - centres[section - 1]
		var step: Vector3 = edge[section] - edge[section - 1]
		if Vector2(step.x, step.z).dot(Vector2(ahead.x, ahead.z)) < 0.0:
			edge[section] = edge[section - 1]


func _on_ground(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
