class_name LevelNotePrint
extends PaperPrint
## What is written on the note of a level: its name, underlined, and its three best results, each
## with its score, its shots and its time, or why there are none. FRONT-04, RULE-08.

const _SHOTS: StringName = &"menu.shots"
## The underline is this much longer than the name.
const _UNDERLINE_EXTRA: float = 6.0

var _listing: LevelListing

@onready var _name: Label = %Name
@onready var _underline: TextureRect = %Underline
@onready var _message: FittedLabel = %Message
@onready var _results: Control = %Results


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _listing:
		show_level(_listing)


## Writes the note of [param listing].
func show_level(listing: LevelListing) -> void:
	_listing = listing
	_name.text = listing.level.name
	_underline.size.x = _name.get_minimum_size().x + _UNDERLINE_EXTRA
	_message.visible = listing.best.is_empty() or not listing.is_open()
	_results.visible = not _message.visible
	_message.write("menu.single_hole.no_scores" if listing.is_open() else "menu.single_hole.locked")
	for row: int in _results.get_child_count():
		var result: Control = _results.get_child(row)
		result.visible = row < listing.best.size()
		if result.visible:
			(result.get_node(^"Score") as Label).text = listing.best[row].written_score()
			var shots: int = listing.best[row].shots
			var words: String = tr_n(_SHOTS, _SHOTS, shots).format({count = shots})
			(result.get_node(^"Shots") as FittedLabel).write(words)
			(result.get_node(^"Time") as Label).text = ClockText.of(
				floori(listing.best[row].seconds)
			)
	refresh()
