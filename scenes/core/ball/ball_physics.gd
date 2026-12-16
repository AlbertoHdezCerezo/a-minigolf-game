class_name BallPhysics
extends RefCounted
## The ball's own physics: rolling, friction, ramps, wall bounces, flight and landing, one fixed
## step at a time, using collision queries against the hole. No nodes, so the simulation tests and
## the trajectory preview run it directly. Query the space only during physics processing. It
## relies on how the project's 3D physics engine answers queries: the tests catch a change.
## BALL-01, BALL-02, BALL-03, BALL-04, BALL-05, BALL-10, ARC-01, ARC-08.

## What the engine answered when asked what the ball touches.
enum ContactAnswer { NONE, USABLE, UNUSABLE }

## Contacts handled in one step: two for a bank corner, with room to spare.
const MAX_CONTACTS_PER_STEP: int = 4
## The "ground" and "walls" physics layers (layers 1 and 2, named in the project settings).
const COLLISION_MASK: int = 0b11
## Gap kept between the ball and what it touches, so the next sweep starts clear of it.
const SKIN: float = 0.0002
## How far past the ball's own size the checks under the ball still find a surface.
const PROBE_MARGIN: float = 0.002
## How much further into a surface a contact is read again when the first answer is unusable.
const CONTACT_RETRY_DEPTH: float = 0.001
## How far past the ball's radius a contact point may lie and still be the ball's.
const CONTACT_TOLERANCE: float = 0.0005
## A contact's normal and the line from its point to the ball's centre agree at least this much
## (as a dot product).
const SAME_DIRECTION_DOT: float = 0.99
## Two normals closer than this (as a dot product) are the same face.
const SAME_FACE_DOT: float = 0.99999
## An edge whose normal points up at least this much is a lip the ball rides over; a more
## upright edge, such as the end of a wall, bounces the ball like a wall.
const LIP_MIN_UP: float = 0.05
## Sweeps shorter than this move the ball too little to matter.
const MIN_TRAVEL: float = 0.000001

var _config: BallConfig
var _space: PhysicsDirectSpaceState3D
var _sphere: SphereShape3D = SphereShape3D.new()
var _shape_query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
## Reused every step, so a step makes no new objects (ARC-01).
var _impact_pool: Array[BallImpactData] = []
var _impacts_used: int = 0
## The contact found last: kept here so finding one makes no new object.
var _contact_point: Vector3 = Vector3.ZERO
var _contact_normal: Vector3 = Vector3.UP
var _step_delta: float = 0.0


func _init(config: BallConfig, space: PhysicsDirectSpaceState3D) -> void:
	_config = config
	_space = space
	_shape_query.shape = _sphere
	_shape_query.collision_mask = COLLISION_MASK
	_ray_query.collision_mask = COLLISION_MASK
	for i: int in MAX_CONTACTS_PER_STEP:
		_impact_pool.append(BallImpactData.new())


## Moves `motion` forward by `delta` seconds. Fills `impacts` (cleared first) with what it hit.
## The impacts are reused: they are valid until the next step.
func step(motion: BallMotionData, delta: float, impacts: Array[BallImpactData]) -> void:
	impacts.clear()
	_impacts_used = 0
	if motion.is_at_rest:
		return
	# Read every step, so the config panel's changes apply at once (DBG-01).
	if not is_equal_approx(_sphere.radius, _config.radius):
		_sphere.radius = _config.radius
	_step_delta = delta
	_accelerate(motion, delta)
	_move_and_collide(motion, delta, impacts)
	_follow_ground(motion)
	_update_rest(motion, delta)


func _accelerate(motion: BallMotionData, delta: float) -> void:
	var gravity: Vector3 = Vector3.DOWN * _config.gravity
	if not motion.is_grounded:
		motion.velocity += gravity * delta
		return
	var normal: Vector3 = motion.ground_normal
	var downhill: Vector3 = gravity - normal * gravity.dot(normal)
	motion.velocity += downhill * _config.rolling_inertia_factor * delta
	motion.velocity = motion.velocity.move_toward(
		Vector3.ZERO, _holding_deceleration(normal) * delta
	)


## Sweeps the ball along its velocity, handling each contact on the way.
func _move_and_collide(
	motion: BallMotionData, delta: float, impacts: Array[BallImpactData]
) -> void:
	var remaining: float = delta
	for contact: int in MAX_CONTACTS_PER_STEP:
		# A sweep that starts touching a surface passes through it: step clear of it first.
		if _collide_where_it_is(motion, impacts):
			continue
		var travel: Vector3 = motion.velocity * remaining
		if travel.length_squared() < MIN_TRAVEL * MIN_TRAVEL:
			return
		_shape_query.transform.origin = motion.position
		_shape_query.motion = travel
		var fractions: PackedFloat32Array = _space.cast_motion(_shape_query)
		_shape_query.motion = Vector3.ZERO
		if fractions[1] >= 1.0:
			motion.position += travel
			return
		motion.position += travel * fractions[0]
		remaining *= 1.0 - fractions[0]
		var touching: Vector3 = motion.position + travel * (fractions[1] - fractions[0])
		if not _find_contact(touching, travel.normalized()):
			return
		_collide_and_clear(motion, impacts)


