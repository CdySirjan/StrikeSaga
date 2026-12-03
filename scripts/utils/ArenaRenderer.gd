extends Node2D
class_name ArenaRenderer
## Procedurally draws vibrant, multi-layered 2D arcade fighting arenas per level theme.

var theme_name: String = "dojo"
var _time: float = 0.0
var _particles: Array[Dictionary] = []


func set_theme(new_theme: String) -> void:
	theme_name = new_theme
	_particles.clear()
	for i in range(28):
		_particles.append({
			"x": randf_range(0.0, 1280.0),
			"y": randf_range(60.0, 580.0),
			"spd": randf_range(25.0, 90.0),
			"sz": randf_range(2.0, 5.0)
		})
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	for p in _particles:
		if theme_name == "neon":
			p["y"] = fmod(float(p["y"]) + float(p["spd"]) * 4.0 * delta, 600.0)
		elif theme_name == "volcano" or theme_name == "throne":
			p["y"] -= float(p["spd"]) * delta
			if float(p["y"]) < 40.0:
				p["y"] = 590.0
				p["x"] = randf_range(0.0, 1280.0)
		else:
			p["x"] = fmod(float(p["x"]) + float(p["spd"]) * 0.35 * delta, 1280.0)
	queue_redraw()


func _draw() -> void:
	match theme_name:
		"dojo":
			_draw_dojo()
		"neon":
			_draw_neon()
		"rooftop":
			_draw_rooftop()
		"volcano":
			_draw_volcano()
		"throne":
			_draw_throne()
		_:
			_draw_dojo()


func _draw_sky_gradient(top: Color, bottom: Color, floor_y: float = 590.0) -> void:
	var steps := 18
	var step_h := floor_y / float(steps)
	for i in range(steps):
		var t := float(i) / float(steps - 1)
		draw_rect(Rect2(0, float(i) * step_h, 1280, step_h + 2.0), top.lerp(bottom, t))


func _draw_dojo() -> void:
	_draw_sky_gradient(Color(0.25, 0.12, 0.35), Color(0.95, 0.48, 0.24))
	# Setting sun
	draw_circle(Vector2(640, 290), 115, Color(1.0, 0.82, 0.35, 0.88))
	# Distant mountain
	draw_colored_polygon(PackedVector2Array([
		Vector2(260, 590), Vector2(640, 250), Vector2(1020, 590)
	]), Color(0.24, 0.16, 0.28))
	draw_colored_polygon(PackedVector2Array([
		Vector2(545, 335), Vector2(640, 250), Vector2(735, 335), Vector2(680, 320), Vector2(640, 340), Vector2(600, 322)
	]), Color(0.96, 0.92, 0.90))
	# Dojo pillars and beams
	draw_rect(Rect2(100, 150, 34, 440), Color(0.32, 0.14, 0.10))
	draw_rect(Rect2(1146, 150, 34, 440), Color(0.32, 0.14, 0.10))
	draw_rect(Rect2(60, 130, 1160, 28), Color(0.46, 0.16, 0.12))
	# Swaying lanterns
	var sway := sin(_time * 2.2) * 5.0
	for lx in [240.0, 1040.0]:
		draw_line(Vector2(lx, 158), Vector2(lx + sway, 210), Color(0.15, 0.1, 0.1), 3.0)
		draw_circle(Vector2(lx + sway, 228), 22, Color(1.0, 0.35, 0.15))
		draw_circle(Vector2(lx + sway, 228), 12, Color(1.0, 0.85, 0.35))
	# Sakura petals
	for p in _particles:
		draw_circle(Vector2(p["x"], p["y"]), float(p["sz"]), Color(1.0, 0.72, 0.84, 0.65))
	# Wooden floor
	draw_rect(Rect2(0, 590, 1280, 130), Color(0.36, 0.20, 0.11))
	draw_rect(Rect2(0, 590, 1280, 8), Color(0.75, 0.50, 0.24))
	for x in range(0, 1280, 80):
		draw_line(Vector2(x, 598), Vector2(x - 35, 720), Color(0.24, 0.12, 0.07), 3.0)


