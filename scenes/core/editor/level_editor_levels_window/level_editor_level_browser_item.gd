class_name LevelEditorLevelBrowserItem
extends UiBrowserItem
## A level, as the window of the levels lists it: called by its name, and noted by when it
## was last saved, or that it comes with the game, and whether it is the one on screen. It
## can be copied, and deleted when it is saved on this device. Its picture is drawn for it
## by whoever lists it, and changed in place. EDIT-18, ARC-21.

const UNTITLED: StringName = &"editor.tabs.untitled"
const OF_THE_GAME: StringName = &"editor.levels.of_the_game"
const OPEN_OF_THE_GAME: StringName = &"editor.levels.open_of_the_game"
const SAVED: StringName = &"editor.levels.saved"
const OPEN_SAVED: StringName = &"editor.levels.open_saved"
## How a date of this year is written, with its parts in the gaps, and one of another year.
const WHEN: StringName = &"editor.levels.when"
const WHEN_PAST_YEAR: StringName = &"editor.levels.when_past_year"
const MONTHS: Array[StringName] = [
	&"editor.months.jan",
	&"editor.months.feb",
	&"editor.months.mar",
	&"editor.months.apr",
	&"editor.months.may",
	&"editor.months.jun",
	&"editor.months.jul",
	&"editor.months.aug",
	&"editor.months.sep",
	&"editor.months.oct",
	&"editor.months.nov",
	&"editor.months.dec",
]
const SECONDS_IN_A_MINUTE: int = 60

## The level it lists, as its file has it.
var hole: HoleData
## When it was last saved on this device, in seconds since 1970, or 0 for one of the game's.
var saved_at: int = 0

## What its picture shows: when the level was saved, and the values of its biome.
var _drawn_saved_at: int = 0
var _drawn_biome: Dictionary = {}


func _init(of_id: StringName) -> void:
	id = of_id
	# Clear until its own is drawn: one with nothing in it shows as an error.
	picture = ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))


## Shows [param level], last saved at [param last_saved_at], which is the one on screen or
## not, and has changes not saved or not.
func show_level(level: HoleData, last_saved_at: int, is_shown: bool, has_changes: bool) -> void:
	hole = level
	saved_at = last_saved_at
	title = tr(UNTITLED) if level.name.is_empty() else level.name
	is_changed = has_changes
	can_be_copied = true
	# What comes with the game stays.
	can_be_deleted = saved_at != 0
	if saved_at == 0:
		note = tr(OPEN_OF_THE_GAME if is_shown else OF_THE_GAME)
	else:
		note = tr(OPEN_SAVED if is_shown else SAVED).format({when = _when(saved_at)})


## Whether its level was saved since its picture was drawn, or [param biome], the one it
## shows in, is not as it was then.
func needs_picture(biome: BiomeConfig) -> bool:
	return saved_at != _drawn_saved_at or BiomeFormat.values_of(biome) != _drawn_biome


## Takes [param image], its level under [param biome], as its picture. Given none, where
## nothing is drawn, it keeps the one it has.
func show_picture(image: Image, biome: BiomeConfig) -> void:
	if image == null or image.is_empty():
		return
	(picture as ImageTexture).set_image(image)
	_drawn_saved_at = saved_at
	_drawn_biome = BiomeFormat.values_of(biome)


## Returns [param time] in words, by the clock of this device as it is set now: a time from
## before the clocks changed is an hour off, as the engine does not say how they were then.
func _when(time: int) -> String:
	var minutes_ahead: int = Time.get_time_zone_from_system().bias
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(
		time + minutes_ahead * SECONDS_IN_A_MINUTE
	)
	var month: int = date.month
	var is_this_year: bool = date.year == Time.get_date_dict_from_system().year
	return (
		tr(WHEN if is_this_year else WHEN_PAST_YEAR)
		. format(
			{
				day = date.day,
				month = tr(MONTHS[month - 1]),
				year = date.year,
				hour = "%02d" % date.hour,
				minute = "%02d" % date.minute,
			}
		)
	)
