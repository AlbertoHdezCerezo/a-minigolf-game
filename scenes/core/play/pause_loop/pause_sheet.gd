class_name PauseSheet
extends Node3D
## The sheet of a pause: a page torn from a notebook with the name of the level, a sticker to start
## it again and one to leave it, and a note behind it with the best scores, when there are any. It
## stands on the foot of its PaperStage. The papers lean to a finger or a mouse, each a little
## differently from what lies under it, and settle. FLOW-09, FRONT-06.

## The sticker to start the level again was pressed.
signal start_again_pressed
## The sticker to leave the level was pressed.
signal leave_pressed

## How far down it goes to be out of sight, with the note.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var travel: float = 470.0
## How much of the note shows over the sheet with no scores on it, and how much more with each.
@export_range(0.0, 200.0, 1.0, "suffix:px") var note_head: float = 49.0
@export_range(0.0, 100.0, 1.0, "suffix:px") var note_row: float = 33.0
@export_group("Lean")
## How far the sheet leans with the finger at its edge, in degrees: up and down, sideways, and
## round.
@export var lean: Vector3 = Vector3(3.0, 6.0, 1.2)
@export_range(0.1, 30.0, 0.1) var lean_rate: float = 5.5
@export_range(0.1, 1.0, 0.01) var lean_damping: float = 0.95
## How much of that the papers under the sheet do, and the note.
@export_range(0.0, 1.0, 0.05) var next_page_share: float = 0.7
@export_range(0.0, 1.0, 0.05) var last_page_share: float = 0.4
@export_range(0.0, 1.0, 0.05) var note_share: float = 0.55

## Off, nothing leans.
var is_motion_reduced: bool = false

var _across: Spring
var _up: Spring
## How much each paper leans, and how it is turned at rest.
var _shares: Dictionary[Node3D, float] = {}
var _turns: Dictionary[Node3D, float] = {}

@onready var _page: Node3D = %Page
@onready var _print: PauseSheetPrint = %PauseSheetPrint
@onready var _paper: PaperSheet = %Paper
@onready var _note: Node3D = %Note
@onready var _note_paper: PaperSheet = %NotePaper
@onready var _note_print: ScoreNotePrint = %ScoreNotePrint
@onready var _start_again: PaperSticker = %StartAgain
@onready var _leave: PaperSticker = %Leave
@onready var _feedback: PauseFeedback = %PauseFeedback
## Where the top of the sheet is, over the foot of the screen.
@onready var _top: float = _page.position.y


func _ready() -> void:
	_across = Spring.new(0.0, lean_rate, lean_damping)
	_up = Spring.new(0.0, lean_rate, lean_damping)
	_shares = {
		_page: 1.0, %NextPage: next_page_share, %LastPage: last_page_share, _note: note_share
	}
	for paper: Node3D in _shares:
		_turns[paper] = paper.rotation_degrees.z
	_start_again.pressed.connect(start_again_pressed.emit)
	_leave.pressed.connect(leave_pressed.emit)
	for sticker: PaperSticker in [_start_again, _leave]:
		sticker.stuck_down.connect(_feedback.stick)
		sticker.peeled.connect(_feedback.peel)


func _process(delta: float) -> void:
	_across.step(delta)
	_up.step(delta)
	for paper: Node3D in _shares:
		var share: float = _shares[paper]
		paper.rotation_degrees = Vector3(
			-_up.value * lean.x * share,
			_across.value * lean.y * share,
			_turns[paper] - _across.value * lean.z * share
		)


## Is the sheet of the level [param level_name], with [param best] as its best results, the best
## first.
func show_level(level_name: String, best: Array[LevelResult]) -> void:
	_print.show_name(level_name)
	_note.visible = not best.is_empty()
	_note.position.y = _top + note_head + note_row * best.size()
	_note_print.show_results(best)


## Stands [param presence] of the way up: 0 is out of sight, 1 in its place.
func rise(presence: float) -> void:
	var foot: float = -get_tree().root.get_visible_rect().size.y / 2.0
	position.y = foot - (1.0 - presence) * travel


## Leans to a finger at [param screen_position] if it is on the paper, and lies as it did if not.
func lean_towards(screen_position: Vector2) -> void:
	var to := Vector2.ZERO
	if not is_motion_reduced and screen_position.is_finite() and has_point(screen_position):
		var point: Vector2 = PaperStage.point_on(_paper, screen_position)
		to = (point / (_paper.size / 2.0)).clamp(-Vector2.ONE, Vector2.ONE)
	_across.target = to.x
	_up.target = to.y


## Leans to a mouse at [param screen_position], and lets the corner of the sticker under it down.
## [constant Vector2.INF] is nowhere.
func hover(screen_position: Vector2) -> void:
	lean_towards(screen_position)
	for sticker: PaperSticker in [_start_again, _leave]:
		sticker.hover(screen_position)


## Whether [param screen_position] is on its paper.
func has_point(screen_position: Vector2) -> bool:
	return _is_on(_paper, screen_position) or _is_on(_note_paper, screen_position)


func _is_on(paper: PaperSheet, screen_position: Vector2) -> bool:
	if not paper.is_visible_in_tree():
		return false
	var area := Rect2(-paper.size / 2.0, paper.size)
	return area.has_point(PaperStage.point_on(paper, screen_position))
