class_name LevelGameHudConfig
extends EditableConfig
## The look of the level game HUD: its inks, its glass, its place on the screen and how its
## digits change, read by LevelGameHud, and the look of its gesture guide, read by GestureGuide.
## Sizes are in pixels of the game's viewport. HUD-01, HUD-02, HUD-03, ART-01.

## What the zoom is written in: 100 for the whole hole.
const PERCENT: float = 100.0
## How far around a glass the screen is copied for it, in pixels for each pixel of blur. The
## blur reads outside the glass, and the smaller copies of the screen it reads from are only
## right well inside what was copied.
const BLUR_REACH: float = 8.0

@export_group("Ink")
## Colour of the icons and the numbers over a dark background.
@export var light_ink: Color = Color.WHITE
## Colour of the icons and the numbers over a light background.
@export var dark_ink: Color = Color("#23283F")
## Colour of the holed mark over a dark background.
@export var light_accent: Color = Color("#FF7A52")
## Colour of the holed mark over a light background.
@export var dark_accent: Color = Color("#A64B00")
## A background brighter than this gets the dark ink.
@export_range(0.0, 1.0, 0.01) var light_background_luminance: float = 0.5
## Opacity of the line between the shots and the time.
@export_range(0.0, 1.0, 0.01) var divider_opacity: float = 0.22
## Opacity of the clock icon, so the numbers stand out next to it.
@export_range(0.0, 1.0, 0.01) var clock_opacity: float = 0.75
## Opacity of the time while it waits for the first shot.
@export_range(0.0, 1.0, 0.01) var waiting_time_opacity: float = 0.6

@export_group("Glass")
## How much the pill blurs what is behind it: 0 is clear glass. Each step doubles the blur.
@export_range(0.0, 6.0, 0.1) var blur: float = 3.0
## How vivid the colours behind the pill are: 1 leaves them as they are.
@export_range(0.0, 3.0, 0.05) var saturation: float = 1.8
## How much the glass is tinted, with the ink it does not write in.
@export_range(0.0, 1.0, 0.01) var tint_opacity: float = 0.04
## Opacity of the hairline around the pill, in the ink's colour.
@export_range(0.0, 1.0, 0.01) var rim_opacity: float = 0.35
## Width of the hairline around the pill.
@export_range(0.0, 4.0, 0.1, "suffix:px") var rim_width: float = 1.0

@export_group("Place")
## Space between the pill and the left edge of the safe area, and the least space between the
## pill and the top of the screen.
@export_range(0.0, 64.0, 1.0, "suffix:px") var margin: float = 16.0
## Space between the pill and the top of the safe area, under a Dynamic Island.
@export_range(0.0, 64.0, 1.0, "suffix:px") var safe_area_gap: float = 4.0

@export_group("Digits")
## Time a digit takes to change: the old one slides up and out, the new one in from below.
## Under a second, so a second of the time lands before the next one comes.
@export_range(0.0, 0.9, 0.01, "suffix:s") var slide_time: float = 0.5

@export_group("Zoom")
## Space between the pill and the zoom's own glass.
@export_range(0.0, 32.0, 1.0, "suffix:px") var zoom_gap: float = 8.0
## The zoom is shown to the nearest of these, so its number is steady in a pinch.
@export_range(1, 50, 1, "suffix:%") var zoom_step: int = 5
## Time the zoom takes to fade in when the view zooms in, and out at the whole hole.
@export_range(0.0, 1.0, 0.01, "suffix:s") var zoom_fade_time: float = 0.25
## Opacity of the zoom's icon and number, so they stay quieter than the pill's.
@export_range(0.0, 1.0, 0.01) var zoom_opacity: float = 0.75

@export_group("Guide")
## Opacity of the help button's mark at rest, so it is as quiet as the pill's clock. Under
## the pointer or a finger it is solid, and so is the button's rim.
@export_range(0.0, 1.0, 0.01) var guide_button_opacity: float = 0.75
## Time the help button takes to light up under the pointer or a finger, and to go back.
@export_range(0.0, 1.0, 0.01, "suffix:s") var guide_light_time: float = 0.18
## Space between the help button and the card under it.
@export_range(0.0, 32.0, 1.0, "suffix:px") var guide_gap: float = 8.0
## The tint over the card's glass; its alpha says how much. Dark, so the text stands out.
@export var guide_tint: Color = Color(0.0, 0.0, 0.0, 0.55)
## Colour of the hairline around the card.
@export var guide_rim: Color = Color.WHITE
## Colour of the card's pictures and text.
@export var guide_ink: Color = Color.WHITE
## How round the card's corners are.
@export_range(0.0, 32.0, 1.0, "suffix:px") var guide_corner_radius: float = 16.0
## Opacity of the line between two rows of the card.
@export_range(0.0, 1.0, 0.01) var guide_divider_opacity: float = 0.2
## Size of the card's text.
@export_range(8, 24, 1, "suffix:px") var guide_text_size: int = 13
## Time the card takes to slide in from the right edge of the screen, and to slide back out.
@export_range(0.0, 1.0, 0.01, "suffix:s") var guide_reveal_time: float = 0.32
## Time the card's pictures take to play their gesture once.
@export_range(1.0, 10.0, 0.1, "suffix:s") var guide_loop_time: float = 4.0


## Returns the colour to write in over [param background].
func ink_on(background: Color) -> Color:
	return dark_ink if _is_light(background) else light_ink


## Returns the colour of the holed mark over [param background].
func accent_on(background: Color) -> Color:
	return dark_accent if _is_light(background) else light_accent


## Returns [param zoom], where 1 is the whole hole, as a percentage: 100 for the whole hole,
## and above it to the nearest [member zoom_step].
func zoom_percent(zoom: float) -> int:
	var whole_hole: int = roundi(PERCENT)
	return whole_hole + roundi((zoom * PERCENT - whole_hole) / zoom_step) * zoom_step


## Returns the tint of the glass over [param background]: the ink not written in, faint.
func tint_on(background: Color) -> Color:
	return Color(light_ink if _is_light(background) else dark_ink, tint_opacity)


## Returns how far around a glass the screen is copied for its blur.
func get_blur_reach() -> float:
	return pow(2.0, blur) * BLUR_REACH


func _is_light(background: Color) -> bool:
	return background.get_luminance() > light_background_luminance
