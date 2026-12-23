class_name ShotHudConfig
extends EditableConfig
## The look of the shot HUD: cancel circle, drag line and dot, direction arrow, power arc
## and the start gauge where the finger went down, read by ShotHud and its parts. Sizes are in
## metres on the ball's plane. SHOT-04, SHOT-05, SHOT-06, SHOT-07, SHOT-09, and the pop on the
## ball when a shot is fired (ART-04).

@export_group("General")
## Colour of every part of the HUD: its own, not the biome's (ART-01).
@export var color: Color = Color.WHITE
## Whether the HUD has a shadow on the hole. Off for now: the look of the shadow is not
## settled.
@export var casts_shadows: bool = false
## Colour of the HUD's shadow.
@export var shadow_color: Color = Color(0.1, 0.12, 0.2)
## Opacity of the shadow under a solid part; under a faint part it is fainter by as much.
@export_range(0.0, 1.0, 0.01) var shadow_opacity: float = 0.4
## How far below the HUD its shadow is drawn: down to just above the ground the ball stands
## on. The shadow is flat, so it does not follow a slope or an edge.
@export_range(0.0, 0.1, 0.0005, "suffix:m") var shadow_drop: float = 0.022
## The HUD shows, with its sound, only once the pull is this long: a click, or the first
## press of a double press that turns the view, never flashes it.
@export_range(0.0, 0.1, 0.001, "suffix:m") var show_distance: float = 0.02
## Height of the HUD above the ball's centre.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var height_offset: float = 0.002
## Time the HUD takes to appear.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_in_time: float = 0.12
## Time the HUD takes to disappear.
@export_range(0.0, 1.0, 0.01, "suffix:s") var fade_out_time: float = 0.2

## Time the HUD takes to turn from faint to solid, and back, as the pull crosses the circle,
## and the start gauge's outer ring from dotted to solid at full power.
@export_range(0.0, 1.0, 0.01, "suffix:s") var arm_blend_time: float = 0.1

@export_group("Cancel circle")
## Width of the circle's line, and of the ring round the start gauge's cancel area.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var circle_width: float = 0.006
## Opacity of the circle while a release would cancel the shot.
@export_range(0.0, 1.0, 0.01) var circle_opacity_idle: float = 0.3
## Opacity of the circle once a release would shoot: kept low, so the power arc stands out
## on it.
@export_range(0.0, 1.0, 0.01) var circle_opacity_armed: float = 0.4
## Height of the wave that runs round the circle when the pull crosses it.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var wave_height: float = 0.012
## Time the wave takes to die away.
@export_range(0.0, 2.0, 0.01, "suffix:s") var wave_time: float = 0.7
## How tightly the wave ripples: crests per radian round the circle.
@export_range(0.0, 20.0, 0.5) var wave_ripples: float = 5.0
## How many crests pass a point of the circle while the wave lasts.
@export_range(0.0, 10.0, 0.25) var wave_travel: float = 1.75
## How fast the wave weakens away from where the pull crossed: 0 shakes the whole circle alike.
@export_range(0.0, 4.0, 0.05) var wave_falloff: float = 0.3

@export_group("Drag line and dot")
## Width of the dashed line from the circle to the finger.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var line_width: float = 0.004
## Length of one dash.
@export_range(0.001, 0.1, 0.001, "suffix:m") var dash_length: float = 0.015
## Gap between two dashes.
@export_range(0.0, 0.1, 0.001, "suffix:m") var dash_gap: float = 0.01
## Speed at which the dashes flow along the line, toward the ball.
@export_range(-1.0, 1.0, 0.005, "suffix:m/s") var dash_flow_speed: float = 0.05
## Opacity of the line.
@export_range(0.0, 1.0, 0.01) var line_opacity: float = 1.0
## Opacity of the dot while a release would cancel the shot.
@export_range(0.0, 1.0, 0.01) var dot_opacity_idle: float = 0.6
## Opacity of the dot once a release would shoot.
@export_range(0.0, 1.0, 0.01) var dot_opacity_armed: float = 1.0
## Radius of the dot under the finger, and of the dot at the centre of the start gauge.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var dot_radius: float = 0.008

@export_group("Arrow")
## Width of the arrow's shaft.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var arrow_width: float = 0.008
## Width of the arrow's head.
@export_range(0.0, 0.2, 0.001, "suffix:m") var arrow_head_width: float = 0.03
## Length of the arrow's head.
@export_range(0.0, 0.2, 0.001, "suffix:m") var arrow_head_length: float = 0.03
## Time the arrow takes to pop in and to shrink away.
@export_range(0.0, 1.0, 0.01, "suffix:s") var arrow_pop_time: float = 0.18
## How far the arrow bounces past its length as it pops: 0 is no bounce.
@export_range(0.0, 4.0, 0.05) var arrow_pop_overshoot: float = 1.7

