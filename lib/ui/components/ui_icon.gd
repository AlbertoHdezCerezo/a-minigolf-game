class_name UiIcon
extends TextureRect
## An icon, sharp at the size it is shown: a line drawing kept as an SVG is drawn again for
## its own size and the screen's scale, and never stretched from another size. Give it its
## picture, not its texture. Any other kind of texture is shown as it is. ARC-21.

## The icon it shows. One set as its texture in a scene is taken as its picture.
var picture: Texture2D:
	set(value):
		picture = value
		_fit()

## The picture its texture was drawn from, and the size it was drawn for.
var _fitted_from: DPITexture
var _fitted_side: int = 0


func _ready() -> void:
	if picture == null:
		picture = texture
	resized.connect(_fit)
	_fit()


## Shows its picture, drawn for the size it has now when it is a line drawing.
func _fit() -> void:
	var drawing: DPITexture = picture as DPITexture
	var side: int = roundi(minf(size.x, size.y))
	if drawing == null or side <= 0:
		_fitted_from = null
		texture = picture
		return
	if drawing == _fitted_from and side == _fitted_side:
		return
	var fitted: DPITexture = drawing.duplicate()
	fitted.set_size_override(Vector2i(side, side))
	_fitted_from = drawing
	_fitted_side = side
	texture = fitted
