@tool
class_name ContactSoundSource
extends Node
## Makes its parent body a source of contact sounds: says what the body is made of and how
## it moves. Its parent must be a physics body; the editor warns and the game logs an error
## when it is not. ARC-09.

## What the body is made of.
@export var material: SoundMaterial


## The source of `body`: its first child of this kind, or null when it has none.
static func of(body: Object) -> ContactSoundSource:
	if not is_instance_valid(body) or not body is Node:
		return null
	for child: Node in (body as Node).get_children():
		if child is ContactSoundSource:
			return child
	return null


func _ready() -> void:
	if not Engine.is_editor_hint() and not get_parent() is PhysicsBody3D:
		push_error("ContactSoundSource needs a physics body as its parent: %s" % get_path())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PARENTED and Engine.is_editor_hint():
		update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
	if get_parent() is PhysicsBody3D:
		return PackedStringArray()
	return PackedStringArray(["Add this node as a child of a physics body."])


## How the parent body moves, read from the body itself; zero for one that stands still.
func get_velocity() -> Vector3:
	var body: Node = get_parent()
	if body is RigidBody3D:
		return (body as RigidBody3D).linear_velocity
	if body is CharacterBody3D:
		return (body as CharacterBody3D).velocity
	if body is StaticBody3D:
		return (body as StaticBody3D).constant_linear_velocity
	return Vector3.ZERO