func _draw_neon() -> void:
	_draw_sky_gradient(Color(0.04, 0.04, 0.14), Color(0.16, 0.06, 0.28))
	# City silhouettes + glowing windows
	var heights := [260, 340, 220, 390, 280, 350, 240, 310, 270]
	for i in range(heights.size()):
		var bx := float(i * 145)
		var bh := float(heights[i])
		draw_rect(Rect2(bx, 590.0 - bh, 132, bh), Color(0.08, 0.09, 0.18))
		for wy in range(int(590.0 - bh + 20), 560, 34):
			for wx in range(int(bx + 18), int(bx + 114), 28):
				var glow: Color = Color(0.15, 0.92, 0.88, 0.55) if (wx + wy) % 3 == 0 else Color(0.95, 0.22, 0.68, 0.45)
				draw_rect(Rect2(wx, wy, 12, 16), glow)
	# Neon arcade sign
	var pulse := 0.7 + 0.3 * sin(_time * 4.0)
	draw_rect(Rect2(470, 175, 340, 74), Color(0.06, 0.03, 0.12, 0.9))
	draw_rect(Rect2(470, 175, 340, 74), Color(0.1, 0.95, 0.9, pulse), false, 4.0)
	draw_rect(Rect2(482, 187, 316, 50), Color(0.98, 0.18, 0.62, pulse), false, 2.0)
	# Rain
	for p in _particles:
		draw_line(Vector2(p["x"], p["y"]), Vector2(float(p["x"]) - 3.0, float(p["y"]) + 16.0), Color(0.45, 0.85, 1.0, 0.35), 1.5)
	# Asphalt floor + neon trim
	draw_rect(Rect2(0, 590, 1280, 130), Color(0.10, 0.11, 0.16))
	draw_rect(Rect2(0, 590, 1280, 7), Color(0.15, 0.95, 0.90))
	for x in range(0, 1280, 64):
		draw_rect(Rect2(x, 608, 32, 8), Color(0.95, 0.20, 0.65, 0.65))


func _draw_rooftop() -> void:
	_draw_sky_gradient(Color(0.08, 0.05, 0.22), Color(0.32, 0.14, 0.48))
	# Moon
	draw_circle(Vector2(980, 165), 68, Color(0.92, 0.95, 1.0, 0.85))
	# Searchlight beams
	var angle := sin(_time * 1.1) * 0.25
	draw_colored_polygon(PackedVector2Array([
		Vector2(240, 590), Vector2(140 + angle * 250.0, 0), Vector2(310 + angle * 250.0, 0)
	]), Color(0.55, 0.85, 1.0, 0.09))
	# Skyline
	for i in range(10):
		var bx := float(i * 130)
		var bh := float(140 + ((i * 73) % 180))
		draw_rect(Rect2(bx, 590.0 - bh, 118, bh), Color(0.11, 0.10, 0.22))
	# Guardrail
	draw_rect(Rect2(0, 535, 1280, 6), Color(0.35, 0.42, 0.56))
	for rx in range(40, 1280, 120):
		draw_rect(Rect2(rx, 535, 8, 55), Color(0.28, 0.34, 0.46))
	# Steel rooftop floor
	draw_rect(Rect2(0, 590, 1280, 130), Color(0.16, 0.20, 0.28))
	draw_rect(Rect2(0, 590, 1280, 8), Color(0.42, 0.72, 0.95))


func _draw_volcano() -> void:
	_draw_sky_gradient(Color(0.18, 0.04, 0.04), Color(0.75, 0.22, 0.05))
	# Lava glow horizon
	draw_rect(Rect2(0, 515, 1280, 75), Color(1.0, 0.42, 0.05, 0.55))
	# Jagged obsidian cliffs
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 590), Vector2(140, 310), Vector2(310, 440), Vector2(450, 290), Vector2(610, 590)
	]), Color(0.14, 0.07, 0.08))
	draw_colored_polygon(PackedVector2Array([
		Vector2(690, 590), Vector2(860, 270), Vector2(1020, 420), Vector2(1160, 300), Vector2(1280, 590)
	]), Color(0.14, 0.07, 0.08))
	# Rising embers
	for p in _particles:
		draw_circle(Vector2(p["x"], p["y"]), float(p["sz"]), Color(1.0, 0.58, 0.12, 0.8))
	# Basalt temple floor
	draw_rect(Rect2(0, 590, 1280, 130), Color(0.18, 0.11, 0.11))
	draw_rect(Rect2(0, 590, 1280, 8), Color(1.0, 0.45, 0.10))


func _draw_throne() -> void:
	_draw_sky_gradient(Color(0.05, 0.01, 0.10), Color(0.24, 0.04, 0.30))
	var pulse := 0.55 + 0.45 * sin(_time * 3.0)
	# Cosmic portal behind boss throne
	draw_circle(Vector2(640, 330), 170, Color(0.45, 0.08, 0.65, 0.32 * pulse))
	draw_circle(Vector2(640, 330), 115, Color(1.0, 0.18, 0.38, 0.28 * pulse))
	draw_arc(Vector2(640, 330), 150, 0, TAU, 48, Color(0.95, 0.72, 0.18, 0.65), 4.0)
	# Obsidian pillars
	for px in [110.0, 330.0, 950.0, 1170.0]:
		draw_rect(Rect2(px - 22, 120, 44, 470), Color(0.10, 0.06, 0.16))
		draw_rect(Rect2(px - 8, 160, 16, 390), Color(0.95, 0.22, 0.45, 0.35 * pulse))
	# Energy embers
	for p in _particles:
		draw_circle(Vector2(p["x"], p["y"]), float(p["sz"]), Color(0.98, 0.25, 0.55, 0.75))
	# Throne arena floor
	draw_rect(Rect2(0, 590, 1280, 130), Color(0.09, 0.05, 0.14))
	draw_rect(Rect2(0, 590, 1280, 8), Color(0.96, 0.72, 0.18))
	draw_rect(Rect2(0, 598, 1280, 4), Color(0.96, 0.18, 0.42))
