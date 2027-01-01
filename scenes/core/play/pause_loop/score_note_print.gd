class_name ScoreNotePrint
extends PaperPrint
## What is written on the note behind the sheet of a pause: the best results of the level, one a
## row, each with its place, its score, its shots and its time. FLOW-09, SAVE-02, RULE-08.

const _SHOTS: StringName = &"menu.shots"

var _best: Array[LevelResult] = []

@onready var _rows: Control = %Rows


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		show_results(_best)


## Writes [param best], the best first. A row with no result stays empty.
func show_results(best: Array[LevelResult]) -> void:
	_best = best
	for place: int in _rows.get_child_count():
		var row: Control = _rows.get_child(place)
		row.visible = place < best.size()
		if row.visible:
			(row.get_node(^"Score") as Label).text = best[place].written_score()
			var shots: int = best[place].shots
			var words: String = tr_n(_SHOTS, _SHOTS, shots).format({count = shots})
			(row.get_node(^"Shots") as FittedLabel).write(words)
			(row.get_node(^"Time") as Label).text = ClockText.of(int(best[place].seconds))
	refresh()
