class_name UiDividedList
extends VBoxContainer
## A column that draws a hairline between its rows, in the faint ink of the theme it is
## drawn with. Rows that are hidden get no line. ARC-21.

## How thick the lines are.
@export_range(0.0, 4.0, 0.5, "suffix:px") var divider_width: float = 1.0:
	set(value):
		divider_width = value
		queue_redraw()


func _ready() -> void:
	sort_children.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var ink: Color = get_theme_color(UiThemeConfig.INK_FAINT, UiThemeConfig.INK)
	for line: Rect2 in get_divider_rects():
		draw_rect(line, ink)


## Returns where its lines are, in its own pixels: one in the middle of the gap between
## each two rows that show.
func get_divider_rects() -> Array[Rect2]:
	var lines: Array[Rect2] = []
	var above: Control = null
	for child: Node in get_children():
		var row: Control = child as Control
		if row == null or not row.visible:
			continue
		if above != null:
			var middle: float = (above.position.y + above.size.y + row.position.y) / 2.0
			lines.append(Rect2(0.0, middle - divider_width / 2.0, size.x, divider_width))
		above = row
	return lines
