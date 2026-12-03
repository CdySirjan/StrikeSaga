extends CharacterBody2D
## Shared 2D arcade fighting mechanics: movement, jumping, attacks, combos, blocking, specials, and hitboxes.

const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const ProjectileScript = preload("res://scripts/fighters/Projectile.gd")

signal health_changed(current_hp: float, max_hp: float)
signal special_changed(current_sp: float, max_sp: float)
signal attack_landed(target: Node, damage: float, is_heavy: bool, is_special: bool, was_blocked: bool, hit_pos: Vector2)
signal combo_updated(combo_count: int)
signal fighter_defeated(fighter: Node)

enum State {
	IDLE,
	WALK,
	JUMP,
	ATTACK_NORMAL,
	ATTACK_HEAVY,
	ATTACK_SPECIAL,
	BLOCK,
	HITSTUN,
	VICTORY,
	DEFEAT
}

const GRAVITY := 1480.0
const ARENA_LEFT := 64.0
const ARENA_RIGHT := 1216.0
const SPECIAL_COST := 50.0
const MAX_SPECIAL := 100.0

var fighter_data: Dictionary = {}
var max_hp: float = 120.0
var current_hp: float = 120.0
var move_speed: float = 260.0
var jump_velocity: float = -590.0
var normal_damage: float = 12.0
var heavy_damage: float = 24.0
var special_damage: float = 38.0
var special_gain_mult: float = 1.0
var damage_taken_mult: float = 1.0
var special_type: String = "projectile"
var is_boss: bool = false

var current_sp: float = 50.0
var state: State = State.IDLE
var facing_right: bool = true
var opponent: Node2D = null
var controls_enabled: bool = false

# Attack & combo state
var _state_timer: float = 0.0
var _attack_elapsed: float = 0.0
var _hitbox_active: bool = false
var _hit_targets_this_swing: Array = []
var _combo_step: int = 0
var _queued_attack: String = ""
var _attack_is_heavy: bool = false
var _attack_is_special: bool = false
var _attack_damage: float = 0.0
var _attack_knockback: Vector2 = Vector2.ZERO
var _dash_velocity_x: float = 0.0
var _special_triggered: bool = false

# Combo counter tracking
var combo_count: int = 0
var _combo_reset_timer: float = 0.0

@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_hitbox: Area2D = $AttackHitbox
@onready var attack_hitbox_shape: CollisionShape2D = $AttackHitbox/CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox


func _ready() -> void:
	_setup_collision_layers()
	if attack_hitbox:
		attack_hitbox.monitoring = false
		attack_hitbox.area_entered.connect(_on_attack_hitbox_area_entered)


func _setup_collision_layers() -> void:
	if is_in_group("player"):
		collision_layer = 2
		collision_mask = 1
		if attack_hitbox:
			attack_hitbox.collision_layer = 8
			attack_hitbox.collision_mask = 32
		if hurtbox:
			hurtbox.collision_layer = 64
			hurtbox.collision_mask = 0
	else:
		collision_layer = 4
		collision_mask = 1
		if attack_hitbox:
			attack_hitbox.collision_layer = 16
			attack_hitbox.collision_mask = 64
		if hurtbox:
			hurtbox.collision_layer = 32
			hurtbox.collision_mask = 0


func initialize_fighter(data: Dictionary, start_pos: Vector2, face_right: bool) -> void:
	fighter_data = data.duplicate(true)
	max_hp = float(data.get("max_hp", 120.0))
	current_hp = max_hp
	move_speed = float(data.get("speed", 260.0))
	jump_velocity = float(data.get("jump_velocity", -590.0))
	normal_damage = float(data.get("normal_damage", 12.0))
	heavy_damage = float(data.get("heavy_damage", 24.0))
	special_damage = float(data.get("special_damage", 38.0))
	special_gain_mult = float(data.get("special_gain_mult", 1.0))
	damage_taken_mult = float(data.get("damage_taken_mult", 1.0))
	special_type = str(data.get("special_type", "projectile"))
	is_boss = bool(data.get("is_boss", false))

	if anim_sprite:
		anim_sprite.sprite_frames = SpriteFactoryScript.get_fighter_sprite_frames(fighter_data)
		var base_scale := 3.15 if is_boss else 2.6
		anim_sprite.scale = Vector2(base_scale, base_scale)
		anim_sprite.modulate = Color.WHITE
		anim_sprite.play("idle")

	reset_for_round(start_pos, face_right)


