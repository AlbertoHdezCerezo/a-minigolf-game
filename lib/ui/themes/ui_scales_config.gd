class_name UiScalesConfig
extends EditableConfig
## The scales a UI is measured in: a few steps of text size, space, corner radius and time,
## so nothing in it carries a number of its own. Roles and surfaces name a step, never a
## value. ARC-20.

## The steps of the text sizes.
enum TextSize { XS, SM, MD, LG, XL }
## The steps of the spaces: paddings and gaps.
enum Space { XS, SM, MD, LG, XL }
## The steps of the corner radii. FULL rounds a box into a pill.
enum Radius { SM, MD, FULL }
## The steps of the times of the UI's motion.
enum Duration { FAST, NORMAL, SLOW }
## The steps of the heights of a control: a button, a field, a row.
enum ControlSize { SM, MD, LG }

## A radius larger than any box, so its short sides become half circles.
const FULL_RADIUS: float = 10000.0

@export_group("Type")
## The font every text is written in. A variable font, so each role picks its weight.
@export var font: Font
## The smallest text: a caption.
@export_range(6, 64, 1, "suffix:px") var text_xs: int = 11
## Text to read: a body line.
@export_range(6, 64, 1, "suffix:px") var text_sm: int = 13
## Text that stands out a little: a number.
@export_range(6, 64, 1, "suffix:px") var text_md: int = 15
## A heading.
@export_range(6, 64, 1, "suffix:px") var text_lg: int = 20
## The largest text: a result.
@export_range(6, 64, 1, "suffix:px") var text_xl: int = 28

@export_group("Space")
## The smallest space: between an icon and its number.
@export_range(0, 64, 1, "suffix:px") var space_xs: int = 4
## A small space: above and below the content of a pill.
@export_range(0, 64, 1, "suffix:px") var space_sm: int = 6
## The usual space: left and right of the content of a pill.
@export_range(0, 64, 1, "suffix:px") var space_md: int = 10
## A large space: around a group.
@export_range(0, 64, 1, "suffix:px") var space_lg: int = 16
## The largest space: between groups.
@export_range(0, 64, 1, "suffix:px") var space_xl: int = 24

@export_group("Shape")
## A slightly round corner.
@export_range(0.0, 64.0, 1.0, "suffix:px") var radius_sm: float = 8.0
## A round corner: a card.
@export_range(0.0, 64.0, 1.0, "suffix:px") var radius_md: float = 16.0

@export_group("Control")
## A small control: one inside another, a chip.
@export_range(8, 96, 1, "suffix:px") var control_sm: int = 24
## A control.
@export_range(8, 96, 1, "suffix:px") var control_md: int = 32
## A large control: a tool, the one action of a screen.
@export_range(8, 96, 1, "suffix:px") var control_lg: int = 40

@export_group("Motion")
## A quick answer: a button lighting up.
@export_range(0.0, 2.0, 0.01, "suffix:s") var duration_fast: float = 0.18
## Something coming or going: a card.
@export_range(0.0, 2.0, 0.01, "suffix:s") var duration_normal: float = 0.32
## A slow change: a counter rolling.
@export_range(0.0, 2.0, 0.01, "suffix:s") var duration_slow: float = 0.5


## Returns the text size of [param step], in pixels.
func text_size(step: TextSize) -> int:
	match step:
		TextSize.XS:
			return text_xs
		TextSize.SM:
			return text_sm
		TextSize.MD:
			return text_md
		TextSize.LG:
			return text_lg
		_:
			return text_xl


## Returns the space of [param step], in pixels.
func space(step: Space) -> int:
	match step:
		Space.XS:
			return space_xs
		Space.SM:
			return space_sm
		Space.MD:
			return space_md
		Space.LG:
			return space_lg
		_:
			return space_xl


## Returns the corner radius of [param step], in pixels.
func radius(step: Radius) -> float:
	match step:
		Radius.SM:
			return radius_sm
		Radius.MD:
			return radius_md
		_:
			return FULL_RADIUS


## Returns the time of [param step], in seconds.
func duration(step: Duration) -> float:
	match step:
		Duration.FAST:
			return duration_fast
		Duration.NORMAL:
			return duration_normal
		_:
			return duration_slow


## Returns the height of a control of [param step], in pixels.
func control_size(step: ControlSize) -> int:
	match step:
		ControlSize.SM:
			return control_sm
		ControlSize.MD:
			return control_md
		_:
			return control_lg
