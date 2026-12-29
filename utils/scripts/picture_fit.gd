class_name PictureFit
extends RefCounted
## How a picture fits a box of another shape: which part of it shows when it fills the box.
## FRONT-07.


## Returns the middle of a picture of [param picture] pixels that fills a box of the shape of
## [param box], as a share of the picture: what does not fit is left out. A picture or a box with
## no size shows whole.
static func filling_part(picture: Vector2, box: Vector2) -> Rect2:
	var part := Rect2(Vector2.ZERO, Vector2.ONE)
	if picture.x <= 0.0 or picture.y <= 0.0 or box.x <= 0.0 or box.y <= 0.0:
		return part
	var scale: float = maxf(box.x / picture.x, box.y / picture.y)
	part.size = box / (picture * scale)
	part.position = (Vector2.ONE - part.size) / 2.0
	return part
