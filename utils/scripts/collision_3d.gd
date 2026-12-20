class_name Collision3D
extends RefCounted
## One contact of a rigid body in a physics step: where, against what and how hard. A body
## reads its own with `from_body()` and applies its own rules to them: what counts as ground,
## which hits are worth a signal. ARC-08.

## The metadata entry by which a body names the kind of surface it is, as a StringName.
const SURFACE_META: StringName = &"surface"

## Where the body touches the surface.
var point: Vector3 = Vector3.ZERO
## The surface's normal at the contact, pointing towards the body.
var normal: Vector3 = Vector3.UP
## The body's velocity before the contact.
var velocity: Vector3 = Vector3.ZERO
## Speed into the surface before the contact, in m/s. Below zero when the body moved away.
var speed: float = 0.0
## What the body touched. It may be freed later: check `is_instance_valid()` on a kept record.
var collider: Object = null
## The kind of surface touched, as its body names it; empty when it names none.
var surface: StringName = &""


## Every contact of `body` in this physics step. Call it from the body's `_integrate_forces()`;
## the body needs `contact_monitor` on and `max_contacts_reported` above 0, or it reports none.
## `velocity_before` is the body's velocity at the end of the step before: by now the engine has
## bounced the body, so its own velocity no longer tells how hard it hit.
static func from_body(body: RigidBody3D, velocity_before: Vector3) -> Array[Collision3D]:
	var body_physics_state: PhysicsDirectBodyState3D = _get_physics_state(body)
	var collisions: Array[Collision3D] = []
	if body_physics_state == null:  # the body is in no physics space
		return collisions
	for contact: int in body_physics_state.get_contact_count():
		var collision: Collision3D = Collision3D.new()
		collision.point = body_physics_state.get_contact_collider_position(contact)
		collision.normal = body_physics_state.get_contact_local_normal(contact)
		collision.velocity = velocity_before
		collision.speed = -velocity_before.dot(collision.normal)
		collision.collider = body_physics_state.get_contact_collider_object(contact)
		collision.surface = surface_of(collision.collider)
		collisions.append(collision)
	return collisions


## The kind of surface a body is, as it names itself; empty when it names none, or names it
## with something that is not a name.
static func surface_of(collider: Object) -> StringName:
	if collider == null or not collider.has_meta(SURFACE_META):
		return &""
	var surface_name: Variant = collider.get_meta(SURFACE_META)
	if surface_name is StringName or surface_name is String:
		return surface_name
	return &""


## The body's state in the physics engine, or null when the body is in no physics space.
static func _get_physics_state(body: RigidBody3D) -> PhysicsDirectBodyState3D:
	return PhysicsServer3D.body_get_direct_state(body.get_rid())


## How steep a surface with this normal is, in degrees: 0 for flat ground, 90 for an upright
## wall.
static func slope_degrees_of(surface_normal: Vector3) -> float:
	return rad_to_deg(acos(clampf(surface_normal.y, -1.0, 1.0)))


## How steep the surface is, in degrees.
func get_slope_degrees() -> float:
	return slope_degrees_of(normal)
