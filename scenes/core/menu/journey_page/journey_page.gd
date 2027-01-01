class_name JourneyPage
extends NotebookPage
## The page of the Journey: a polaroid of the level the journey stands at, with its name, a sticker
## to start it or to go on, and one for a new journey, which has to be confirmed. What cancels that
## lies where the sticker was, so a second quick tap never drops a journey. It reads the journey it
## is set up with each time it opens, and says what was pressed. FRONT-02, FRONT-03, FRONT-06,
## MODE-02.

## The player wants to start the journey, or to go on with the one under way.
signal play_pressed
## The player wants a new journey in place of the one under way, and confirmed it.
signal journey_reset_confirmed

const _START: String = "menu.journey.start"
const _CONTINUE: String = "menu.journey.continue"

var _journey: Journey
var _level_picture_library: LevelPictureLibrary

@onready var _photo: PaperSheet = %Photo
@onready var _name: LabelPrint = %NamePrint
@onready var _play: LabelSticker = %Play
@onready var _new: PaperSticker = %New
## What shows in place of the two stickers over it while a new journey waits to be confirmed.
@onready var _journey_reset_confirmation: Node3D = %JourneyResetConfirmation
@onready var _confirm_journey_reset: PaperSticker = %ConfirmJourneyReset
@onready var _cancel_journey_reset: PaperSticker = %CancelJourneyReset


func _ready() -> void:
	super()
	_play.pressed.connect(play_pressed.emit)
	_new.pressed.connect(_show_journey_reset_confirmation)
	_confirm_journey_reset.pressed.connect(journey_reset_confirmed.emit)
	_cancel_journey_reset.pressed.connect(_hide_journey_reset_confirmation)
	_set_stickers_enabled(false)
	_hide_journey_reset_confirmation()


## Gives it the journey it is about, and the library of level pictures. It shows that
## of its level at once, so it is there before the page opens.
func set_up(journey: Journey, level_picture_library: LevelPictureLibrary) -> void:
	_journey = journey
	_level_picture_library = level_picture_library
	_refresh()


## Loads the picture of the level it is about, if its photo has none.
func load_level_picture() -> void:
	var level: Level = _journey.level() if _journey != null else null
	if level != null and _photo.picture == null:
		_show_level_picture(_level_picture_library.picture_of(level))


## Removes the level picture from its photo, so its memory is freed.
func unload_level_picture() -> void:
	_show_level_picture(null)


func open(delay: float, is_from_level: bool) -> void:
	super(delay, is_from_level)
	_refresh()
	_set_stickers_enabled(true)


func close(is_to_level: bool) -> void:
	super(is_to_level)
	_set_stickers_enabled(false)


## Shows where the journey stands now, with no confirmation left open.
func _refresh() -> void:
	_hide_journey_reset_confirmation()
	# The menu can run alone, with no journey.
	if _journey == null:
		return
	var level: Level = _journey.level()
	if level == null:
		push_error("JourneyPage: the Journey has no level to stand at.")
		return
	_name.word = level.name
	_show_level_picture(_level_picture_library.picture_of(level))
	_play.word = _CONTINUE if _journey.is_under_way() else _START


## Shows [param level_picture] on the photo, or an empty photo with null.
func _show_level_picture(level_picture: Texture2D) -> void:
	_photo.picture = level_picture
	_photo.refresh()


func _show_journey_reset_confirmation() -> void:
	_journey_reset_confirmation.show()
	_play.hide()
	_new.hide()


func _hide_journey_reset_confirmation() -> void:
	_journey_reset_confirmation.hide()
	_play.show()
	_new.visible = _journey != null and _journey.is_under_way()


func _set_stickers_enabled(is_enabled: bool) -> void:
	for sticker: PaperSticker in _stickers:
		sticker.is_enabled = is_enabled
