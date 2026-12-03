extends "res://scripts/fighters/FighterBase.gd"
## AI-controlled opponent with difficulty scaling across levels 1-5.

var ai_level: int = 1

var _decision_timer: float = 0.0
var _desired_move: float = 0.0
var _block_timer: float = 0.0
var _dodge_cooldown: float = 0.0
var _combo_followup_pending: int = 0


func _ready() -> void:
	add_to_group("enemy")
	super._ready()


func initialize_fighter(data: Dictionary, start_pos: Vector2, face_right: bool) -> void:
	ai_level = clampi(int(data.get("ai_level", 1)), 1, 5)
	super.initialize_fighter(data, start_pos, face_right)


func reset_for_round(start_pos: Vector2, face_right: bool) -> void:
	_decision_timer = 0.15
	_desired_move = 0.0
	_block_timer = 0.0
	_dodge_cooldown = 0.0
	_combo_followup_pending = 0
	super.reset_for_round(start_pos, face_right)


func _handle_fighter_logic(delta: float) -> void:
	if opponent == null or not is_instance_valid(opponent):
		velocity.x = 0.0
		return

	_dodge_cooldown = maxf(0.0, _dodge_cooldown - delta)

	if _block_timer > 0.0:
		_block_timer -= delta
		state = State.BLOCK
		velocity.x = move_toward(velocity.x, 0.0, 1300.0 * delta)
		return
	elif state == State.BLOCK:
		state = State.IDLE

	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_evaluate_ai_decision()

	velocity.x = _desired_move * move_speed
	if is_on_floor():
		state = State.WALK if absf(_desired_move) > 0.1 else State.IDLE


func _physics_process(delta: float) -> void:
	# Combo follow-up while mid-normal attack at higher AI levels
	if controls_enabled and state == State.ATTACK_NORMAL and _combo_followup_pending > 0 and _attack_elapsed >= 0.14:
		_combo_followup_pending -= 1
		if ai_level >= 3 and _combo_followup_pending == 0 and randf() < 0.55:
			start_attack("heavy")
		else:
			start_attack("normal")
	super._physics_process(delta)


func _evaluate_ai_decision() -> void:
	# Decision cadence speeds up with AI level
	var base_interval := lerpf(0.42, 0.12, float(ai_level - 1) / 4.0)
	_decision_timer = base_interval * randf_range(0.8, 1.15)

	var dx := opponent.global_position.x - global_position.x
	var abs_dx := absf(dx)
	var dir_to_player := 1.0 if dx >= 0.0 else -1.0
	var attack_range := 105.0 if is_boss else 86.0

	var opp_state = opponent.get("state")
	var opp_attacking: bool = opp_state != null and opp_state in [State.ATTACK_NORMAL, State.ATTACK_HEAVY, State.ATTACK_SPECIAL]

	# 1. Defensive reaction: Block or Jump/Dodge incoming attack
	if opp_attacking and abs_dx < 155.0:
		var block_chance := 0.10 + float(ai_level) * 0.12
		if randf() < block_chance and is_on_floor():
			_block_timer = randf_range(0.25, 0.48)
			_desired_move = 0.0
			return
		var dodge_chance := 0.06 + float(ai_level) * 0.07
		if randf() < dodge_chance and _dodge_cooldown <= 0.0 and is_on_floor():
			_dodge_cooldown = 1.6
			if randf() < 0.55:
				velocity.y = jump_velocity
				_desired_move = -dir_to_player * 0.9
				AudioManager.play_sfx("jump", 0.08)
			else:
				_desired_move = -dir_to_player * 1.15
			return

	# 2. Occasional jump over ranged special or random jump approach
	if abs_dx > 180.0 and abs_dx < 420.0 and opp_state == State.ATTACK_SPECIAL:
		if is_on_floor() and randf() < (0.15 + 0.12 * float(ai_level)):
			velocity.y = jump_velocity
			_desired_move = dir_to_player
			AudioManager.play_sfx("jump", 0.08)
			return

	# 3. Special attack usage when ready
	if current_sp >= SPECIAL_COST and abs_dx < (420.0 if special_type in ["projectile", "boss_nova", "dash"] else 170.0):
		var sp_chance := 0.14 + float(ai_level) * 0.11
		if randf() < sp_chance:
			_desired_move = 0.0
			start_attack("special")
			return

	# 4. Melee attacks when in range
	if abs_dx <= attack_range:
		_desired_move = 0.0
		var aggro := 0.45 + float(ai_level) * 0.10
		if randf() < aggro:
			var heavy_chance := 0.25 + float(ai_level) * 0.05
			if randf() < heavy_chance:
				start_attack("heavy")
			else:
				_combo_followup_pending = mini(2, ai_level - 1) if randf() < (0.20 * float(ai_level)) else 0
				start_attack("normal")
			return
		elif _dodge_cooldown <= 0.0 and randf() < 0.25:
			# Brief spacing step back
			_dodge_cooldown = 1.4
			_desired_move = -dir_to_player * 0.7
			return

	# 5. Approach player (with occasional jump-in at higher levels)
	_desired_move = dir_to_player
	if ai_level >= 2 and is_on_floor() and abs_dx > 190.0 and randf() < (0.04 * float(ai_level)):
		velocity.y = jump_velocity
		AudioManager.play_sfx("jump", 0.08)
