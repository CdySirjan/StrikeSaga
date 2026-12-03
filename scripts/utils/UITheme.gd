class_name UITheme
extends RefCounted
## Helper functions to style arcade buttons, panels, and progress bars consistently.


static func make_panel_style(bg: Color = Color(0.09, 0.10, 0.18, 0.94), border: Color = Color(0.95, 0.72, 0.20), radius: int = 12, border_w: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func style_button(btn: Button, accent: Color = Color(0.96, 0.54, 0.14), font_size: int = 22) -> void:
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.75))
	btn.add_theme_color_override("font_pressed_color", Color(0.95, 0.90, 0.70))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.62))

	var normal := StyleBoxFlat.new()
	normal.bg_color = accent.darkened(0.32)
	normal.border_color = accent.lightened(0.25)
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = accent.darkened(0.12)
	hover.border_color = Color.WHITE

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = accent.darkened(0.45)

	var disabled: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.18, 0.18, 0.24, 0.85)
	disabled.border_color = Color(0.35, 0.35, 0.42)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)


static func style_progress_bar(bar: ProgressBar, fill_col: Color, bg_col: Color = Color(0.10, 0.10, 0.16, 0.92), border_col: Color = Color(0.9, 0.9, 0.95)) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.border_color = border_col
	bg.set_border_width_all(3)
	bg.set_corner_radius_all(8)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(6)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
