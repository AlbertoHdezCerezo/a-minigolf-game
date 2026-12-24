@abstract class_name LevelEditorIcons
## The level editor's icons. They are drawn for the game, from its own design sheet: line
## drawings on a grid of 24 with round ends, a few of them filled, kept here as the lines
## they are made of and turned into textures that stay sharp at any size. They are white:
## a control tints its icon with its ink. Many follow the shapes of two icon sets, whose
## notices are in assets/licenses/editor_icons.txt.

const SAVE: StringName = &"save"
const UNDO: StringName = &"undo"
const REDO: StringName = &"redo"
const PLAY: StringName = &"play"
const STOP: StringName = &"stop"
const EXIT: StringName = &"exit"
const PLUS: StringName = &"plus"
const CLOSE: StringName = &"close"
const AREA: StringName = &"area"
const PENCIL: StringName = &"pencil"
const RAMP: StringName = &"ramp"
const MOVE: StringName = &"move"
const GROUND: StringName = &"ground"
const DRAW: StringName = &"draw"
const ERASE: StringName = &"erase"
const EDIT: StringName = &"edit"
const WALLS: StringName = &"walls"
const CENTRE: StringName = &"centre"
const ROTATE: StringName = &"rotate"
const GRID: StringName = &"grid"
const PHONE: StringName = &"phone"
const ZOOM_OUT: StringName = &"zoom_out"
const ZOOM_IN: StringName = &"zoom_in"
const SEARCH: StringName = &"search"
const CHEVRON: StringName = &"chevron"
const EYE: StringName = &"eye"
const EYE_OFF: StringName = &"eye_off"
const DRAG: StringName = &"drag"
const OPEN: StringName = &"open"
const DUPLICATE: StringName = &"duplicate"
const DELETE: StringName = &"delete"
const WARNING: StringName = &"warning"
const SOLID_GROUND: StringName = &"solid_ground"
const NO_GROUND: StringName = &"no_ground"
## The kinds of tile in the pencil's picker, its star and its Draw pill.
const KIND_ALL: StringName = &"kind_all"
const KIND_FLOORS: StringName = &"kind_floors"
const KIND_RAMPS: StringName = &"kind_ramps"
const KIND_TURNS: StringName = &"kind_turns"
const KIND_OBSTACLES: StringName = &"kind_obstacles"
const KIND_WATER: StringName = &"kind_water"
const STAR: StringName = &"star"
const STAR_OFF: StringName = &"star_off"
const PEN: StringName = &"pen"
const CURVE: StringName = &"curve"
const SLOPE: StringName = &"slope"
const WIDTH: StringName = &"width"

## The side of the grid the icons are drawn on.
const GRID_SIZE: float = 24.0

