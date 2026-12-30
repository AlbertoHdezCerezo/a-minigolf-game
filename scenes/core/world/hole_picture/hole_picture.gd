@abstract class_name HolePicture
extends SubViewport
## Draws pictures of a hole: baked as the game bakes it, in a small world of its own, under any
## biome. What extends it says where it is looked at from, and what else is in the picture.
##
## The colours of a biome reach every shader of the game at once (ARC-16), so one biome shows at
## a time: each picture is drawn on its own, between two frames of the game and never put on the
## screen, and whoever asks for pictures has the game's biome shown again afterwards. Its biome
## is there only while pictures are drawn: before the first one and after [method put_back] it
## writes nothing, and listens to nothing. FRONT-07, ARC-21, ARC-35.

## The tiles a hole is made of.
const TILES: CourseTileLibrary = preload("res://resources/core/tile_libraries/course_tiles.tres")
const BIOME: PackedScene = preload("res://scenes/core/world/biome/biome.tscn")
## What the screen is called where there is none, and so nothing is drawn.
const _NO_SCREEN: String = "headless"

## The hole in the picture, baked, or null before the first one.
var _build: HoleBuild
var _biome: Biome


func _init() -> void:
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	# Nothing in a picture moves, and one may be drawn before the first step of the
	# physics: what is in it is where it is put at once, not glided to.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## Has the pictures show [param hole] in place of the one before.
func show_hole(hole: HoleData) -> void:
	if _build != null:
		# It is there until the end of the frame, and the next picture may come before.
		_build.hide()
		_build.queue_free()
	_build = _bake(hole)
	# A picture needs nothing for a ball to touch, but the cup, which is made of what it
	# senses the ball with. The build is not in the tree yet, so the bodies can go at once.
	for body: Node in _build.find_children("*", "CollisionObject3D", true, false):
		if _build.cup == null or not _build.cup.is_ancestor_of(body):
			body.free()
	add_child(_build)
	_frame()
	# Left alone, a mirror is drawn on every frame of the game.
	_draw_mirrors_once()


## Returns a picture of the hole under [param biome], [param picture_size] pixels large, or as
## large as the one before, or null where nothing is drawn, as in a test with no screen. The
## game is left showing that biome: call [method put_back] after the last picture.
func draw_under(biome: BiomeConfig, picture_size: Vector2i = Vector2i.ZERO) -> Image:
	_show(biome)
	if picture_size != Vector2i.ZERO and size != picture_size:
		size = picture_size
		_frame()
	_draw_mirrors_once()
	if DisplayServer.get_name() == _NO_SCREEN:
		return null
	_draw_alone()
	return get_texture().get_image()


## Has the game show [param biome] again, the one it showed before the pictures: all of
## it, the parts it leaves out too. Given none, the game is left showing the biome of the
## last picture.
func put_back(biome: BiomeConfig) -> void:
	if _biome == null:
		return
	if biome != null:
		_biome.apply(biome)
	# What it wrote last stays, and with it gone nothing of it listens to that biome.
	_biome.queue_free()
	_biome = null


## Points the camera at the hole, for a picture of the size it has now.
@abstract func _frame() -> void


func _bake(hole: HoleData) -> HoleBuild:
	return TileHoleBuilder.new(TILES).bake(hole)


## Shows [param biome] in the biome of the pictures, made for the first of them: a biome
## shows what it has as it enters the tree, so it enters with what the picture needs.
func _show(biome: BiomeConfig) -> void:
	if _biome != null:
		_biome.apply(biome)
		return
	_biome = BIOME.instantiate()
	_biome.config = biome
	add_child(_biome)


## Has each water of the hole draw its mirror once more, as the camera sees now.
func _draw_mirrors_once() -> void:
	if _build == null:
		return
	for water: Water in _build.waters:
		water.draw_once()


## Draws this view and nothing else of the game: drawing all of that again would be most of what
## a picture costs.
func _draw_alone() -> void:
	render_target_update_mode = SubViewport.UPDATE_ONCE
	# What moved in this frame would only be told where it is at the end of it.
	for node: Node in find_children("*", "Node3D", true, false):
		(node as Node3D).force_update_transform()
		if node is VisualInstance3D:
			var seen: VisualInstance3D = node
			RenderingServer.instance_set_transform(seen.get_instance(), seen.global_transform)
	# The circle the game cuts around its ball would be cut from this hole too.
	OcclusionCutoutParameters.pause()
	var others: Array[RID] = _other_views()
	for view: RID in others:
		RenderingServer.viewport_set_active(view, false)
	# A view under one that is switched off is not drawn.
	RenderingServer.viewport_set_parent_viewport(get_viewport_rid(), RID())
	RenderingServer.force_draw(false)
	var above: RID = get_parent().get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_parent_viewport(get_viewport_rid(), above)
	for view: RID in others:
		RenderingServer.viewport_set_active(view, true)
	OcclusionCutoutParameters.resume()


## The screen and every view of the game that is not part of this picture.
func _other_views() -> Array[RID]:
	var root: Window = get_tree().root
	var views: Array[RID] = [root.get_viewport_rid()]
	for node: Node in root.find_children("*", "SubViewport", true, false):
		if node != self and not is_ancestor_of(node):
			views.append((node as SubViewport).get_viewport_rid())
	return views
