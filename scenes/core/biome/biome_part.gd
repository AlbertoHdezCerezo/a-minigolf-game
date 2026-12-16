@tool
@abstract class_name BiomePart
extends Node3D
## One feature of a biome. Picks its settings from the BiomeConfig, applies them, and applies
## them again when they change. Hidden when the biome leaves them out. ARC-04.

var _settings: EditableConfig


## Takes this part's settings from [param biome] and shows them. A null biome, or one without
## these settings, leaves the part out.
func apply(biome: BiomeConfig) -> void:
	if _settings:
		_settings.changed.disconnect(_refresh)
	_settings = _pick(biome) if biome else null
	visible = _settings != null
	if _settings:
		_settings.changed.connect(_refresh)
		_refresh()
	else:
		_leave_out()


## Undoes what hiding the node does not undo by itself.
func _leave_out() -> void:
	pass


@abstract func _pick(biome: BiomeConfig) -> EditableConfig

@abstract func _refresh() -> void
