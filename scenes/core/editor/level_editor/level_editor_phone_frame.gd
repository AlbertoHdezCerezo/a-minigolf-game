class_name LevelEditorPhoneFrame
extends Control
## The outline of a phone over the level, in the ink of the HUD it is in: what is inside is
## what the player will see. It follows the view while it shows. EDIT-04, LVL-03, PLAT-07.

## How round the corners of the phone are, as a share of its width.
const CORNER: float = 0.14
const LINE: int = 2

## The view it is over.
var view: LevelEditorView

var _phone: Rect2
var _box := StyleBoxFlat.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.draw_center = false
	_box.set_border_width_all(LINE)
	_box.corner_detail = 16


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_THEME_CHANGED:
			queue_redraw()
		NOTIFICATION_VISIBILITY_CHANGED, NOTIFICATION_READY:
			set_process(is_visible_in_tree())
		_:
			pass


## On every frame, as the view eases when it zooms.
func _process(_delta: float) -> void:
	# The HUD starts under the tabs, not in the corner of the screen.
	var phone: Rect2 = get_global_transform().affine_inverse() * view.phone_rect()
	if not phone.is_equal_approx(_phone):
		_phone = phone
		queue_redraw()


func _draw() -> void:
	_box.border_color = UiThemeConfig.ink_in(self, UiThemeConfig.INK_MAIN)
	_box.set_corner_radius_all(roundi(_phone.size.x * CORNER))
	draw_style_box(_box, _phone)
