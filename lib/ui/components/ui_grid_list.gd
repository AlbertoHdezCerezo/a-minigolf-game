class_name UiGridList
extends Container
## A grid of things to pick one from: tiles, levels, biomes. Its children are its cells,
## and it owns which one is picked, so no two are. It fits as many columns as its width
## allows, or the number it is given. A hidden cell takes no place, so filtering hides
## cells and does not make them again. With no cell showing it shows a note. A cell picked
## from code is shown and says nothing. ARC-21.

## The player picked the cell at [param index], counted among its children.
signal picked(index: int)

## How many columns it has: 0 is as many as fit its width.
@export_range(0, 24, 1) var columns: int = 0:
	set(value):
		columns = value
		_refresh()
## The size of each cell.
@export var cell_size: Vector2 = Vector2(48.0, 48.0):
	set(value):
		cell_size = value
		_refresh()
## The space between cells.
@export_range(0, 32, 1, "suffix:px") var gap: int = 6:
	set(value):
		gap = value
		_refresh()
## The cell that is picked, counted among its children, or -1 for none.
@export var picked_index: int = -1:
	set(value):
		picked_index = value
		_show_picked()
## What it says while no cell shows.
@export var empty_note: String = "":
	set(value):
		empty_note = value
		queue_redraw()


func _ready() -> void:
	child_entered_tree.connect(_on_child_entered_tree)
	child_exiting_tree.connect(_on_child_exiting_tree)
	for cell: UiPressable in get_cells():
		_follow(cell, true)
	_show_picked()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_SORT_CHILDREN:
			_place_cells()
		NOTIFICATION_THEME_CHANGED:
			queue_redraw()
		_:
			pass


func _get_minimum_size() -> Vector2:
	var shown: int = _shown_cells().size()
	var across: int = columns if columns > 0 else 1
	var rows: int = ceili(shown / float(get_column_count())) if shown > 0 else 1
	return Vector2(across * cell_size.x + (across - 1) * gap, rows * cell_size.y + (rows - 1) * gap)


func _draw() -> void:
	if empty_note.is_empty() or not _shown_cells().is_empty():
		return
	var font: Font = get_theme_font(UiThemeConfig.FONT, UiThemeConfig.CAPTION)
	var font_size: int = get_theme_font_size(UiThemeConfig.FONT_SIZE, UiThemeConfig.CAPTION)
	var ink: Color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_QUIET)
	var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(
		font,
		Vector2(0.0, baseline),
		empty_note,
		HORIZONTAL_ALIGNMENT_CENTER,
		size.x,
		font_size,
		ink
	)


## Returns its cells: its children that can be pressed, hidden ones too.
func get_cells() -> Array[UiPressable]:
	var cells: Array[UiPressable] = []
	for child: Node in get_children():
		if child is UiPressable:
			cells.append(child as UiPressable)
	return cells


## Returns how many columns it lays its cells in at the width it has.
func get_column_count() -> int:
	if columns > 0:
		return columns
	return maxi(floori((size.x + gap) / (cell_size.x + gap)), 1)


func _shown_cells() -> Array[UiPressable]:
	return get_cells().filter(func(cell: UiPressable) -> bool: return cell.visible)


func _refresh() -> void:
	update_minimum_size()
	queue_sort()
	queue_redraw()


func _place_cells() -> void:
	var across: int = get_column_count()
	var shown: Array[UiPressable] = _shown_cells()
	for index: int in shown.size():
		var place := Vector2(index % across, index / across) * (cell_size + Vector2(gap, gap))
		fit_child_in_rect(shown[index], Rect2(place, cell_size))
	update_minimum_size()
	queue_redraw()


func _show_picked() -> void:
	if not is_node_ready():
		return
	var cells: Array[UiPressable] = get_cells()
	for index: int in cells.size():
		cells[index].is_on = index == picked_index


func _follow(cell: UiPressable, is_on: bool) -> void:
	var handlers: Dictionary[Signal, Callable] = {
		cell.pressed: _on_cell_pressed.bind(cell),
		cell.visibility_changed: _refresh,
	}
	for event: Signal in handlers:
		if is_on and not event.is_connected(handlers[event]):
			event.connect(handlers[event])
		elif not is_on and event.is_connected(handlers[event]):
			event.disconnect(handlers[event])


func _on_child_entered_tree(child: Node) -> void:
	if child is UiPressable:
		_follow(child as UiPressable, true)
		_show_picked.call_deferred()


func _on_child_exiting_tree(child: Node) -> void:
	if child is UiPressable:
		_follow(child as UiPressable, false)
		_show_picked.call_deferred()


func _on_cell_pressed(cell: UiPressable) -> void:
	var index: int = get_cells().find(cell)
	if index == picked_index:
		return
	picked_index = index
	picked.emit(index)
