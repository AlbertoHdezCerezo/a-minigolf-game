class_name LevelEditorGridConfig
extends EditableConfig
## The look of the level editor's grid, read by LevelEditorGrid. EDIT-02.

@export_group("Lines")
## Colour of the lines between cells.
@export var line_color: Color = Color.WHITE
## Opacity of the lines: low, so the level stands out and not the grid.
@export_range(0.0, 1.0, 0.01) var line_opacity: float = 0.16
## Width of a line on the screen, at any zoom.
@export_range(0.5, 4.0, 0.1, "suffix:px") var line_width: float = 1.0
## How far above its layer the grid is drawn, so it shows over the floors that stand there.
@export_range(0.0, 0.01, 0.0005, "suffix:m") var lift: float = 0.002

@export_group("Fade")
## How far past the area it covers the grid takes to fade out.
@export_range(0.0, 5.0, 0.05, "suffix:m") var fade_distance: float = 1.5

@export_group("Highlight")
## Colour that fills the highlighted cell.
@export var highlight_color: Color = Color.WHITE
## Opacity of the highlighted cell.
@export_range(0.0, 1.0, 0.01) var highlight_opacity: float = 0.3