## What each icon is made of, as the inside of an SVG drawn in white lines 2 wide.
const SHAPES: Dictionary[StringName, String] = {
	SAVE:
	(
		'<path d="M5 3h11l5 5v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z"/>'
		+ '<path d="M7 3v5h8V3M7 21v-7h10v7"/>'
	),
	UNDO: '<path stroke-width="2.2" d="M9 14L4 9l5-5M4 9h10a6 6 0 0 1 0 12h-3"/>',
	REDO: '<path stroke-width="2.2" d="M15 14l5-5-5-5M20 9H10a6 6 0 0 0 0 12h3"/>',
	PLAY: '<path fill="#fff" d="M8 5.5v13l11-6.5z"/>',
	STOP: '<rect fill="#fff" stroke="none" x="5" y="5" width="14" height="14" rx="2"/>',
	EXIT:
	'<path stroke-width="2.2" d="M14 4h4a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-4M9 8l-4 4 4 4M5 12h10"/>',
	PLUS: '<path stroke-width="2.6" d="M12 5v14M5 12h14"/>',
	CLOSE: '<path stroke-width="2.6" d="M6 6l12 12M18 6L6 18"/>',
	AREA:
	(
		'<rect x="4" y="4" width="8" height="8" rx="1" fill="#fff"/>'
		+ '<path d="M15.5 4H20v4.5M20 12v8h-8M8.5 20H4v-4.5" stroke-dasharray="2.6 3"/>'
		+ '<path d="M13 13l4.5 4.5M17.5 14v3.5H14"/>'
	),
	PENCIL:
	(
		'<path d="M4 20l1.2-4.8L16.5 3.9a1.7 1.7 0 0 1 2.4 0l1.2 1.2a1.7 1.7 0 0 1 0 2.4'
		+ 'L8.8 18.8z"/><path d="M14.5 6l3.5 3.5"/>'
	),
	RAMP: '<path d="M3 19h18V7C13 7 11 19 3 19z"/>',
	MOVE:
	(
		'<path d="M12 3v18M3 12h18M12 3l-3 3M12 3l3 3M12 21l-3-3M12 21l3-3M3 12l3-3M3 12l3 3'
		+ 'M21 12l-3-3M21 12l-3 3"/>'
	),
	GROUND:
	'<path d="M12 4l9 4.5-9 4.5-9-4.5z"/>' + '<path d="M3 8.5V16l9 4.5 9-4.5V8.5M12 13v7.5"/>',
	DRAW:
	(
		'<g stroke-width="2.2"><rect x="3.5" y="3.5" width="17" height="17" rx="2.5"/>'
		+ '<path d="M8 12h8M12 8v8"/></g>'
	),
	ERASE:
	'<path stroke-width="2.2" d="M4 7h16M9.5 7V4h5v3M6 7l1 13h10l1-13M10 11v5.5M14 11v5.5"/>',
	EDIT:
	(
		'<g stroke-width="2.2"><path d="M4 20l1-4.5L16.5 4l3.5 3.5L8.5 19z"/>'
		+ '<path d="M14.5 6l3.5 3.5"/></g>'
	),
	WALLS: '<path stroke-width="2.2" d="M4 18V7l8-3 8 3v11M4 12l8-3 8 3M12 4v5"/>',
	CENTRE:
	(
		'<path stroke-width="2.2" d="M12 3v4M12 17v4M3 12h4M17 12h4'
		+ 'M12 9.5a2.5 2.5 0 1 0 0 5 2.5 2.5 0 0 0 0-5z"/>'
	),
	ROTATE: '<g stroke-width="2.2"><path d="M20 5v5h-5"/><path d="M19.5 10a8 8 0 1 0-1.5 7"/></g>',
	GRID: '<path d="M9 3v18M15 3v18M3 9h18M3 15h18"/>',
	PHONE:
	(
		'<g stroke-width="2.2"><rect x="7" y="2.5" width="10" height="19" rx="2.5"/>'
		+ '<path d="M11 18h2"/></g>'
	),
	ZOOM_OUT:
	(
		'<g stroke-width="2.2"><circle cx="10.5" cy="10.5" r="6.5"/>'
		+ '<path d="M15.5 15.5L21 21M8 10.5h5"/></g>'
	),
	ZOOM_IN:
	(
		'<g stroke-width="2.2"><circle cx="10.5" cy="10.5" r="6.5"/>'
		+ '<path d="M15.5 15.5L21 21M8 10.5h5M10.5 8v5"/></g>'
	),
	SEARCH:
	(
		'<g stroke-width="2.2"><circle cx="10.5" cy="10.5" r="6.5"/>'
		+ '<path d="M15.5 15.5L21 21"/></g>'
	),
	CHEVRON: '<path stroke-width="2.2" d="M6 9l6 6 6-6"/>',
	EYE:
	(
		'<path stroke-width="2.2" d="M2.5 12c1-2 4.5-6 9.5-6s8.5 4 9.5 6c-1 2-4.5 6-9.5 6'
		+ 's-8.5-4-9.5-6zM12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z"/>'
	),
	EYE_OFF:
	(
		'<path stroke-width="2.2" d="M3 3l18 18M10.6 6.2A9.8 9.8 0 0 1 12 6c5 0 8.5 4 9.5 6'
		+ "a12.6 12.6 0 0 1-2.6 3.3M6.5 7.6A12.8 12.8 0 0 0 2.5 12c1 2 4.5 6 9.5 6"
		+ 'a9.5 9.5 0 0 0 3.5-.7M9.9 9.9a3 3 0 0 0 4.2 4.2"/>'
	),
	DRAG:
	(
		'<g fill="#fff" stroke="none"><circle cx="8" cy="5" r="2"/><circle cx="16" cy="5" r="2"/>'
		+ '<circle cx="8" cy="12" r="2"/><circle cx="16" cy="12" r="2"/>'
		+ '<circle cx="8" cy="19" r="2"/><circle cx="16" cy="19" r="2"/></g>'
	),
	OPEN: '<path stroke-width="2.2" d="M5 12h14M13 6l6 6-6 6"/>',
	DUPLICATE: '<path stroke-width="2.2" d="M9 9h11v11H9zM5 15H4V4h11v1"/>',
	DELETE: '<path stroke-width="2.2" d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>',
	WARNING: '<path stroke-width="2.4" d="M12 4L2.5 20h19zM12 10v4.5M12 17.3v.2"/>',
	SOLID_GROUND: '<path d="M4 6h16v14H4z"/>',
	NO_GROUND: '<path d="M4 6h16v4H4z"/>',
	KIND_ALL:
	'<path d="M5 5h5.5v5.5H5zM13.5 5H19v5.5h-5.5zM5 13.5h5.5V19H5zM13.5 13.5H19V19h-5.5z"/>',
	KIND_FLOORS: '<path d="M12 6.5l9.5 5.5-9.5 5.5L2.5 12z"/>',
	KIND_RAMPS: '<path d="M3 18.5h18V6.5z"/>',
	KIND_TURNS: '<path d="M5 19v-7.5a5 5 0 0 1 5-5h9M15.5 3l3.5 3.5-3.5 3.5"/>',
	KIND_OBSTACLES: '<path d="M4 18.5h16M7.5 18.5v-11h3v11M13.5 18.5v-11h3v11"/>',
	KIND_WATER: '<path d="M3 9.5c3-3 6 3 9 0s6-3 9 0M3 15.5c3-3 6 3 9 0s6-3 9 0"/>',
	STAR:
	(
		'<path fill="#fff" d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.9l-5.2 2.8 1-5.9'
		+ '-4.3-4.1 5.9-.8z"/>'
	),
	STAR_OFF:
	(
		'<path stroke-width="2.4" d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.9l-5.2 2.8'
		+ ' 1-5.9-4.3-4.1 5.9-.8z"/>'
	),
	PEN:
	(
		'<path stroke-width="2.4" d="M4 20l1.2-4.8L16.5 3.9a1.7 1.7 0 0 1 2.4 0l1.2 1.2'
		+ 'a1.7 1.7 0 0 1 0 2.4L8.8 18.8z"/>'
	),
	CURVE: '<path stroke-width="2.2" d="M4 19C4 10 10 5 20 5"/>',
	SLOPE: '<path stroke-width="2.2" d="M3 19h18M3 19L21 8v11"/>',
	WIDTH: '<path stroke-width="2.2" d="M3 12h18M3 12l4-4M3 12l4 4M21 12l-4-4M21 12l-4 4"/>',
}

const _OPENING: String = (
	'<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 24 24" '
	+ 'fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" '
	+ 'stroke-linejoin="round">'
)
const _DOT: String = (
	'<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 24 24">'
	+ '<circle cx="12" cy="12" r="12" fill="#%s"/></svg>'
)

static var _made: Dictionary[String, Texture2D] = {}


## The icon called [param icon], in white, or null when there is none of that name.
static func texture(icon: StringName) -> Texture2D:
	if not SHAPES.has(icon):
		return null
	var key := String(icon)
	if not _made.has(key):
		_made[key] = DPITexture.create_from_string(source(icon))
	return _made[key]


## The SVG of the icon called [param icon].
static func source(icon: StringName) -> String:
	return _OPENING % [GRID_SIZE, GRID_SIZE] + SHAPES[icon] + "</svg>"


## A filled circle [param diameter] across in [param color]: the knob of a slider.
static func dot(diameter: float, color: Color) -> Texture2D:
	var key: String = "dot %s %s" % [diameter, color.to_html()]
	if not _made.has(key):
		_made[key] = DPITexture.create_from_string(
			_DOT % [diameter, diameter, color.to_html(false)]
		)
	return _made[key]
