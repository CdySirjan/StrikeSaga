class_name SpriteFactory
extends RefCounted
## Generates crisp pixel-arcade SpriteFrames and icons procedurally using Godot Image/ImageTexture.

static var _sprite_cache: Dictionary = {}
static var _icon_cache: Dictionary = {}


static func get_fighter_sprite_frames(data: Dictionary) -> SpriteFrames:
	var key := "%s_%s_%s_%s_%s" % [
		str(data.get("id", data.get("opponent_name", "fighter"))),
		str(data.get("primary_color", Color.RED)),
		str(data.get("secondary_color", Color.GOLD)),
		str(data.get("hair_style", "headband")),
		str(data.get("is_boss", false))
	]
	if _sprite_cache.has(key):
		return _sprite_cache[key]

	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var anim_specs := {
		"idle": {"fps": 6.0, "loop": true, "frames": 4},
		"walk": {"fps": 10.0, "loop": true, "frames": 4},
		"jump": {"fps": 6.0, "loop": false, "frames": 2},
		"attack_normal": {"fps": 14.0, "loop": false, "frames": 3},
		"attack_heavy": {"fps": 12.0, "loop": false, "frames": 4},
		"attack_special": {"fps": 12.0, "loop": false, "frames": 4},
		"block": {"fps": 8.0, "loop": true, "frames": 2},
		"hit": {"fps": 10.0, "loop": false, "frames": 2},
		"victory": {"fps": 6.0, "loop": true, "frames": 3},
		"defeat": {"fps": 4.0, "loop": false, "frames": 2}
	}

	for anim_name in anim_specs.keys():
		var anim_str: String = str(anim_name)
		sf.add_animation(anim_str)
		var spec: Dictionary = anim_specs[anim_name]
		sf.set_animation_speed(anim_str, float(spec["fps"]))
		sf.set_animation_loop(anim_str, bool(spec["loop"]))
		var count: int = int(spec["frames"])
		for f in range(count):
			var tex: ImageTexture = _draw_fighter_frame(data, anim_str, f, count)
			sf.add_frame(anim_str, tex)

	_sprite_cache[key] = sf
	return sf


static func get_preview_texture(data: Dictionary) -> ImageTexture:
	return _draw_fighter_frame(data, "idle", 0, 4)


static func create_projectile_texture(primary: Color, accent: Color, size: int = 28) -> ImageTexture:
	var key := "proj_%s_%s_%d" % [str(primary), str(accent), size]
	if _icon_cache.has(key):
		return _icon_cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center := Vector2(size * 0.5, size * 0.5)
	var r := size * 0.44
	for y in range(size):
		for x in range(size):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(center)
			if d <= r:
				var t := d / r
				var col := Color.WHITE.lerp(accent, clampf(t * 1.3, 0.0, 1.0)).lerp(primary, clampf((t - 0.45) * 1.8, 0.0, 1.0))
				col.a = clampf(1.2 - t, 0.25, 1.0)
				img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex


static func create_coin_texture(size: int = 32) -> ImageTexture:
	var key := "coin_%d" % size
	if _icon_cache.has(key):
		return _icon_cache[key]
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(size * 0.5, size * 0.5)
	var r := size * 0.42
	for y in range(size):
		for x in range(size):
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(c)
			if d <= r:
				if d > r - 2.2:
					img.set_pixel(x, y, Color(0.55, 0.30, 0.02))
				elif d > r - 4.5:
					img.set_pixel(x, y, Color(0.95, 0.68, 0.08))
				else:
					var col := Color(1.0, 0.88, 0.22)
					if p.x < c.x - 1 and p.y < c.y - 1:
						col = Color(1.0, 0.96, 0.62)
					img.set_pixel(x, y, col)
	# Center vertical coin slot
	_fill_rect(img, int(c.x - 2), int(c.y - r * 0.42), 4, int(r * 0.84), Color(0.80, 0.52, 0.04))
	var tex := ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex


