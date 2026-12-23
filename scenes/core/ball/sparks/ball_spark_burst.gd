class_name BallSparkBurst
extends Node3D
## One burst of sparks: a few drops on a hit. It is made hidden, fired at a
## collision, counts its own age for the shaders, and hides again when its time is up. BALL-07.

var _config: BallBounceParticlesConfig
var _sparks: Array[BallSpark] = []
## Seconds since it fired; below zero while it is put away.
var _age: float = -1.0


func _init(config: BallBounceParticlesConfig, materials: BallSparkMaterials) -> void:
	_config = config
	for index: int in BallSparkLayout.MAX_SPARKS:
		var spark: BallSpark = BallSpark.new(materials)
		add_child(spark)
		_sparks.append(spark)
	_put_away()


func _ready() -> void:
	# A node with _process starts processing when it is ready: a burst put away must not.
	set_process(is_showing())


## Shows the burst at `point`, off a wall that faces `hit_normal`: one drop per layout.
func fire(point: Vector3, hit_normal: Vector3, layouts: Array[BallSparkLayout]) -> void:
	position = point
	_age = 0.0
	_show_sparks(layouts, hit_normal)
	set_process(true)


## Whether it was fired and its time is not up yet.
func is_showing() -> bool:
	return _age >= 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age > _config.get_lifetime():
		_put_away()
		return
	for spark: BallSpark in _sparks:
		if spark.visible:
			spark.set_age(_age)


## Each layout goes to the drop of its index; the drops left over stay hidden.
func _show_sparks(layouts: Array[BallSparkLayout], hit_normal: Vector3) -> void:
	for spark: BallSpark in _sparks:
		spark.hide()
	for layout: BallSparkLayout in layouts:
		_sparks[layout.spark_index].show_as(layout, hit_normal)


func _put_away() -> void:
	_age = -1.0
	for spark: BallSpark in _sparks:
		spark.hide()
	set_process(false)
