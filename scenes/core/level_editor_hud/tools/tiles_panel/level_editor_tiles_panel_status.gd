class_name LevelEditorTilesPanelStatus
extends UiBrowserPanelStatus
## What the tiles panel of the level editor shows: the tile picked and how it is turned,
## the tiles starred, the words searched for and the category the tiles are kept to. The
## editor's HUD holds one for each of its panels; this one is the tiles'. EDIT-08, TILE-07,
## ARC-21.

## How many quarter turns the picked tile is turned.
@export_range(0, 3) var quarter_turns: int = 0:
	set(value):
		quarter_turns = value
		emit_changed()
