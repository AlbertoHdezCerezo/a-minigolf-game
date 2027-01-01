class_name LevelCommandLibrary
extends RefCounted
## Every command that changes a level. The tools, the panels and the text commands of the
## editor all take theirs from here, so each can do what the others do. EDIT-03, EDIT-19.
##
## [codeblock]
## history.run(LevelCommandLibrary.place_tile(0, cell, HoleTile.new(&"floor")))
## [/codeblock]


## Places [param tile] on [param cell] of [param layer], in place of what was there.
static func place_tile(layer: int, cell: Vector2i, tile: HoleTile) -> LevelCommand:
	return LevelCommand.new(
		&"place_tile",
		&"editor.commands.place_tile",
		func(hole: HoleData) -> void: hole.set_tile(layer, cell, tile)
	)


## Clears [param cell] of [param layer].
static func remove_tile(layer: int, cell: Vector2i) -> LevelCommand:
	return LevelCommand.new(
		&"remove_tile",
		&"editor.commands.remove_tile",
		func(hole: HoleData) -> void: hole.set_tile(layer, cell, null)
	)


## Leaves the tile on [param cell] of [param layer] with [param walls] and no others: sides
## of the world, as GridSide flags. An empty cell stays empty.
static func set_walls(layer: int, cell: Vector2i, walls: int) -> LevelCommand:
	return LevelCommand.new(
		&"set_walls",
		&"editor.commands.set_walls",
		func(hole: HoleData) -> void: hole.set_walls(layer, cell, walls)
	)


## Puts solid ground under [param cell], or leaves it out.
static func set_ground(cell: Vector2i, is_solid: bool) -> LevelCommand:
	return LevelCommand.new(
		&"set_ground",
		&"editor.commands.set_ground",
		func(hole: HoleData) -> void: hole.set_ground(cell, is_solid)
	)


## Takes the ground [param steps] height steps down below the lowest tile.
static func set_ground_depth(steps: int) -> LevelCommand:
	return LevelCommand.new(
		&"set_ground_depth",
		&"editor.commands.set_ground_depth",
		func(hole: HoleData) -> void: hole.ground_depth = steps
	)


## Adds [param ramp] over the others.
static func add_ramp(ramp: HoleRamp) -> LevelCommand:
	return LevelCommand.new(
		&"add_ramp", &"editor.commands.add_ramp", func(hole: HoleData) -> void: hole.add_ramp(ramp)
	)


## Removes the ramp at [param index] of the level's ramps.
static func remove_ramp(index: int) -> LevelCommand:
	return LevelCommand.new(
		&"remove_ramp",
		&"editor.commands.remove_ramp",
		func(hole: HoleData) -> void: hole.ramps.remove_at(index)
	)


## Slides the whole level [param by] cells.
static func move_level(by: Vector2i) -> LevelCommand:
	return LevelCommand.new(
		&"move_level", &"editor.commands.move_level", func(hole: HoleData) -> void: hole.move(by)
	)


## Adds an empty layer at [param index]: 0 is under every other layer.
static func add_layer(index: int) -> LevelCommand:
	return LevelCommand.new(
		&"add_layer",
		&"editor.commands.add_layer",
		func(hole: HoleData) -> void: hole.add_layer(index)
	)


## Removes the layer at [param index] with its tiles.
static func remove_layer(index: int) -> LevelCommand:
	return LevelCommand.new(
		&"remove_layer",
		&"editor.commands.remove_layer",
		func(hole: HoleData) -> void: hole.remove_layer(index)
	)


## Moves the layer at [param from] to [param to] with its tiles.
static func move_layer(from: int, to: int) -> LevelCommand:
	return LevelCommand.new(
		&"move_layer",
		&"editor.commands.move_layer",
		func(hole: HoleData) -> void: hole.move_layer(from, to)
	)


## Calls the level [param text].
static func rename_level(text: String) -> LevelCommand:
	return LevelCommand.new(
		&"rename_level",
		&"editor.commands.rename_level",
		func(hole: HoleData) -> void: hole.name = text
	)


## Shows the level in the biome [param id].
static func set_biome(id: StringName) -> LevelCommand:
	return LevelCommand.new(
		&"set_biome", &"editor.commands.set_biome", func(hole: HoleData) -> void: hole.biome = id
	)