## Handles the contact the ball has where it is, if any, and leaves the ball clear of that
## surface. Returns false when it touches nothing.
func _collide_where_it_is(motion: BallMotionData, impacts: Array[BallImpactData]) -> bool:
	if not _find_contact(motion.position, Vector3.ZERO):
		return false
	_collide_and_clear(motion, impacts)
	return true


## Handles the contact just found and moves the ball clear of its surface.
func _collide_and_clear(motion: BallMotionData, impacts: Array[BallImpactData]) -> void:
	var point: Vector3 = _contact_point
	var normal: Vector3 = _contact_normal
	_collide(motion, point, normal, impacts)
	var gap: float = (motion.position - point).dot(normal) - _config.radius
	motion.position += normal * clampf(SKIN - gap, 0.0, _config.radius)


## Finds what the ball touches with its centre at `center`, and keeps the contact's point and
## normal. On thin triangles the engine sometimes gives no contact where a sweep just found
## one, or a contact on a neighbouring triangle that faces the wrong way: such an answer is
## never used. With `onward`, the way the ball was heading, the contact is then read a little
## further on, and at last with a ray. Returns false when the ball touches nothing.
func _find_contact(center: Vector3, onward: Vector3) -> bool:
	var answer: ContactAnswer = _read_contact(center)
	if answer == ContactAnswer.USABLE:
		return true
	if onward == Vector3.ZERO and answer == ContactAnswer.NONE:
		return false
	if (
		onward != Vector3.ZERO
		and _read_contact(center + onward * CONTACT_RETRY_DEPTH) == ContactAnswer.USABLE
	):
		return true
	var heading: Vector3 = Vector3.DOWN if onward == Vector3.ZERO else onward
	_ray_query.from = center
	_ray_query.to = center + heading * (_config.radius + CONTACT_RETRY_DEPTH)
	var hit: Dictionary = _space.intersect_ray(_ray_query)
	if hit.is_empty():
		return false
	var face_normal: Vector3 = hit["normal"]
	var hit_position: Vector3 = hit["position"]
	var face_distance: float = (center - hit_position).dot(face_normal)
	if face_distance <= 0.0 or face_distance > _config.radius + CONTACT_TOLERANCE:
		return false
	_contact_normal = face_normal
	_contact_point = center - face_normal * face_distance
	return true


## Reads the engine's contact for a ball centred on `center` into the kept contact. An answer
## is unusable when it cannot be a contact of this ball: for a sphere the point lies within the
## radius and the normal points from it to the centre.
func _read_contact(center: Vector3) -> ContactAnswer:
	_shape_query.transform.origin = center
	var rest_info: Dictionary = _space.get_rest_info(_shape_query)
	if rest_info.is_empty():
		return ContactAnswer.NONE
	var normal: Vector3 = rest_info["normal"]
	var point: Vector3 = rest_info["point"]
	var to_center: Vector3 = center - point
	var distance: float = to_center.length()
	if distance > _config.radius + CONTACT_TOLERANCE:
		return ContactAnswer.UNUSABLE
	if to_center.dot(normal) < distance * SAME_DIRECTION_DOT:
		return ContactAnswer.UNUSABLE
	_contact_normal = normal
	_contact_point = point
	return ContactAnswer.USABLE


## Changes the velocity for a contact with the surface at `point`: a bounce off a wall, a
## landing, rolling on, or riding over a lip.
func _collide(
	motion: BallMotionData, point: Vector3, normal: Vector3, impacts: Array[BallImpactData]
) -> void:
	var is_ground: bool = normal.y >= _max_ground_cosine()
	var is_edge: bool = not _is_face_normal(motion.position, normal)
	if is_ground and is_edge:
		var face_normal: Vector3 = _face_normal_below(motion.position)
		if face_normal != Vector3.ZERO:
			normal = face_normal
			is_edge = false
	var speed_into: float = -motion.velocity.dot(normal)
	if speed_into <= 0.0:
		return
	if is_edge and normal.y > LIP_MIN_UP:
		# The lip of the cup or of a ledge: the ball rides over it or drops, without a bounce.
		if speed_into > _config.landing_bounce_speed:
			_record_impact(impacts, point, normal, speed_into, false)
		motion.velocity += normal * speed_into
		return
	if not is_ground and speed_into <= _config.gravity * _step_delta:
		# No faster than one step of gravity: the ball leans on the wall, it doesn't hit it.
		motion.velocity += normal * speed_into
		return
	if not is_ground:
		_record_impact(impacts, point, normal, speed_into, false)
		motion.velocity += normal * speed_into * (1.0 + _config.wall_restitution)
		var along: Vector3 = motion.velocity - normal * motion.velocity.dot(normal)
		motion.velocity -= along * _config.wall_friction
		return
	if not motion.is_grounded and speed_into > _config.landing_bounce_speed:
		_record_impact(impacts, point, normal, speed_into, true)
		motion.velocity += normal * speed_into * (1.0 + _config.ground_restitution)
		return
	motion.velocity += normal * speed_into
	motion.is_grounded = true
	motion.ground_normal = normal