func reset_for_round(start_pos: Vector2, face_right: bool) -> void:
	global_position = start_pos
	velocity = Vector2.ZERO
	current_hp = max_hp
	current_sp = 50.0
	state = State.IDLE
	facing_right = face_right
	_state_timer = 0.0
	_attack_elapsed = 0.0
	_hitbox_active = false
	_hit_targets_this_swing.clear()
	_combo_step = 0
	_queued_attack = ""
	_dash_velocity_x = 0.0
	combo_count = 0
	_combo_reset_timer = 0.0
	if attack_hitbox:
		attack_hitbox.monitoring = false
	if anim_sprite:
		anim_sprite.modulate = Color.WHITE
		anim_sprite.play("idle")
	_apply_facing()
	health_changed.emit(current_hp, max_hp)
	special_changed.emit(current_sp, MAX_SPECIAL)


func _physics_process(delta: float) -> void:
	# Passive special meter trickle during active fight
	if controls_enabled and state != State.DEFEAT and state != State.VICTORY:
		_add_special(delta * 4.5 * special_gain_mult)

	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0 and combo_count > 0:
			combo_count = 0
			combo_updated.emit(0)

	# Gravity
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	match state:
		State.ATTACK_NORMAL, State.ATTACK_HEAVY, State.ATTACK_SPECIAL:
			_process_attack_state(delta)
		State.HITSTUN:
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _state_timer <= 0.0:
				state = State.IDLE
		State.VICTORY, State.DEFEAT:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_:
			if controls_enabled:
				_update_facing_toward_opponent()
				_handle_fighter_logic(delta)
			else:
				velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
				if is_on_floor() and state != State.VICTORY and state != State.DEFEAT:
					state = State.IDLE

	_apply_soft_pushback()
	move_and_slide()
	global_position.x = clampf(global_position.x, ARENA_LEFT, ARENA_RIGHT)
	_update_animation()


func _handle_fighter_logic(_delta: float) -> void:
	# Overridden by Player.gd and Enemy.gd
	pass


func _apply_soft_pushback() -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	if state == State.DEFEAT or opponent.get("state") == State.DEFEAT:
		return
	var dx := global_position.x - opponent.global_position.x
	var dy := absf(global_position.y - opponent.global_position.y)
	var opp_is_boss: bool = bool(opponent.get("is_boss"))
	var min_sep: float = 72.0 if (is_boss or opp_is_boss) else 56.0
	if absf(dx) < min_sep and dy < 65.0:
		var push_dir := 1.0 if dx >= 0.0 else -1.0
		velocity.x += push_dir * 180.0


func _update_facing_toward_opponent() -> void:
	if opponent == null or not is_instance_valid(opponent):
		return
	var should_face_right := opponent.global_position.x >= global_position.x
	if should_face_right != facing_right:
		facing_right = should_face_right
		_apply_facing()


func _apply_facing() -> void:
	var dir := 1.0 if facing_right else -1.0
	if anim_sprite:
		anim_sprite.flip_h = not facing_right
	if attack_hitbox:
		var base_x := 68.0 if is_boss else 54.0
		attack_hitbox.position.x = base_x * dir


