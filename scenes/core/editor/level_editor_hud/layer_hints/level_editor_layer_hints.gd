class_name LevelEditorLayerHints
extends Resource
## Which hints the editor gives of what layer a tile is on. All of them show until the person
## turns one off. Every change is announced. Its [member store] saves it. EDIT-05.

## Where hints are kept on the disk.
static var store := LevelEditorLayerHintsStore.new()

## Tells the tiles a tool works on, those of the layer being edited, from all the others.
@export var is_active_layer_highlighted: bool = true:
	set(value):
		is_active_layer_highlighted = value
		emit_changed()
## Tells which layer each tile belongs to.
@export var are_layers_numbered: bool = true:
	set(value):
		are_layers_numbered = value
		emit_changed()
## Separates the layer being edited from what lies below it, so a tile further down is not
## taken for one of its own.
@export var are_layers_below_set_apart: bool = true:
	set(value):
		are_layers_below_set_apart = value
		emit_changed()
## Tells how far above what is below it a tile will be placed, and on which layer.
@export var is_placement_height_shown: bool = true:
	set(value):
		is_placement_height_shown = value
		emit_changed()
