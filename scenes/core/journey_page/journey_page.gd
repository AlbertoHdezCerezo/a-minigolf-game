class_name JourneyPage
extends NotebookPage
## What lies on the page of the Journey: a polaroid of the level the journey stands at, with its
## name, a sticker to start it or to go on, and one for a new journey, which asks first. What
## refuses lies where that one was, so a second quick tap never drops a journey. It shows what it is
## given and says what was pressed. FRONT-02, FRONT-03, FRONT-06, MODE-02.

## The player wants to start the journey, or to go on with the one under way.
signal play_pressed
## The player wants a new journey in place of the one under way, and was asked.
signal new_journey_confirmed

const _START: String = "menu.journey.start"
const _CONTINUE: String = "menu.journey.continue"

var _is_under_way: bool = false

@onready var _photo: PaperSheet = %Photo
@onready var _name: LabelPrint = %NamePrint
@onready var _play_print: LabelPrint = %PlayPrint
@onready var _play: PaperSticker = %Play
@onready var _new: PaperSticker = %New
## What shows while it asks, in place of the two stickers over it.
@onready var _question: Node3D = %Question
@onready var _confirm: PaperSticker = %Confirm
@onready var _refuse: PaperSticker = %Refuse


func _ready() -> void:
	super()
	_play.pressed.connect(play_pressed.emit)
	_new.pressed.connect(_ask.bind(true))
	_confirm.pressed.connect(new_journey_confirmed.emit)
	_refuse.pressed.connect(_ask.bind(false))
	_set_stickers_enabled(false)
	_ask(false)


## Shows the level called [param level_name] with [param picture], and what can be done from there:
## only to start, or, with a journey under way, to go on or to begin a new one.
func show_level(level_name: String, picture: Texture2D, is_under_way: bool) -> void:
	_is_under_way = is_under_way
	_name.word = level_name
	_photo.picture = picture
	_play_print.word = _CONTINUE if is_under_way else _START
	_ask(false)


## A question left open is not there the next time.
func come(later: float, is_from_level: bool) -> void:
	super(later, is_from_level)
	_ask(false)
	_set_stickers_enabled(true)


func leave(is_to_level: bool) -> void:
	super(is_to_level)
	_set_stickers_enabled(false)


func _ask(is_asking: bool) -> void:
	_question.visible = is_asking
	_play.visible = not is_asking
	_new.visible = not is_asking and _is_under_way


func _set_stickers_enabled(is_enabled: bool) -> void:
	for sticker: PaperSticker in _stickers:
		sticker.is_enabled = is_enabled
