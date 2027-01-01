class_name LevelEditorGridConfig
extends EditableConfig
## The look of the level editor's grid, read by LevelEditorGrid. EDIT-02.

@export_group("Layer")
## How far above its layer the grid and the mark are drawn, so they show over the floors
## that stand there.
@export_range(0.0, 0.01, 0.0005, "suffix:m") var lift: float = 0.002

@export_group("Lines")
## Colour of the lines between cells.
@export var line_color: Color = Color("#23212d")
## Opacity of the lines: low, so the level stands out and not the grid.
@export_range(0.0, 1.0, 0.01) var line_opacity: float = 0.34
## Width of a line on the screen, at any zoom.
@export_range(0.5, 4.0, 0.1, "suffix:px") var line_width: float = 1.0

@export_group("Fade")
## How far past the area it covers the grid takes to fade out.
@export_range(0.05, 5.0, 0.05, "suffix:m") var fade_distance: float = 1.5
## How far from the edges of the screen all lines start to fade, as a share of its size: the
## controls stand there.
@export_range(0.0, 0.5, 0.01) var edge_fade: float = 0.25

@export_group("Frame")
## Opacity of the frame round the area, which shows where the layer lies and what it cuts.
@export_range(0.0, 1.0, 0.01) var frame_opacity: float = 0.6
## Width of the frame on the screen, at any zoom.
@export_range(0.5, 6.0, 0.1, "suffix:px") var frame_width: float = 2.5

@export_group("Glass")
## Colour of the pane of glass that lies under the layer, over what is below it.
@export var glass_color: Color = Color.WHITE
## Opacity of the glass. At 0 there is none.
@export_range(0.0, 1.0, 0.01) var glass_opacity: float = 0.3

@export_group("Highlight")
## Colour of the highlight on an empty cell.
@export var highlight_color: Color = Color("#23212d")
## Colour of the highlight on a cell that is taken.
@export var highlight_taken_color: Color = Color(1.0, 0.72, 0.38)
## Opacity of the outline of the highlight.
@export_range(0.0, 1.0, 0.01) var highlight_opacity: float = 0.9
## Opacity of the fill inside the outline.
@export_range(0.0, 1.0, 0.01) var highlight_fill_opacity: float = 0.16
## Width of the outline on the screen, at any zoom.
@export_range(0.5, 6.0, 0.1, "suffix:px") var highlight_width: float = 2.0
