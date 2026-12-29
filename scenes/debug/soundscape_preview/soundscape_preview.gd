extends Control
## Plays the soundscapes of the game, to listen to them and to tune them (ARC-36, SND-01,
## SND-03). Pick one and it fades in. Change its file in any editor and save it, and it fades
## into what the file says now; a file with a mistake says what is wrong and changes nothing.
## The knock is one of the ball's, to hear whether it reads over the rest, and a slider turns
## each bus down. Run it from the editor, or with:
##
## godot --path . res://scenes/debug/soundscape_preview/soundscape_preview.tscn

const SILENCE: String = "Silence"

## Where the soundscapes are.
@export_dir var directory: String = "res://resources/core/soundscapes"
## The sound the button plays, and how strong its contact is, from 0 to 1.
@export var knock: ContactSound
@export_range(0.0, 1.0, 0.05) var knock_strength: float = 0.5

var _library: FileLibrary
var _ids: Array[StringName] = []
## The file that plays, and what it said when it was read last; empty when nothing plays.
var _path: String
var _text: String

@onready var _root: UiRoot = %Root
@onready var _player: SoundscapePlayer = %SoundscapePlayer
@onready var _choice: UiChoice = %Choice
## What plays, or what is wrong with its file.
@onready var _status: Label = %Status
@onready var _knock_button: UiButton = %Knock
@onready var _knock_player: ContactSoundPlayer = %KnockPlayer
@onready var _file_check: Timer = %FileCheck
@onready var _nature: UiSlider = %Nature
@onready var _music: UiSlider = %Music
@onready var _effects: UiSlider = %Effects


func _ready() -> void:
	_root.settings = UiSettings.new()
	_library = FileLibrary.new(Soundscape.store, PackedStringArray([directory]))
	_ids = _library.ids()
	var options: PackedStringArray = [SILENCE]
	for id: StringName in _ids:
		options.append(String(id).capitalize())
	_choice.options = options
	_choice.picked.connect(_on_choice_picked)
	_knock_button.pressed.connect(_on_knock_pressed)
	_file_check.timeout.connect(_on_file_check_timeout)
	_nature.value_changed.connect(_set_bus_volume.bind(RecordingLayerPlayer.BUS))
	_music.value_changed.connect(_set_bus_volume.bind(MusicLayerPlayer.BUS))
	_effects.value_changed.connect(_set_bus_volume.bind(ContactSoundPlayer.BUS))


func _read_file() -> void:
	_text = Soundscape.store.text_at(_path)
	# Read from its text it has no id, so the player takes each reading as another soundscape
	# and fades into it.
	var parsed: Parsed = Soundscape.store.read(_text)
	if parsed.value == null:
		_status.text = parsed.error
		return
	var soundscape: Soundscape = parsed.value
	_status.text = "Playing: %s" % soundscape.resource_name
	_player.play(soundscape)


func _set_bus_volume(volume: float, bus: StringName) -> void:
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), volume)


func _on_choice_picked(index: int) -> void:
	if index == 0:
		_path = ""
		_status.text = ""
		_player.play(null)
		return
	_path = _library.path_of(_ids[index - 1])
	_read_file()


func _on_knock_pressed() -> void:
	_knock_player.burst(knock, knock_strength)


func _on_file_check_timeout() -> void:
	if not _path.is_empty() and Soundscape.store.text_at(_path) != _text:
		_read_file()
