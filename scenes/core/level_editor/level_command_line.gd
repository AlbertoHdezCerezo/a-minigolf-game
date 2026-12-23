class_name LevelCommandLine
extends RefCounted
## The level editor in words: one line is one command, and each makes the same edit a tool
## makes, on the same history, so it is undone the same way. A person types them in the
## editor's console; an agent runs a list of them without a window. Cells are x and y on
## the grid, layers count from 0 at the bottom, and the tile commands act on the active
## layer. A reply starts with "ok" or with "error: ", but for [code]check[/code], which
## says one issue a line, and [code]help[/code].

## A level was opened from the file at [param path], or started when it is empty.
signal level_opened(path: String)
## The level was saved in the file at [param path].
signal level_saved(path: String)

const OK_REPLY: String = "ok"
const ERROR_PREFIX: String = "error: "
const ISSUE_PREFIX: String = "issue "
const COMMENT: String = "#"
## The most cells one command fills, erases or changes the ground of.
const MAX_AREA: int = 4096
## How to write each command.
const USAGE: Dictionary[String, String] = {
	"new": "new [name]",
	"load": "load <file or level name>",
	"save": "save [file]",
	"rename": "rename <name>",
	"biome": "biome <id>",
	"layer": "layer [n] | layer add [n] | layer remove <n> | layer move <from> <to>",
	"fill": "fill <x1> <y1> <x2> <y2> [nowalls]",
	"erase": "erase <x1> <y1> <x2> <y2>",
	"place": "place <tile> <x> <y> [turns] [walls: north,east,south,west]",
	"remove": "remove <x> <y>",
	"wall": "wall <x> <y> <north|east|south|west> [on|off]",
	"ground": "ground <x1> <y1> <x2> <y2> <none|solid> | ground depth <steps>",
	"ramp":
	(
		"ramp add <layer> <x1> <y1> <x2> <y2> <side> to <layer> <x1> <y1> <x2> <y2> <side>"
		+ " [curve=<0 to 0.9>] [slope=<0 to 1>] [width=<0.5 to the longer side, in tiles>]"
		+ " | ramp set <n> curve=<…> slope=<…> width=<…> (any of them)"
		+ " | ramp remove <n> | ramp list"
	),
	"move": "move <dx> <dy>",
	"centre": "centre",
	"check": "check",
	"undo": "undo",
	"redo": "redo",
	"tiles": "tiles",
	"help": "help",
}

## Where levels are saved and looked for by name.
var store: LevelStore = LevelStore.new()
## The biomes a level can be shown in.
var biomes: BiomeLibrary = BiomeLibrary.new()
## The file of the level being edited, or empty for one that is in no file yet. `save`
## writes over this file and no other; `save` with a file writes a copy there.
var path: String

var _session: LevelEditorSession
var _commands: Dictionary[String, Callable]


func _init(session: LevelEditorSession) -> void:
	_session = session
	_commands = {
		"new": _new,
		"load": _load,
		"save": _save,
		"rename": _rename,
		"biome": _biome,
		"layer": _layer,
		"fill": _fill,
		"erase": _erase,
		"place": _place,
		"remove": _remove,
		"wall": _wall,
		"ground": _ground,
		"ramp": _ramp,
		"move": _move,
		"centre": _centre,
		"check": _check,
		"undo": _undo,
		"redo": _redo,
		"tiles": _tiles,
		"help": _help,
	}


## Whether [param reply] says the command was not done.
static func is_error(reply: String) -> bool:
	return reply.begins_with(ERROR_PREFIX)


## Does the command in [param line] and returns its reply. An empty line and a line that
## starts with # do nothing and reply nothing.
func run(line: String) -> String:
	var text: String = line.strip_edges()
	if text.is_empty() or text.begins_with(COMMENT):
		return ""
	var words: PackedStringArray = text.split(" ", false)
	var command: String = words[0].to_lower()
	if not _commands.has(command):
		return _error("there is no command '%s'. Try: help" % command)
	var reply: String = _commands[command].call(words.slice(1))
	return reply


## Does every command of [param lines] in order, and returns each command with its reply
## under it, as a console would show them. It goes on after a command that fails.
func run_all(lines: PackedStringArray) -> PackedStringArray:
	var shown := PackedStringArray()
	for line: String in lines:
		var reply: String = run(line)
		if not reply.is_empty():
			shown.append("> " + line.strip_edges())
			shown.append(reply)
	return shown


