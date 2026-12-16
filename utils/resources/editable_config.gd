@abstract class_name EditableConfig
extends Resource
## Base of every *Config: its exported values can be edited live from the config panel. Code
## that uses a config reads its values each time, or applies them again on [signal changed].
## Ranges are editor hints only: a live edit can cross a min/max pair or make it equal, so the
## code that reads a pair handles that. ARC-03, DBG-01, CODE-04.


static func _is_setting_usage(usage: int) -> bool:
	return usage & PROPERTY_USAGE_SCRIPT_VARIABLE != 0 and usage & PROPERTY_USAGE_EDITOR != 0


## Whether [param value] can be stored in a property of [param type] without being lost.
static func _fits_type(value: Variant, type: Variant.Type) -> bool:
	var value_type: int = typeof(value)
	if value_type == type:
		return true
	if type == TYPE_FLOAT and value_type == TYPE_INT:
		return true
	return type == TYPE_OBJECT and value_type == TYPE_NIL


## Sets one exported setting and announces the change. An unknown name, or a value of the
## wrong type, is an error and changes nothing. Keeping a value in its range is the caller's job.
func set_value(property: StringName, value: Variant) -> void:
	var setting: Dictionary = _find_setting(property)
	if setting.is_empty():
		push_error("%s has no setting '%s'." % [get_display_name(), property])
		return
	var type: Variant.Type = setting["type"]
	if not _fits_type(value, type):
		push_error(
			(
				"%s.%s takes a %s, not a %s."
				% [get_display_name(), property, type_string(type), type_string(typeof(value))]
			)
		)
		return
	set(property, value)
	emit_changed()


## Returns the exported settings and their groups, in declaration order, for the config panel.
## A group is listed only when a setting follows it, so Resource's own group and empty groups
## are left out.
func get_editable_properties() -> Array[Dictionary]:
	var editable: Array[Dictionary] = []
	var pending_groups: Array[Dictionary] = []
	for property: Dictionary in get_property_list():
		var usage: int = property["usage"]
		var name: String = property["name"]
		if usage & PROPERTY_USAGE_CATEGORY != 0:
			# A new class or script starts: groups never carry across it.
			pending_groups.clear()
		elif usage & PROPERTY_USAGE_GROUP != 0:
			pending_groups.clear()
			# An empty name only closes the previous group.
			if not name.is_empty():
				pending_groups.append(property)
		elif usage & PROPERTY_USAGE_SUBGROUP != 0:
			# A subgroup replaces the previous subgroup, under the same group.
			var last: Dictionary = {} if pending_groups.is_empty() else pending_groups.back()
			if not last.is_empty() and _is_subgroup(last):
				pending_groups.pop_back()
			if not name.is_empty():
				pending_groups.append(property)
		elif _is_setting_usage(usage):
			editable.append_array(pending_groups)
			pending_groups.clear()
			editable.append(property)
	return editable


## Returns the name shown in the config panel: "BallTrailConfig" shows as "Ball Trail".
func get_display_name() -> String:
	var script: Script = get_script()
	return script.get_global_name().trim_suffix("Config").capitalize()


func _find_setting(property: StringName) -> Dictionary:
	for entry: Dictionary in get_property_list():
		if entry["name"] == property:
			var usage: int = entry["usage"]
			return entry if _is_setting_usage(usage) else {}
	return {}


func _is_subgroup(property: Dictionary) -> bool:
	var usage: int = property["usage"]
	return usage & PROPERTY_USAGE_SUBGROUP != 0
