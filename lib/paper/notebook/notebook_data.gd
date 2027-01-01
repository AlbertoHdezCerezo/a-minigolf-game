class_name NotebookData
extends Resource
## What makes one notebook different from another: its colours, its pen, where its label is and
## how straight it lies. Lengths are design pixels, angles degrees. FRONT-02, FRONT-06.

@export_group("Cover")
## The cover's colour in the corner that gets the light, in the middle, and in the deep corner.
@export var light_tone: Color = Color.WHITE
@export var middle_tone: Color = Color.WHITE
@export var deep_tone: Color = Color.WHITE
## The colour of the boards' edges.
@export var edge_color: Color = Color.WHITE

@export_group("Label")
@export var label_size: Vector2 = Vector2(134.0, 40.0)
## Where the label's top left corner is, from that of the cover.
@export var label_place: Vector2 = Vector2(22.0, 25.0)
@export_range(-20.0, 20.0, 0.1) var label_turn: float = 0.0
## The corner that peels, how far and how high, as shares of a sticker's.
@export var label_corner: Corner = CORNER_TOP_RIGHT
@export_range(0.0, 2.0, 0.05) var label_reach_share: float = 0.9
@export_range(0.0, 2.0, 0.05) var label_height_share: float = 0.8

@export_group("Page")
## How much of the page's corner stands up, as a share of the usual: less for a page with something
## in that corner, which has to lie flat there.
@export_range(0.05, 1.0, 0.05) var page_curl_share: float = 1.0

@export_group("Wire")
@export var pen: PenData

@export_group("Place")
## How far right of the middle it lies, and how it is turned, closed and open.
@export var shift: float = 0.0
@export_range(-20.0, 20.0, 0.01) var closed_turn: float = 0.0
@export_range(-20.0, 20.0, 0.01) var open_turn: float = 0.0