## Keeps a rolling ball on the ground below it; with no ground close enough, the ball flies.
func _follow_ground(motion: BallMotionData) -> void:
	if not motion.is_grounded:
		return
	var reach: float = _config.ground_snap_distance + SKIN
	_shape_query.transform.origin = motion.position
	_shape_query.motion = Vector3.DOWN * reach
	var fractions: PackedFloat32Array = _space.cast_motion(_shape_query)
	_shape_query.motion = Vector3.ZERO
	# Even when the sweep finds nothing, the ground is looked for at its end: on thin triangles
	# a sweep that starts this close to a surface can miss it.
	var touching: Vector3 = motion.position + Vector3.DOWN * reach * fractions[1]
	if not _find_contact(touching, Vector3.DOWN):
		motion.is_grounded = false
		return
	var point: Vector3 = _contact_point
	var normal: Vector3 = _contact_normal
	if normal.y < _max_ground_cosine():
		motion.is_grounded = false
		return
	normal = _support_normal(motion.position, normal)
	# The sweep's fractions are coarse: the contact itself says exactly how far the ground is.
	var gap: float = (motion.position - point).dot(normal) - _config.radius
	motion.position += Vector3.DOWN * ((gap - SKIN) / normal.y)
	# Over a crest the ball turns onto the new slope, keeping its speed.
	var speed: float = motion.velocity.length()
	var along: Vector3 = motion.velocity - normal * motion.velocity.dot(normal)
	motion.velocity = along.normalized() * speed if along.length_squared() > 0.0 else along
	motion.ground_normal = normal


## Counts how long the ball has stayed still, and stops it after rest_time. On the ground or
## held by edges alike: a ball in the air never stays in one spot that long. Still
## means it has not left a small spot: the distance rest_speed covers in rest_time. The top of
## a failed climb is left at once, so it never counts (BALL-10); a ball that trembles in a dip
## or against a wall stays in its spot, so it does.
func _update_rest(motion: BallMotionData, delta: float) -> void:
	var still_distance: float = _config.rest_speed * _config.rest_time
	if motion.position.distance_to(motion.still_point) > still_distance:
		motion.still_point = motion.position
		motion.still_time = 0.0
		return
	motion.still_time += delta
	if motion.still_time >= _config.rest_time:
		motion.velocity = Vector3.ZERO
		motion.is_at_rest = true


## The normal that supports the ball for a ground contact. A contact on an edge between two
## triangles of a flat surface (a seam) leans, and would make the ball hop or turn: when the
## ball also rests on a face below, that face's normal is used instead.
func _support_normal(center: Vector3, contact_normal: Vector3) -> Vector3:
	if _is_face_normal(center, contact_normal):
		return contact_normal
	var face_normal: Vector3 = _face_normal_below(center)
	return contact_normal if face_normal == Vector3.ZERO else face_normal


## The normal of the ground face the ball rests on straight below `center`, or Vector3.ZERO when
## there is none: over the cup or past a ledge, only the edge holds the ball.
func _face_normal_below(center: Vector3) -> Vector3:
	_ray_query.from = center
	_ray_query.to = center + Vector3.DOWN * (_config.radius / _max_ground_cosine() + PROBE_MARGIN)
	var hit: Dictionary = _space.intersect_ray(_ray_query)
	if hit.is_empty():
		return Vector3.ZERO
	var face_normal: Vector3 = hit["normal"]
	var hit_position: Vector3 = hit["position"]
	var face_distance: float = (center - hit_position).dot(face_normal)
	if face_normal.y < _max_ground_cosine() or face_distance > _config.radius + PROBE_MARGIN:
		return Vector3.ZERO
	return face_normal


## True when the contact lies on a face with this normal, false when it lies on an edge.
func _is_face_normal(center: Vector3, normal: Vector3) -> bool:
	_ray_query.from = center
	_ray_query.to = center - normal * (_config.radius + PROBE_MARGIN)
	var hit: Dictionary = _space.intersect_ray(_ray_query)
	if hit.is_empty():
		return false
	var face_normal: Vector3 = hit["normal"]
	return face_normal.dot(normal) >= SAME_FACE_DOT


func _record_impact(
	impacts: Array[BallImpactData], point: Vector3, normal: Vector3, speed: float, is_landing: bool
) -> void:
	if _impacts_used >= _impact_pool.size():
		return
	var impact: BallImpactData = _impact_pool[_impacts_used]
	_impacts_used += 1
	impact.point = point
	impact.normal = normal
	impact.speed = speed
	impact.is_landing = is_landing
	impacts.append(impact)


func _max_ground_cosine() -> float:
	return cos(deg_to_rad(_config.max_ground_angle_degrees))


## How hard rolling resistance slows the ball on ground with this normal.
func _holding_deceleration(normal: Vector3) -> float:
	return _config.rolling_resistance * _config.gravity * normal.y