func start_attack(kind: String) -> bool:
	if not controls_enabled:
		return false
	if state == State.HITSTUN or state == State.DEFEAT or state == State.VICTORY or state == State.BLOCK:
		return false

	# Combo queuing during active/late normal attack
	if state == State.ATTACK_NORMAL:
		if _attack_elapsed >= 0.12:
			_queued_attack = kind
		return false
	if state == State.ATTACK_HEAVY or state == State.ATTACK_SPECIAL:
		return false

	_update_facing_toward_opponent()
	_hit_targets_this_swing.clear()
	_attack_elapsed = 0.0
	_hitbox_active = false
	_special_triggered = false
	_queued_attack = ""
	var dir := 1.0 if facing_right else -1.0

	match kind:
		"normal":
			state = State.ATTACK_NORMAL
			_combo_step = (_combo_step % 3) + 1
			var mult := 1.0 + 0.12 * float(_combo_step - 1)
			_attack_damage = normal_damage * mult
			_attack_knockback = Vector2(210.0 * dir, -120.0) if _combo_step == 3 else Vector2(95.0 * dir, -30.0)
			_attack_is_heavy = false
			_attack_is_special = false
			_state_timer = 0.28
			_dash_velocity_x = dir * 90.0
			AudioManager.play_sfx("whoosh", 0.12)
			if anim_sprite:
				anim_sprite.play("attack_normal")
			return true
		"heavy":
			state = State.ATTACK_HEAVY
			_combo_step = 0
			_attack_damage = heavy_damage
			_attack_knockback = Vector2(360.0 * dir, -220.0)
			_attack_is_heavy = true
			_attack_is_special = false
			_state_timer = 0.48
			_dash_velocity_x = dir * 130.0
			AudioManager.play_sfx("whoosh", 0.08)
			if anim_sprite:
				anim_sprite.play("attack_heavy")
			return true
		"special":
			if current_sp < SPECIAL_COST:
				return false
			current_sp -= SPECIAL_COST
			special_changed.emit(current_sp, MAX_SPECIAL)
			state = State.ATTACK_SPECIAL
			_combo_step = 0
			_attack_damage = special_damage
			_attack_knockback = Vector2(420.0 * dir, -250.0)
			_attack_is_heavy = false
			_attack_is_special = true
			_state_timer = 0.50
			_dash_velocity_x = dir * (480.0 if special_type == "dash" else 60.0)
			AudioManager.play_sfx("special")
			if anim_sprite:
				anim_sprite.play("attack_special")
			return true

	return false


func _process_attack_state(delta: float) -> void:
	_attack_elapsed += delta
	_state_timer -= delta

	var active_start := 0.06
	var active_end := 0.19
	if state == State.ATTACK_HEAVY:
		active_start = 0.14
		active_end = 0.30
	elif state == State.ATTACK_SPECIAL:
		active_start = 0.10
		active_end = 0.34

	if state == State.ATTACK_SPECIAL and not _special_triggered and _attack_elapsed >= 0.12:
		_special_triggered = true
		_execute_special_effect()

	var should_monitor := _attack_elapsed >= active_start and _attack_elapsed <= active_end
	if should_monitor != _hitbox_active:
		_hitbox_active = should_monitor
		if attack_hitbox:
			attack_hitbox.monitoring = _hitbox_active

	if is_on_floor():
		if state == State.ATTACK_SPECIAL and special_type == "dash" and _attack_elapsed < 0.32:
			velocity.x = _dash_velocity_x
		else:
			velocity.x = move_toward(_dash_velocity_x, 0.0, 950.0 * _attack_elapsed)
			_dash_velocity_x = velocity.x

	if _state_timer <= 0.0:
		if attack_hitbox:
			attack_hitbox.monitoring = false
		_hitbox_active = false
		var next_atk := _queued_attack
		_queued_attack = ""
		state = State.IDLE
		if next_atk != "":
			start_attack(next_atk)


func _execute_special_effect() -> void:
	var dir := 1.0 if facing_right else -1.0
	var primary: Color = fighter_data.get("primary_color", Color.ORANGE_RED)
	var accent: Color = fighter_data.get("accent_color", Color.YELLOW)

	if special_type == "projectile":
		_spawn_projectile(dir, special_damage, 580.0, primary, accent, false, Vector2(46.0 * dir, -44.0))
	elif special_type == "shockwave":
		_spawn_projectile(dir, special_damage * 0.85, 420.0, primary, accent, true, Vector2(36.0 * dir, -24.0))
	elif special_type == "boss_nova":
		_spawn_projectile(dir, special_damage * 0.72, 520.0, primary, accent, false, Vector2(54.0 * dir, -52.0))
		_spawn_projectile(dir, special_damage * 0.68, 390.0, accent, Color.WHITE, true, Vector2(40.0 * dir, -24.0))


func _spawn_projectile(dir: float, dmg: float, spd: float, primary: Color, accent: Color, shockwave: bool, offset: Vector2) -> void:
	if get_parent() == null:
		return
	var proj = ProjectileScript.new()
	get_parent().add_child(proj)
	proj.global_position = global_position + offset
	proj.setup(self, dir, dmg, spd, primary, accent, shockwave)


