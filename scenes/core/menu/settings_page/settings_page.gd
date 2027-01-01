class_name SettingsPage
extends NotebookPage
## What lies on the page of the settings: a bar of stickers for how loud each kind of sound is. It
## shows what the player chose each time it opens, and keeps each change at once. FRONT-09, SND-05,
## SAVE-04, ARC-42.

## The player made [param sound] as loud as [param volume], from [param before]. It already is.
signal volume_picked(sound: PlayerSettings.Sound, volume: int, before: int)

@onready var _bars: Dictionary[PlayerSettings.Sound, StickerBar] = {
	PlayerSettings.Sound.EFFECTS: %Effects,
	PlayerSettings.Sound.NATURE: %Nature,
	PlayerSettings.Sound.MUSIC: %Music,
}


func _ready() -> void:
	super()
	for sound: PlayerSettings.Sound in _bars:
		_bars[sound].value_changed.connect(_on_bar_value_changed.bind(sound))
		_bars[sound].touched.connect(touched.emit)
		_bars[sound].let_go.connect(let_go.emit)
	_refresh()


func open(delay: float, is_from_level: bool) -> void:
	super(delay, is_from_level)
	_refresh()
	_set_bars_enabled(true)


func close(is_to_level: bool) -> void:
	super(is_to_level)
	_set_bars_enabled(false)


func step(delta: float) -> void:
	for sound: PlayerSettings.Sound in _bars:
		_bars[sound].step(delta)


func is_moving() -> bool:
	for sound: PlayerSettings.Sound in _bars:
		if _bars[sound].is_moving():
			return true
	return false


func _refresh() -> void:
	for sound: PlayerSettings.Sound in _bars:
		_bars[sound].put(Settings.saved.get_volume(sound))


func _set_bars_enabled(is_enabled: bool) -> void:
	for bar: StickerBar in _bars.values():
		bar.is_enabled = is_enabled


func _on_bar_value_changed(volume: int, sound: PlayerSettings.Sound) -> void:
	var before: int = Settings.saved.get_volume(sound)
	Settings.saved.set_volume(sound, volume)
	volume_picked.emit(sound, volume, before)
