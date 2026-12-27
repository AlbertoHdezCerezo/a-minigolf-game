@abstract class_name SkyShapeConfig
extends EditableConfig
## The shape of a biome's sky: how the blend through the sky's three colours runs over the
## screen, and where its disc sits. It has no colours of its own: those are the SkyConfig's,
## so any shape goes with any colours. Each kind of shape is a class of its own, with the
## settings only that kind has (see SkyShapeFactory). SCN-05, ART-01, REF-01.

## How the blend runs over the screen.
enum Kind {
	## In straight bands, up the screen.
	BANDS,
	## In arcs round a point under the screen, or over it.
	ARCS,
	## In rays that fan out from a point over the screen, or under it, like light coming in.
	RAYS,
}

## Where sky designs are kept on the disk.
static var store := SkyShapeStore.new()

## Height of the centre colour's band along the blend: 0 at its start, 1 at its end.
@export_range(0.05, 0.95, 0.01) var center_height: float = 0.5
## Turn of the blend: 0° keeps it upright, more leans its top to the right.
@export_range(-90.0, 90.0, 0.5, "suffix:°") var tilt_degrees: float = 0.0
## How many times the blend runs over the height of the screen, there and back: 1 runs it
## once, from the bottom colour to the top one.
@export_range(1.0, 12.0, 1.0) var repeats: float = 1.0
## How many flat bands the blend is cut into, the first in the bottom colour and the last in
## the top one. Under 2 the blend is smooth.
@export_range(0.0, 12.0, 1.0) var steps: float = 0.0
## How far the centre colour takes to turn into the top colour: 1 the whole way up the
## screen, 0 no way at all, which draws a hard line.
@export_range(0.0, 1.0, 0.01) var top_reach: float = 1.0
## How far the centre colour takes to turn into the bottom colour: 1 the whole way down the
## screen, 0 no way at all, which draws a hard line.
@export_range(0.0, 1.0, 0.01) var bottom_reach: float = 1.0

@export_group("Disc")
## Where the middle of the disc is across the screen: 0 at the left, 1 at the right.
@export_range(0.0, 1.0, 0.01) var disc_x: float = 0.5
## Where the middle of the disc is up the screen: 0 at the bottom, 1 at the top.
@export_range(0.0, 1.0, 0.01) var disc_y: float = 0.5
## Size of the disc, as a share of the screen's height. 0 shows no disc.
@export_range(0.0, 1.5, 0.005) var disc_radius: float = 0.0
## How much of the disc fades towards its rim: 0 keeps a hard rim, 1 is a glow that fades
## from its middle.
@export_range(0.0, 1.0, 0.01) var disc_softness: float = 0.0

## The kind of shape this is.
@abstract func get_kind() -> Kind


## How near the point the blend goes round, or comes from, is: 0 for a shape with no such
## point. The sky's shader reads it with the kind.
func get_curve() -> float:
	return 0.0
