class_name Duplicator
extends RefCounted
## Copies a value attribute by attribute, so that the copy shares nothing that changes with
## the original. Each attribute is duplicated as it is, unless its class says how to make it:
## with an entry in its [code]copied_by[/code], a function that is given the original.
##
## [codeblock]
## static var copied_by: Dictionary[StringName, Callable] = {    # in the data class, Note
##     &"pages": func(note: Note) -> Array[Page]: return note.copy_pages(),
## }
## [/codeblock]
##
## An object that is not a Resource, or that is held in a list, would be shared: an attribute
## with one and no entry is an error, and is left out of the copy.

const COPIED_BY: StringName = &"copied_by"


## Returns a copy of [param original], of the same class. [param changes] says how to make
## the attributes that are to be different in this copy, before what the class says.
static func duplicate_of(
	original: Object, changes: Dictionary[StringName, Callable] = {}
) -> Object:
	var script: GDScript = original.get_script()
	var made: Object = script.new()
	copy_onto(made, original, changes)
	return made


## Makes [param target] say the same as [param original], of the same class, but for
## [param changes].
static func copy_onto(
	target: Object, original: Object, changes: Dictionary[StringName, Callable] = {}
) -> void:
	var script: GDScript = original.get_script()
	var said: Variant = script.get(COPIED_BY)
	var copied_by: Dictionary[StringName, Callable] = {}
	if said != null:
		copied_by = said
	for property: Dictionary in original.get_property_list():
		var name: StringName = property["name"]
		var usage: int = property["usage"]
		# A resource's name is the engine's own attribute, and the only one that is data.
		if usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 and name != &"resource_name":
			continue
		if changes.has(name):
			target.set(name, changes[name].call(original))
		elif copied_by.has(name):
			target.set(name, copied_by[name].call(original))
		elif _needs_an_entry(original.get(name)):
			push_error("%s does not say how its %s are copied." % [script.get_global_name(), name])
		else:
			target.set(name, _duplicated(original.get(name)))


## Whether [param value] is or holds, at any depth, an object that would be shared.
static func _needs_an_entry(value: Variant) -> bool:
	if value is Array:
		var list: Array = value
		return _is_list_with_objects(list, list.get_typed_builtin())
	if value is Dictionary:
		var entries: Dictionary = value
		return (
			_is_list_with_objects(entries.keys(), entries.get_typed_key_builtin())
			or _is_list_with_objects(entries.values(), entries.get_typed_value_builtin())
		)
	return value is Object and value is not Resource


static func _is_list_with_objects(list: Array, type: int) -> bool:
	if type == TYPE_OBJECT:
		return true
	# Only a list that says nothing of what it holds, or holds lists, is looked through.
	if type not in [TYPE_NIL, TYPE_ARRAY, TYPE_DICTIONARY]:
		return false
	return list.any(func(held: Variant) -> bool: return held is Object or _needs_an_entry(held))


static func _duplicated(value: Variant) -> Variant:
	if value is Resource:
		var resource: Resource = value
		# One of ours may hold others, or what the engine does not duplicate.
		return duplicate_of(resource) if resource.get_script() is GDScript else resource.duplicate()
	# In a list, any kind of list is duplicated, packed ones too, and a plain value is itself.
	return [value].duplicate(true)[0]