func _new(args: PackedStringArray) -> String:
	var level := LevelData.new()
	level.name = " ".join(args) if not args.is_empty() else store.free_name()
	level.biome = BiomeLibrary.DEFAULT
	_session.open(level)
	path = ""
	level_opened.emit("")
	return _ok("a new level, '%s'" % level.name)


func _load(args: PackedStringArray) -> String:
	if args.is_empty():
		return _usage("load")
	var from: String = _path_of(" ".join(args))
	var file: LevelFile = LevelFile.read(from)
	if file.level == null:
		return _error("%s is not a level. %s" % [from, file.error])
	_session.open(file.level)
	path = from
	level_opened.emit(from)
	return _ok("'%s' from %s" % [file.level.name, from])


func _save(args: PackedStringArray) -> String:
	if args.size() > 1:
		return _usage("save")
	var to: String = store.path_of(_session.level.name) if args.is_empty() else args[0]
	if args.is_empty() and to != path and FileAccess.file_exists(to):
		return _error("another level is saved in %s: rename this one, or name the file" % to)
	var is_level_file: bool = (
		(to.begins_with("res://") or to.begins_with("user://"))
		and to.get_extension() == LevelStore.EXTENSION
		and not to.contains("..")
	)
	if not is_level_file:
		return _error("a level is saved in a .json file under res:// or user://")
	var error: Error = LevelFile.write(_session.level, to)
	if error != OK:
		return _error("%s was not saved: %s" % [to, LevelStore.reason_of(error)])
	_session.history.mark_saved()
	# A level saved in a named file is a copy put there: the level stays in its own file.
	if args.is_empty() or path.is_empty():
		path = to
	level_saved.emit(to)
	return _ok("saved in %s" % to)


func _rename(args: PackedStringArray) -> String:
	var level_name: String = " ".join(args)
	if level_name.is_empty() or level_name.length() > LevelFile.MAX_NAME_LENGTH:
		return _usage("rename")
	return _edit("Rename level", func(edit: LevelEdit) -> void: edit.set_name(level_name))


func _biome(args: PackedStringArray) -> String:
	if args.size() != 1:
		return _usage("biome")
	var id: StringName = args[0]
	if biomes.path_of(id).is_empty():
		var known := PackedStringArray()
		for biome: StringName in biomes.ids():
			known.append(biome)
		return _error("there is no biome '%s'. There are: %s" % [id, " ".join(known)])
	return _edit("Biome", func(edit: LevelEdit) -> void: edit.set_biome(id))


func _layer(args: PackedStringArray) -> String:
	var count: int = _session.level.layers.size()
	var numbers: PackedInt32Array = _numbers(args, 1, args.size() - 1)
	if args.is_empty():
		return _ok("layer %d of %d" % [_session.active_layer, count])
	match args[0]:
		"add" when args.size() == 1 or numbers.size() == 1:
			return _add_layer(numbers[0] if numbers.size() == 1 else count)
		"remove" when numbers.size() == 1:
			return _edit(
				"Remove layer", func(edit: LevelEdit) -> void: edit.remove_layer(numbers[0])
			)
		"move" when numbers.size() == 2:
			return _move_layer(numbers[0], numbers[1])
	return _pick_layer(args)


func _pick_layer(args: PackedStringArray) -> String:
	if args.size() != 1 or not args[0].is_valid_int():
		return _usage("layer")
	var layer: int = args[0].to_int()
	if layer < 0 or layer >= _session.level.layers.size():
		return _error("the level has layers 0 to %d" % (_session.level.layers.size() - 1))
	_session.active_layer = layer
	return _ok("layer %d" % layer)


func _add_layer(index: int) -> String:
	if _session.level.layers.size() >= LevelEdit.MAX_LAYERS:
		return _error("a level has at most %d layers" % LevelEdit.MAX_LAYERS)
	var reply: String = _edit("Add layer", func(edit: LevelEdit) -> void: edit.add_layer(index))
	_session.active_layer = index
	return reply


func _move_layer(from: int, to: int) -> String:
	var reply: String = _edit(
		"Move layer", func(edit: LevelEdit) -> void: edit.move_layer(from, to)
	)
	if reply == OK_REPLY:
		_session.active_layer = to
	return reply


func _fill(args: PackedStringArray) -> String:
	var has_walls: bool = args.size() != 5 or args[4] != "nowalls"
	var area: Rect2i = _area(args)
	if area.size == Vector2i.ZERO or args.size() > 5 or (args.size() == 5 and has_walls):
		return _usage("fill")
	var layer: int = _session.active_layer
	return _edit(
		"Fill area",
		func(edit: LevelEdit) -> void:
			LevelEditorAreaTool.fill(edit, _session.level, _session.tileset, layer, area, has_walls)
	)


