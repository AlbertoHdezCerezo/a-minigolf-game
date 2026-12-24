class_name UiColourSchemeConfig
extends EditableConfig
## The colours a UI is drawn in over one kind of background, each named after what it is
## for. A theme holds one for dark backgrounds and one for light ones. ART-01, ARC-20.

## What a colour is for.
enum Ink { MAIN, QUIET, FAINT, ACCENT }

## The main text and icons.
@export var ink: Color = Color.WHITE
## What stands back: an icon beside a number, a button at rest.
@export var ink_quiet: Color = Color(1.0, 1.0, 1.0, 0.75)
## Lines between things and values still waiting.
@export var ink_faint: Color = Color(1.0, 1.0, 1.0, 0.22)
## The one thing to notice.
@export var accent: Color = Color("#FF7A52")
## The hairline around a surface.
@export var border: Color = Color(1.0, 1.0, 1.0, 0.35)
## The background of a surface; its alpha says how much.
@export var background: Color = Color(0.0, 0.0, 0.0, 0.04)
## What is written on a fill of the ink: the words of a button that is on.
@export var ink_inverse: Color = Color("#1B1A22")
## What fills a control under the pointer or a finger; its alpha says how much. None, and
## only its outline and its content light up.
@export var hover: Color = Color(1.0, 1.0, 1.0, 0.0)
## Erasing and deleting. Never alone: a word or an icon says it too.
@export var danger: Color = Color("#F2542D")
## Saved, done, right. Never alone: a word or an icon says it too.
@export var positive: Color = Color("#8FD694")


## Returns the colour of [param role].
func ink_of(role: Ink) -> Color:
	match role:
		Ink.QUIET:
			return ink_quiet
		Ink.FAINT:
			return ink_faint
		Ink.ACCENT:
			return accent
		_:
			return ink