@export_group("Power arc")
## Width of the power arc.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var arc_width: float = 0.008

@export_group("Start gauge")
## The gauge shows only when the drag starts this far from the ball or further: closer, the
## HUD round the ball is enough.
@export_range(0.0, 2.0, 0.01, "suffix:m") var gauge_hide_distance: float = 0.22
## Size of the gauge's circles against the distances they stand for. The gauge is flat to the
## screen and the pull is measured on the ground, seen from above at an angle: at 1 a pull
## across the screen crosses the circles where the shot arms and where power is full, and at
## 0.7 a pull up or down the screen does, with the camera 45° up.
@export_range(0.1, 1.5, 0.01) var gauge_scale: float = 0.7
## Opacity of the filled cancel area while a release would cancel the shot. It is gone once a
## release would shoot.
@export_range(0.0, 1.0, 0.01) var gauge_area_opacity: float = 0.22
## Opacity of that ring while a release would cancel the shot, and of the dot at the centre
## and the ripple always.
@export_range(0.0, 1.0, 0.01) var gauge_ring_opacity_idle: float = 0.75
## Opacity of that ring once a release would shoot.
@export_range(0.0, 1.0, 0.01) var gauge_ring_opacity_armed: float = 0.35
## How far the ripple runs from the cancel area when the pull crosses it, outwards on the way
## out and inwards on the way in, and how far the pulse runs out from the outer ring at full
## power.
@export_range(0.0, 0.2, 0.001, "suffix:m") var gauge_ripple_travel: float = 0.04
## Time the ripple, and the pulse, take to run and fade.
@export_range(0.0, 2.0, 0.01, "suffix:s") var gauge_ripple_time: float = 0.45
## Width of the outer ring, at the max-power distance, and of its dots.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var gauge_power_ring_width: float = 0.005
## From one dot of the outer ring to the next, about: the dots are spread evenly round it.
@export_range(0.002, 0.2, 0.001, "suffix:m") var gauge_power_dot_spacing: float = 0.02
## Opacity of the outer ring below full power.
@export_range(0.0, 1.0, 0.01) var gauge_power_ring_opacity: float = 0.4
## Opacity of the outer ring at full power.
@export_range(0.0, 1.0, 0.01) var gauge_power_ring_opacity_full: float = 0.9

@export_group("Hit pop")
## How many particles pop out round the ball when it is shot: even, so long and short ones
## alternate all the way round.
@export_range(4, 12, 2) var pop_count: int = 6
## Length of a particle of a full-power shot, before it stretches. Long and short ones
## alternate round this.
@export_range(0.0, 0.1, 0.001, "suffix:m") var pop_length: float = 0.02
## Width of a particle's outer side.
@export_range(0.0, 0.05, 0.0005, "suffix:m") var pop_width: float = 0.011
## Width of the side that faces the ball, as a share of the outer side.
@export_range(0.0, 1.0, 0.01) var pop_inner_share: float = 0.24
## From the ball's centre to where a particle starts.
@export_range(0.0, 0.2, 0.001, "suffix:m") var pop_start_distance: float = 0.029
## How far a particle of a full-power shot flies.
@export_range(0.0, 0.5, 0.001, "suffix:m") var pop_travel: float = 0.084
## Size and flight of the softest shot's pop, as a share of a full-power one.
@export_range(0.0, 1.0, 0.01) var pop_soft_share: float = 0.6
## How much longer a particle is while it flies fastest: 0 keeps its length.
@export_range(0.0, 3.0, 0.05) var pop_stretch: float = 1.3
## Time the particles take to fly out.
@export_range(0.01, 1.0, 0.01, "suffix:s") var pop_flight_time: float = 0.18
## Time they stay whole after that.
@export_range(0.0, 1.0, 0.01, "suffix:s") var pop_hold_time: float = 0.02
## Time they take to shorten and fade away.
@export_range(0.01, 1.0, 0.01, "suffix:s") var pop_fade_time: float = 0.22

@export_group("Sound")
## Volume of the HUD's sounds: when it shows and when the pull crosses the cancel circle.
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var sound_volume_db: float = -8.0


## Seconds the hit pop lasts.
func get_pop_lifetime() -> float:
	return pop_flight_time + pop_hold_time + pop_fade_time