func _erase(args: PackedStringArray) -> String:
	var area: Rect2i = _area(args)
	if area.size == Vector2i.ZERO or args.size() != 4:
		return _usage("erase")
	var layer: int = _session.active_layer
	return _edit(
		"Erase area", func(edit: LevelEdit) -> void: LevelEditorAreaTool.erase(edit, layer, area)
	)


func _place(args: PackedStringArray) -> String:
	var at: PackedInt32Array = _numbers(args, 1, 2)
	if at.is_empty() or args.size() > 5:
		return _usage("place")
	var tile: CourseTile = _session.tileset.find(args[0])
	if tile == null:
		return _error("there is no tile '%s'. Try: tiles" % args[0])
	var turns: int = 0
	var walls: int = 0
	for extra: String in args.slice(3):
		if extra.is_valid_int():
			turns = posmod(extra.to_int(), GridSide.TURNS)
		else:
			walls = _sides(extra)
	if walls < 0:
		return _error("walls are north, east, south and west joined by commas, or none")
	var not_carried: int = walls & ~tile.wall_sides_at(turns)
	if not_carried != 0:
		var sides: String = ", ".join(GridSide.names_of(not_carried))
		return _error("'%s' turned %d has no wall on: %s" % [tile.id, turns, sides])
	var layer: int = _session.active_layer
	var placed := LevelTile.new(tile.id, turns, walls)
	return _edit(
		"Place %s" % tile.id,
		func(edit: LevelEdit) -> void: edit.set_tile(layer, Vector2i(at[0], at[1]), placed)
	)


func _remove(args: PackedStringArray) -> String:
	var at: PackedInt32Array = _numbers(args, 0, 2)
	if at.is_empty() or args.size() != 2:
		return _usage("remove")
	var layer: int = _session.active_layer
	return _edit(
		"Remove tile",
		func(edit: LevelEdit) -> void: edit.set_tile(layer, Vector2i(at[0], at[1]), null)
	)


func _wall(args: PackedStringArray) -> String:
	var at: PackedInt32Array = _numbers(args, 0, 2)
	var side: int = GridSide.from_name(args[2]) if args.size() >= 3 else 0
	var wanted: String = args[3] if args.size() == 4 else ""
	if at.is_empty() or side == 0 or args.size() > 4 or not ["", "on", "off"].has(wanted):
		return _usage("wall")
	var cell := Vector2i(at[0], at[1])
	var layer: int = _session.active_layer
	var has_wall: bool = _has_wall(layer, cell, side)
	if (wanted == "on" and has_wall) or (wanted == "off" and not has_wall):
		return _ok("nothing changed")
	var reply: String = _edit(
		"Wall",
		func(edit: LevelEdit) -> void:
			LevelEditorPencilTool.switch_wall(
				edit, _session.level, _session.tileset, layer, cell, side
			)
	)
	if reply != OK_REPLY:
		return _error("no tile there can have a wall on that side")
	return reply


func _ground(args: PackedStringArray) -> String:
	if args.size() == 2 and args[0] == "depth" and args[1].is_valid_int():
		var steps: int = args[1].to_int()
		return _edit("Ground depth", func(edit: LevelEdit) -> void: edit.set_ground_depth(steps))
	var area: Rect2i = _area(args)
	var kind: String = args[4] if args.size() == 5 else ""
	if area.size == Vector2i.ZERO or not ["none", "solid"].has(kind):
		return _usage("ground")
	var is_solid: bool = kind == "solid"
	return _edit(
		"Solid ground" if is_solid else "No ground",
		func(edit: LevelEdit) -> void: LevelEditorGroundTool.set_area(edit, area, is_solid)
	)


func _ramp(args: PackedStringArray) -> String:
	var ramps: Array[LevelRamp] = _session.level.ramps
	var action: String = args[0] if not args.is_empty() else ""
	if action == "list" and args.size() == 1:
		var lines := PackedStringArray()
		for index: int in ramps.size():
			lines.append("%d: %s" % [index, _ramp_text(ramps[index])])
		return _ok("no ramps" if lines.is_empty() else "\n".join(lines))
	if action == "add" and args.size() >= 14 and args[7] == "to":
		return _add_ramp(args)
	var is_about_one: bool = (action == "set" or action == "remove") and args.size() >= 2
	var index: int = args[1].to_int() if is_about_one and args[1].is_valid_int() else -1
	if is_about_one and (index < 0 or index >= ramps.size()):
		return _error("there is no ramp %s: see ramp list" % args[1])
	if action == "remove" and args.size() == 2:
		return _edit("Remove ramp", func(edit: LevelEdit) -> void: edit.remove_ramp(index))
	if action == "set" and args.size() >= 3:
		var tuned: LevelRamp = ramps[index].duplicate()
		if _tune(tuned, args.slice(2)):
			return _edit("Tune ramp", func(edit: LevelEdit) -> void: edit.set_ramp(index, tuned))
	return _usage("ramp")