static func _draw_fighter_frame(data: Dictionary, anim: String, frame_idx: int, total_frames: int) -> ImageTexture:
	var w := 64
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var primary: Color = data.get("primary_color", Color(0.9, 0.2, 0.2))
	var secondary: Color = data.get("secondary_color", Color(1.0, 0.7, 0.1))
	var accent: Color = data.get("accent_color", Color(1.0, 0.95, 0.5))
	var skin: Color = data.get("skin_color", Color(0.95, 0.78, 0.65))
	var hair_style: String = str(data.get("hair_style", "headband"))
	var is_boss: bool = bool(data.get("is_boss", false))
	var outline := Color(0.08, 0.07, 0.11, 1.0)

	# Pose parameters (fighter faces right by default)
	var bob_y := 0
	var lean_x := 0
	var stride := 0
	var front_arm := Vector2(8, 2)
	var back_arm := Vector2(-6, 3)
	var leg_lift := 0
	var aura := false
	var shield := false
	var hurt_flash := false
	var fallen := false
	var victory_pose := false

	match anim:
		"idle":
			bob_y = -1 if frame_idx % 2 == 1 else 0
			front_arm = Vector2(9, 1 + (frame_idx % 2))
			back_arm = Vector2(-5, 2 - (frame_idx % 2))
		"walk":
			var cycle: Array[int] = [-4, 0, 4, 0]
			stride = int(cycle[frame_idx % 4])
			bob_y = -1 if frame_idx % 2 == 1 else 0
			front_arm = Vector2(7 - stride / 2, 2)
			back_arm = Vector2(-5 + stride / 2, 2)
		"jump":
			bob_y = -4 if frame_idx == 0 else -1
			leg_lift = 4
			front_arm = Vector2(8, -5)
			back_arm = Vector2(-6, -4)
		"attack_normal":
			if frame_idx == 0:
				lean_x = -2
				front_arm = Vector2(3, 1)
			elif frame_idx == 1:
				lean_x = 4
				front_arm = Vector2(21, -1)
			else:
				lean_x = 2
				front_arm = Vector2(13, 1)
		"attack_heavy":
			if frame_idx == 0:
				lean_x = -4
				bob_y = 2
				front_arm = Vector2(-4, 4)
			elif frame_idx == 1:
				lean_x = 5
				bob_y = -2
				front_arm = Vector2(24, -4)
			elif frame_idx == 2:
				lean_x = 6
				bob_y = -1
				front_arm = Vector2(25, -2)
			else:
				lean_x = 2
				front_arm = Vector2(12, 2)
		"attack_special":
			aura = true
			if frame_idx == 0:
				bob_y = 2
				front_arm = Vector2(2, 4)
				back_arm = Vector2(-6, 4)
			elif frame_idx == 1 or frame_idx == 2:
				lean_x = 5
				front_arm = Vector2(22, 0)
				back_arm = Vector2(16, 2)
			else:
				lean_x = 2
				front_arm = Vector2(14, 1)
		"block":
			shield = true
			lean_x = -2
			bob_y = 1
			front_arm = Vector2(7, -3)
			back_arm = Vector2(5, 0)
		"hit":
			hurt_flash = frame_idx == 0
			lean_x = -5
			bob_y = 1
			front_arm = Vector2(-4, -2)
			back_arm = Vector2(-8, 4)
		"victory":
			victory_pose = true
			aura = frame_idx % 2 == 1
			bob_y = -2 if frame_idx == 1 else 0
			front_arm = Vector2(6, -14)
			back_arm = Vector2(-8, -10)
		"defeat":
			fallen = true

	if fallen:
		# Fallen pose near bottom
		var fy: int = 47 if frame_idx == 0 else 50
		_outlined_rect(img, 14, fy, 30, 10, primary, outline)
		_outlined_rect(img, 42, fy - 2, 10, 10, skin, outline)
		_outlined_rect(img, 10, fy + 3, 8, 7, secondary, outline)
		return ImageTexture.create_from_image(img)

	var cx := 27 + lean_x
	var cy := 28 + bob_y
	var torso_w := 16 if is_boss else 12
	var torso_h := 18 if is_boss else 15
	var head_sz := 12 if is_boss else 10

	# Boss cape / aura behind character
	if is_boss:
		_outlined_rect(img, cx - 12, cy - 2, 8, 22, Color(0.45, 0.08, 0.22), outline)
	if aura:
		_draw_aura_ring(img, cx, cy, accent)

	# Ground shadow
	_fill_rect(img, cx - 10, 58, 20, 3, Color(0, 0, 0, 0.35))

	# Legs
	var leg_y := cy + torso_h - 1
	var leg_h := 13 - leg_lift
	_outlined_rect(img, cx - 6 - stride, leg_y, 5, leg_h, secondary.darkened(0.2), outline)
	_outlined_rect(img, cx + 2 + stride, leg_y, 5, leg_h, secondary, outline)
	# Boots
	_outlined_rect(img, cx - 7 - stride, leg_y + leg_h - 4, 7, 4, outline.lightened(0.15), outline)
	_outlined_rect(img, cx + 2 + stride, leg_y + leg_h - 4, 8, 4, accent.darkened(0.25), outline)

	# Back arm
	_outlined_rect(img, cx + int(back_arm.x) - 3, cy + int(back_arm.y), 6, 5, skin.darkened(0.1), outline)

	# Torso + Belt
	var tx := cx - torso_w / 2
	_outlined_rect(img, tx, cy, torso_w, torso_h, primary, outline)
	_fill_rect(img, tx + 1, cy + torso_h - 4, torso_w - 2, 3, secondary)
	if is_boss:
		# Gold armor chest trim
		_fill_rect(img, tx + 2, cy + 2, torso_w - 4, 3, secondary)

	# Head
	var hx := cx - head_sz / 2
	var hy := cy - head_sz
	_outlined_rect(img, hx, hy, head_sz, head_sz, skin, outline)

	# Eyes (facing right)
	if hair_style == "visor":
		_fill_rect(img, hx + 4, hy + 3, head_sz - 4, 3, accent)
	else:
		_fill_rect(img, hx + head_sz - 4, hy + 4, 2, 2, Color.BLACK)
		_fill_rect(img, hx + head_sz - 4, hy + 4, 1, 1, Color.WHITE)

	# Headgear / Hair
	match hair_style:
		"headband":
			_fill_rect(img, hx, hy + 1, head_sz, 3, accent)
			_fill_rect(img, hx - 5, hy + 2, 5, 2, accent)
		"visor":
			_outlined_rect(img, hx - 1, hy - 2, head_sz + 2, 4, secondary, outline)
		"mohawk":
			_outlined_rect(img, cx - 2, hy - 5, 4, 5, accent, outline)
		"helmet":
			_outlined_rect(img, hx - 1, hy - 3, head_sz + 2, 5, secondary, outline)
			_fill_rect(img, hx + 2, hy - 5, 3, 3, accent)
		"crown":
			_outlined_rect(img, hx - 1, hy - 5, head_sz + 2, 5, secondary, outline)
			_fill_rect(img, hx + 1, hy - 7, 2, 2, accent)
			_fill_rect(img, hx + 5, hy - 8, 2, 3, accent)
			_fill_rect(img, hx + 9, hy - 7, 2, 2, accent)
		_:
			_outlined_rect(img, hx, hy - 3, head_sz, 4, secondary, outline)

	# Front arm / Fist
	var fx := cx + int(front_arm.x)
	var fy := cy + int(front_arm.y)
	_outlined_rect(img, cx + 2, cy + 2, maxi(4, fx - cx), 4, primary.lightened(0.1), outline)
	var fist_sz: int = 8 if (anim == "attack_heavy" and frame_idx in [1, 2]) else 6
	_outlined_rect(img, fx - 2, fy - 1, fist_sz, fist_sz, accent if anim.begins_with("attack") else skin, outline)

	# Attack slash / impact smear
	if anim == "attack_normal" and frame_idx == 1:
		_fill_rect(img, fx + 5, fy - 2, 8, 4, Color(1, 1, 1, 0.85))
		_fill_rect(img, fx + 7, fy - 1, 7, 2, accent)
	elif anim == "attack_heavy" and frame_idx in [1, 2]:
		_fill_rect(img, fx + 5, fy - 5, 11, 10, Color(accent.r, accent.g, accent.b, 0.8))
		_fill_rect(img, fx + 7, fy - 3, 9, 6, Color(1, 1, 1, 0.9))
	elif anim == "attack_special" and frame_idx in [1, 2]:
		_fill_rect(img, fx + 4, fy - 6, 14, 12, Color(accent.r, accent.g, accent.b, 0.85))
		_fill_rect(img, fx + 6, fy - 4, 10, 8, Color(1, 1, 1, 0.95))

	# Block energy shield
	if shield:
		var sx := cx + 11
		_fill_rect(img, sx, cy - 8, 4, 28, Color(0.35, 0.85, 1.0, 0.78))
		_fill_rect(img, sx + 1, cy - 6, 2, 24, Color(0.85, 0.98, 1.0, 0.9))

	# Victory sparkle
	if victory_pose and frame_idx == 1:
		_fill_rect(img, fx, fy - 5, 4, 4, Color(1, 1, 0.6))

	# Hit white flash
	if hurt_flash:
		for y in range(h):
			for x in range(w):
				var c := img.get_pixel(x, y)
				if c.a > 0.1:
					img.set_pixel(x, y, c.lerp(Color.WHITE, 0.65))

	return ImageTexture.create_from_image(img)


static func _outlined_rect(img: Image, x: int, y: int, rw: int, rh: int, fill: Color, outline: Color) -> void:
	_fill_rect(img, x - 1, y - 1, rw + 2, rh + 2, outline)
	_fill_rect(img, x, y, rw, rh, fill)


static func _fill_rect(img: Image, x: int, y: int, rw: int, rh: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for py in range(maxi(0, y), mini(h, y + rh)):
		for px in range(maxi(0, x), mini(w, x + rw)):
			if col.a >= 0.99:
				img.set_pixel(px, py, col)
			else:
				var dst := img.get_pixel(px, py)
				img.set_pixel(px, py, dst.blend(col))


static func _draw_aura_ring(img: Image, cx: int, cy: int, col: Color) -> void:
	var aura_col := Color(col.r, col.g, col.b, 0.42)
	for dy in range(-18, 22):
		for dx in range(-16, 17):
			var dist: float = sqrt(float(dx * dx) * 1.1 + float(dy * dy) * 0.65)
			if dist >= 12.5 and dist <= 16.5:
				var px := cx + dx
				var py := cy + dy
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, aura_col)
