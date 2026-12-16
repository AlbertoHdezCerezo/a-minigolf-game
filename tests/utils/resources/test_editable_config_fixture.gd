extends EditableConfig
## A config with every shape of group the config panel must handle, for test_editable_config.gd.

@export var first: float = 1.0
@export_group("Look")
@export var color: Color = Color.WHITE
@export_group("Empty")
@export_group("")
@export var after_groups: int = 3
@export_group("Parts")
@export_subgroup("Unused")
@export_subgroup("Used")
@export var part: EditableConfig
var not_exported: int = 0