func _add_ramp(args: PackedStringArray) -> String:
	var from: LevelRampEnd = _ramp_end(args, 1)
	var to: LevelRampEnd = _ramp_end(args, 8)
	if from == null or to == null:
		return _usage("ramp")
	var ramp := LevelRamp.new(from, to)
	if not _tune(ramp, args.slice(14)):
		return _usage("ramp")
	if _session.level.ramps.size() >= LevelFile.MAX_RAMPS:
		return _error("a level has at most %d ramps" % LevelFile.MAX_RAMPS)
	if not ramp.fits(_session.level.layers.size()):
		return _error("the two ends of a ramp are at most %d tiles apart" % LevelRamp.MAX_REACH)
	return _edit("Add ramp", func(edit: LevelEdit) -> void: edit.add_ramp(ramp))


## The end of a ramp the six words of [param args] from [param from] give (a layer, two
## corners of a rectangle of tiles and a side), or null when they do not.
func _ramp_end(args: PackedStringArray, from: int) -> LevelRampEnd:
	var numbers: PackedInt32Array = _numbers(args, from, 5)
	var side: int = GridSide.from_name(args[from + 5]) if args.size() > from + 5 else 0
	if numbers.is_empty() or side == 0:
		return null
	var area: Rect2i = _area(args.slice(from + 1, from + 5))
	var limit: int = LevelFile.MAX_RAMP_SIDE
	var is_layer: bool = numbers[0] >= 0 and numbers[0] < _session.level.layers.size()
	if not is_layer or area.size == Vector2i.ZERO or area.size.x > limit or area.size.y > limit:
		return null
	return LevelRampEnd.new(numbers[0], area, side)


## Gives [param ramp] what each of [param options] says, written as curve=0.5, slope=1 or
## width=1.5. False when one of them is something else, is said twice, or is more or less
## than a ramp can have.
func _tune(ramp: LevelRamp, options: PackedStringArray) -> bool:
	var highest: Dictionary[String, float] = {
		"curve": LevelRamp.MAX_CURVE, "slope": 1.0, "width": ramp.widest()
	}
	var said: Dictionary[String, float] = {}
	for option: String in options:
		var parts: PackedStringArray = option.split("=")
		var is_known: bool = parts.size() == 2 and highest.has(parts[0])
		if not is_known or said.has(parts[0]) or not parts[1].is_valid_float():
			return false
		var lowest: float = LevelRamp.MIN_WIDTH if parts[0] == "width" else 0.0
		said[parts[0]] = parts[1].to_float()
		if said[parts[0]] < lowest or said[parts[0]] > highest[parts[0]]:
			return false
	ramp.curve = said.get("curve", ramp.curve)
	ramp.slope = said.get("slope", ramp.slope)
	ramp.width = said.get("width", ramp.width)
	ramp.tidy()
	return true


func _ramp_text(ramp: LevelRamp) -> String:
	var ends := PackedStringArray()
	for end: LevelRampEnd in [ramp.from, ramp.to]:
		var last: Vector2i = end.cells.end - Vector2i.ONE
		(
			ends
			. append(
				(
					"layer %d (%d, %d) to (%d, %d) %s"
					% [
						end.layer,
						end.cells.position.x,
						end.cells.position.y,
						last.x,
						last.y,
						GridSide.name_of(end.side),
					]
				)
			)
		)
	return (
		"%s -> %s, curve %.2f, slope %.2f, width %.2f"
		% [ends[0], ends[1], ramp.curve, ramp.slope, ramp.width]
	)


func _move(args: PackedStringArray) -> String:
	var by: PackedInt32Array = _numbers(args, 0, 2)
	if by.is_empty() or args.size() != 2:
		return _usage("move")
	return _slide(Vector2i(by[0], by[1]), "Move level")


func _centre(_args: PackedStringArray) -> String:
	var by: Vector2i = LevelEditorMoveTool.centre_offset(_session.level, _session.tileset)
	return _slide(by, "Centre level")


