extends PanelContainer
class_name TouchButton
## Multi-touch & mouse-compatible arcade touch button mapped to an Input Map action.

@export var action_name: String = ""
@export var button_label: String = "BTN"
@export var accent_color: Color = Color(0.25, 0.70, 0.98)

var _label: Label
var _style_normal: StyleBoxFlat
var _style_pressed: StyleBoxFlat
var _active_touch_idx: int = -1
var _is_pressed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_style_normal = StyleBoxFlat.new()
	_style_normal.bg_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.34)
	_style_normal.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.85)
	_style_normal.set_border_width_all(3)
	_style_normal.set_corner_radius_all(28)

	_style_pressed = _style_normal.duplicate() as StyleBoxFlat
	_style_pressed.bg_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.78)
	_style_pressed.border_color = Color.WHITE

	add_theme_stylebox_override("panel", _style_normal)

	_label = Label.new()
	_label.text = button_label
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 20)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func configure(p_action: String, p_text: String, p_color: Color) -> void:
	action_name = p_action
	button_label = p_text
	accent_color = p_color
	if is_node_ready():
		if _label:
			_label.text = button_label
		_style_normal.bg_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.34)
		_style_normal.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.85)
		_style_pressed.bg_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.78)
		add_theme_stylebox_override("panel", _style_normal)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _active_touch_idx == -1:
			_active_touch_idx = event.index
			_set_pressed(true)
			accept_event()
		elif not event.pressed and event.index == _active_touch_idx:
			_active_touch_idx = -1
			_set_pressed(false)
			accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_set_pressed(event.pressed)
		accept_event()


func _input(event: InputEvent) -> void:
	if _active_touch_idx != -1 and event is InputEventScreenTouch:
		if not event.pressed and event.index == _active_touch_idx:
			_active_touch_idx = -1
			_set_pressed(false)


func _set_pressed(pressed: bool) -> void:
	if _is_pressed == pressed:
		return
	_is_pressed = pressed
	add_theme_stylebox_override("panel", _style_pressed if pressed else _style_normal)
	if action_name != "" and InputMap.has_action(action_name):
		if pressed:
			Input.action_press(action_name)
		else:
			Input.action_release(action_name)


func _exit_tree() -> void:
	if _is_pressed and action_name != "" and InputMap.has_action(action_name):
		Input.action_release(action_name)
