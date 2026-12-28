class_name UiNameRow
extends Container
## A row for a name and what follows it: a pencil, a tag. A label that cuts its words
## short is as wide as its words, so what comes next sits right after it, and it never
## asks for room: with less room than its words need, it is the one cut. What is told to
## expand shares the room that is left. ARC-21.

## The space between two of its parts.
@export_range(0, 24, 1, "suffix:px") var gap: int = 4:
	set(value):
		gap = value
		update_minimum_size()
		queue_sort()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_place()


func _get_minimum_size() -> Vector2:
	var needed := Vector2.ZERO
	var shown: int = 0
	for child: Node in get_children():
		var part: Control = child as Control
		if part == null or not part.visible:
			continue
		var least: Vector2 = part.get_combined_minimum_size()
		if not _is_cut_short(part):
			needed.x += least.x
		needed.y = maxf(needed.y, least.y)
		shown += 1
	needed.x += gap * maxi(shown - 1, 0)
	return needed


## Whether [param part] is a label that cuts its words short.
func _is_cut_short(part: Control) -> bool:
	var label: Label = part as Label
	return label != null and label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING


## Returns how wide the words of [param label] are, all of them.
func _words_width(label: Label) -> float:
	var font: Font = label.get_theme_font(UiThemeConfig.FONT)
	var font_size: int = label.get_theme_font_size(UiThemeConfig.FONT_SIZE)
	return ceilf(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)


func _place() -> void:
	var parts: Array[Control] = []
	var spare: float = size.x
	var expanding: int = 0
	for child: Node in get_children():
		var part: Control = child as Control
		if part == null or not part.visible:
			continue
		parts.append(part)
		if not _is_cut_short(part):
			spare -= part.get_combined_minimum_size().x
		if part.size_flags_horizontal & SIZE_EXPAND:
			expanding += 1
	spare = maxf(spare - gap * maxi(parts.size() - 1, 0), 0.0)
	var widths: Array[float] = []
	for part: Control in parts:
		var width: float = part.get_combined_minimum_size().x
		if _is_cut_short(part):
			width = minf(_words_width(part as Label), spare)
			spare -= width
		widths.append(width)
	var x: float = 0.0
	for index: int in parts.size():
		var part: Control = parts[index]
		var width: float = widths[index]
		if part.size_flags_horizontal & SIZE_EXPAND:
			width += spare / expanding
		var height: float = size.y
		if not part.size_flags_vertical & SIZE_FILL:
			height = part.get_combined_minimum_size().y
		fit_child_in_rect(part, Rect2(x, (size.y - height) / 2.0, width, height))
		x += width + gap