func _slide(by: Vector2i, label: String) -> String:
	var limit: int = LevelFile.MAX_COORDINATE
	if absi(by.x) > limit or absi(by.y) > limit:
		return _error("a level is moved by at most %d cells" % limit)
	return _edit(
		label, func(edit: LevelEdit) -> void: LevelEditorMoveTool.move(edit, _session.level, by)
	)


func _check(_args: PackedStringArray) -> String:
	var issues: Array[LevelIssue] = LevelChecks.run(_session.level, _session.tileset)
	if issues.is_empty():
		return _ok("the level can be played")
	var lines := PackedStringArray()
	for issue: LevelIssue in issues:
		var cells := PackedStringArray()
		for cell: Vector3i in issue.cells:
			cells.append("%d,%d,%d" % [cell.x, cell.y, cell.z])
		var line: String = (
			"%s%s: %s %s" % [ISSUE_PREFIX, issue.kind, issue.message, " ".join(cells)]
		)
		lines.append(line.strip_edges())
	return "\n".join(lines)


func _undo(_args: PackedStringArray) -> String:
	var label: String = _session.history.undo_label()
	return _ok("undid %s" % label) if _session.undo() else _error("there is nothing to undo")


func _redo(_args: PackedStringArray) -> String:
	var label: String = _session.history.redo_label()
	return _ok("did %s again" % label) if _session.redo() else _error("there is nothing to redo")


func _tiles(_args: PackedStringArray) -> String:
	var ids := PackedStringArray()
	for tile: CourseTile in _session.tileset.tiles:
		ids.append(tile.id)
	return _ok(" ".join(ids))


func _help(_args: PackedStringArray) -> String:
	return "\n".join(USAGE.values())


## Makes one edit of the level with [param change], which is given the edit, and keeps it
## in the history. Replies that nothing changed when the level is as it was.
func _edit(label: String, change: Callable) -> String:
	var edit: LevelEdit = _session.begin(label)
	change.call(edit)
	if edit.is_empty():
		return _ok("nothing changed")
	_session.commit(edit)
	return OK_REPLY


## The whole numbers in [param count] words of [param args] from [param from], or none of
## them when a word is missing or is not a whole number.
func _numbers(args: PackedStringArray, from: int, count: int) -> PackedInt32Array:
	var numbers := PackedInt32Array()
	if count <= 0 or args.size() < from + count:
		return numbers
	for index: int in range(from, from + count):
		if not args[index].is_valid_int():
			return PackedInt32Array()
		numbers.append(args[index].to_int())
	return numbers


## The rectangle of cells between the two corners the first four words of [param args]
## give, both included, or an empty one when they are not two cells or it is too large.
func _area(args: PackedStringArray) -> Rect2i:
	var corners: PackedInt32Array = _numbers(args, 0, 4)
	if corners.is_empty():
		return Rect2i()
	var area: Rect2i = LevelEditorTool.area_between(
		Vector2i(corners[0], corners[1]), Vector2i(corners[2], corners[3])
	)
	return area if area.get_area() <= MAX_AREA else Rect2i()


## The sides [param text] names, joined by commas, as GridSide flags: "none" is 0. -1 when
## a word is not a side.
func _sides(text: String) -> int:
	if text == "none":
		return 0
	var sides: int = 0
	for side_name: String in text.split(","):
		var side: int = GridSide.from_name(side_name)
		if side == 0:
			return -1
		sides |= side
	return sides


func _has_wall(layer: int, cell: Vector2i, side: int) -> bool:
	var here: LevelTile = _session.level.tile_at(layer, cell)
	var there: LevelTile = _session.level.tile_at(layer, cell + GridSide.offset(side))
	return (
		(here != null and here.walls & side != 0)
		or (there != null and there.walls & GridSide.opposite(side) != 0)
	)


## The file [param text] means: a path as it is, the file a level of that name is saved
## in, or the file of a level of that name wherever it is.
func _path_of(text: String) -> String:
	if text.contains("://") or FileAccess.file_exists(store.path_of(text)):
		return text if text.contains("://") else store.path_of(text)
	for entry: LevelStore.Entry in store.list():
		if entry.level.name.nocasecmp_to(text) == 0:
			return entry.path
	return store.path_of(text)


func _ok(detail: String = "") -> String:
	return OK_REPLY if detail.is_empty() else "%s: %s" % [OK_REPLY, detail]


func _error(reason: String) -> String:
	return ERROR_PREFIX + reason


func _usage(command: String) -> String:
	return _error("write it as: %s" % USAGE[command])
