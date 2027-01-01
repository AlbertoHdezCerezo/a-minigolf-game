class_name ResultConfig
extends EditableConfig
## When each thing happens at the end of a level, in seconds, and how its shot and its page are
## drawn, in design pixels. FRONT-05, CODE-04.

@export_group("The shot")
## How long after the notebook began to come up the ball sets off.
@export_range(0.0, 3.0, 0.05, "suffix:s") var start: float = 1.4
## How long the ball runs: this, and more for each bump and each flight, within the two ends.
@export_range(0.0, 3.0, 0.05, "suffix:s") var run: float = 0.35
@export_range(0.0, 1.0, 0.01, "suffix:s") var run_per_dot: float = 0.33
@export var run_ends: Vector2 = Vector2(0.8, 2.4)
## How much the ball slows down on its way: 0 not at all.
@export_range(0.0, 1.0, 0.01) var slowing: float = 0.45
## Two dots never come closer together than this, so each can be read and heard.
@export_range(0.0, 1.0, 0.01, "suffix:s") var dot_gap: float = 0.16
## Into how many pieces its way is cut, besides its dots.
@export_range(8, 256) var pieces: int = 64

@export_group("The line")
## How long the whole shot can be seen before it lifts off the hole, and one that failed.
@export_range(0.0, 3.0, 0.05, "suffix:s") var stay: float = 0.55
@export_range(0.0, 3.0, 0.05, "suffix:s") var failed_stay: float = 0.15
## How long each point takes to its place on the line, and how much later the last one leaves.
@export_range(0.05, 3.0, 0.05, "suffix:s") var straighten: float = 0.6
@export_range(0.0, 1.0, 0.05, "suffix:s") var straighten_spread: float = 0.25
## How long after the shot lifts off the final score lands, and everything is in its place.
@export_range(0.05, 3.0, 0.05, "suffix:s") var final: float = 0.9
@export_range(0.05, 3.0, 0.05, "suffix:s") var rest: float = 1.0

@export_group("The notebook")
## How far down the screen its top waits, and the height of the screen that was picked on.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var top: float = 566.0
@export var designed_height: float = 874.0
## How much further down it is when it is away.
@export_range(0.0, 1000.0, 1.0, "suffix:px") var away: float = 420.0
## How it comes up and goes down, and how the hole makes room for it and comes back: a wait and a
## time. They take as long as the notebooks of the menu take to rise and to go away. The hole sets
## off first.
@export var come_up: Vector2 = Vector2(0.4, 1.2)
@export var go_down: Vector2 = Vector2(0.0, 0.9)
@export var make_room: Vector2 = Vector2(0.15, 1.2)
@export var give_back: Vector2 = Vector2(0.1, 1.1)
## The same when the player leaves: along with the hole going back behind the menu, so that it
## moves one way only.
@export var give_back_to_menu: Vector2 = Vector2(0.1, 1.3)
## How long what is written on the page takes to fade before the page turns.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_ink: float = 0.3
## How long everything takes to fade with reduced motion.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_time: float = 0.15
## The stickers can be pressed this long after the notebook began to come up.
@export_range(0.0, 2.0, 0.05, "suffix:s") var stickers_after: float = 0.8

@export_group("The page")
## Where the line lies on the page: how far from its middle it ends, and how far down it is.
@export_range(10.0, 180.0, 1.0, "suffix:px") var line_reach: float = 139.0
@export_range(10.0, 300.0, 1.0, "suffix:px") var line_down: float = 163.0
## How small the score is before it lands, how faint, and how much larger it gets as it does.
@export_range(0.1, 1.0, 0.01) var climbing_size: float = 0.72
@export_range(0.0, 1.0, 0.01) var climbing_opacity: float = 0.75
@export_range(0.0, 1.0, 0.01) var pop: float = 0.2
@export_range(0.05, 2.0, 0.05, "suffix:s") var pop_time: float = 0.45
## When the words over the line come in, after the shot lifts off or everything is in its place, and
## how long they take.
@export_range(0.0, 2.0, 0.05, "suffix:s") var failed_words_after: float = 0.5
@export_range(0.0, 2.0, 0.05, "suffix:s") var new_best_after: float = 0.3
@export_range(0.05, 2.0, 0.05, "suffix:s") var words_time: float = 0.3

@export_group("What the dots say")
## How long it stays by a bump or a flight. By the ends of the shot it stays until it lifts off.
@export_range(0.0, 3.0, 0.05, "suffix:s") var say_time: float = 0.95
@export_range(0.05, 2.0, 0.05, "suffix:s") var say_fade: float = 0.3
## How long it takes to come in, and from how large.
@export_range(0.05, 2.0, 0.01, "suffix:s") var say_pop_time: float = 0.28
@export_range(1.0, 3.0, 0.05) var say_pop: float = 1.5

@export_group("Drawing")
## What it is drawn in over the hole, and on the page.
@export var hole_ink: Color = Color.WHITE
@export var page_ink: Color = Color("26232e")
## The edge round what the dots say, so it reads over any level, and how wide it is.
@export var say_edge_color: Color = Color("26232e")
@export_range(0.0, 10.0, 0.5, "suffix:px") var say_edge: float = 2.5
## How wide the line is on the page, as a share of its width over the hole.
@export_range(0.1, 1.0, 0.01) var page_line_share: float = 0.73
@export_range(0.5, 10.0, 0.1, "suffix:px") var line_width: float = 2.2
## From one dot of a flight to the next.
@export_range(1.0, 20.0, 0.1, "suffix:px") var flight_step: float = 5.5
@export_range(0.5, 20.0, 0.1, "suffix:px") var dot_radius: float = 4.0
## How wide the ring round a new dot grows, and how long it takes.
@export_range(0.0, 60.0, 0.5, "suffix:px") var ring_radius: float = 19.0
@export_range(0.05, 2.0, 0.05, "suffix:s") var ring_time: float = 0.6
@export_range(0.5, 20.0, 0.1, "suffix:px") var ball_radius: float = 4.4
@export var ball_color: Color = Color.WHITE
@export var flag_color: Color = Color("f2542d")
@export_range(1.0, 100.0, 0.5, "suffix:px") var flag_height: float = 25.0
## How far the flag leans back while the line pulls it, in degrees.
@export_range(0.0, 60.0, 0.5, "suffix:°") var flag_lean: float = 16.0