func _on_attack_hitbox_area_entered(area: Area2D) -> void:
	if not _hitbox_active:
		return
	var target: Node = area.get_parent()
	if target == null or target == self or _hit_targets_this_swing.has(target):
		return
	if target.has_method("take_hit"):
		_hit_targets_this_swing.append(target)
		var was_blocked: bool = bool(target.call("take_hit", _attack_damage, _attack_knockback, _attack_is_heavy, _attack_is_special, self))
		var target_pos: Vector2 = (target as Node2D).global_position if target is Node2D else global_position
		var hit_pos: Vector2 = (global_position + target_pos) * 0.5 + Vector2(0, -45)
		notify_attack_hit(target, _attack_damage, _attack_is_heavy, _attack_is_special, was_blocked, hit_pos)


func notify_attack_hit(target: Node, raw_damage: float, is_heavy: bool, is_special: bool, was_blocked: bool, hit_pos: Vector2) -> void:
	var dealt := raw_damage * (0.25 if was_blocked else 1.0)
	_add_special((8.0 if not was_blocked else 4.0) * special_gain_mult)
	if not was_blocked:
		combo_count += 1
		_combo_reset_timer = 1.45
		combo_updated.emit(combo_count)
	attack_landed.emit(target, dealt, is_heavy, is_special, was_blocked, hit_pos)


func take_hit(raw_damage: float, knockback: Vector2, is_heavy: bool, is_special: bool, _attacker: Node) -> bool:
	if state == State.DEFEAT or state == State.VICTORY:
		return false

	var is_blocking := (state == State.BLOCK)
	var final_damage := raw_damage * damage_taken_mult

	if is_blocking:
		var chip := 0.35 if is_special else (0.25 if is_heavy else 0.18)
		final_damage *= chip
		_add_special(10.0 * special_gain_mult)
		velocity.x = knockback.x * 0.25
		AudioManager.play_sfx("block", 0.08)
		_flash_color(Color(0.45, 0.88, 1.0))
	else:
		_add_special(11.0 * special_gain_mult)
		velocity = knockback * (0.65 if is_boss else 1.0)
		state = State.HITSTUN
		_state_timer = 0.28 if is_heavy or is_special else 0.18
		_hitbox_active = false
		if attack_hitbox:
			attack_hitbox.monitoring = false
		AudioManager.play_sfx("hit_heavy" if (is_heavy or is_special) else "hit_light", 0.1)
		_flash_color(Color(1.0, 0.35, 0.35))
		if anim_sprite:
			anim_sprite.play("hit")

	current_hp = maxf(0.0, current_hp - final_damage)
	health_changed.emit(current_hp, max_hp)

	if current_hp <= 0.0:
		_enter_defeat()

	return is_blocking


func heal(amount: float) -> void:
	if state == State.DEFEAT:
		return
	current_hp = minf(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)
	_flash_color(Color(0.35, 1.0, 0.45))


func _enter_defeat() -> void:
	state = State.DEFEAT
	controls_enabled = false
	_hitbox_active = false
	if attack_hitbox:
		attack_hitbox.monitoring = false
	AudioManager.play_sfx("ko")
	if anim_sprite:
		anim_sprite.play("defeat")
	fighter_defeated.emit(self)


func set_victory() -> void:
	state = State.VICTORY
	controls_enabled = false
	_hitbox_active = false
	if attack_hitbox:
		attack_hitbox.monitoring = false
	if anim_sprite:
		anim_sprite.play("victory")


func _add_special(amount: float) -> void:
	if current_sp >= MAX_SPECIAL:
		return
	current_sp = minf(MAX_SPECIAL, current_sp + amount)
	special_changed.emit(current_sp, MAX_SPECIAL)


func _flash_color(col: Color) -> void:
	if not anim_sprite:
		return
	anim_sprite.modulate = col
	var tw := create_tween()
	tw.tween_property(anim_sprite, "modulate", Color.WHITE, 0.16)


func _update_animation() -> void:
	if not anim_sprite:
		return
	match state:
		State.ATTACK_NORMAL, State.ATTACK_HEAVY, State.ATTACK_SPECIAL, State.HITSTUN, State.VICTORY, State.DEFEAT:
			return
		State.BLOCK:
			if anim_sprite.animation != "block":
				anim_sprite.play("block")
		_:
			if not is_on_floor():
				if anim_sprite.animation != "jump":
					anim_sprite.play("jump")
			elif absf(velocity.x) > 18.0:
				if anim_sprite.animation != "walk":
					anim_sprite.play("walk")
			else:
				if anim_sprite.animation != "idle":
					anim_sprite.play("idle")
