class_name ColourPaletteStore
extends FileStore
## Palette files on the disk: [ColourPalette] keeps one as its store. What a palette file
## says is [ColourPaletteFormat]'s business. EDIT-13.

## The largest file that is read, in bytes: a real palette file is a sixtieth of it.
const MAX_FILE_BYTES: int = 1 << 16


func _init() -> void:
	super(ColourPaletteFormat.new(), MAX_FILE_BYTES)
