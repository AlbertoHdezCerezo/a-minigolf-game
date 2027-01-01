class_name GameLanguage
extends Node
## Keeps the game in the language the settings say, from its start and whenever the player picks
## another. Every text then changes by itself. PLAT-12, ARC-42.


func _ready() -> void:
	Settings.saved.language_changed.connect(_apply)
	_apply()


func _apply() -> void:
	TranslationServer.set_locale(Settings.language())
