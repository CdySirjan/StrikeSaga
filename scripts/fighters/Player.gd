extends "res://scripts/fighters/FighterBase.gd"
## Human-controlled fighter reading Godot Input Map actions (desktop & mobile touch).


func _ready() -> void:
	add_to_group("player")
	super._ready()


func _handle_fighter_logic(_delta: float) -> void:
	# Blocking takes priority when grounded
	if Input.is_action_pressed("block") and is_on_floor():
		state = State.BLOCK
		velocity.x = move_toward(velocity.x, 0.0, 1400.0 * _delta)
		return

	if state == State.BLOCK:
		state = State.IDLE

	# Attacks (can also chain during normal attack via start_attack)
	if Input.is_action_just_pressed("attack_special"):
		if start_attack("special"):
			return
	if Input.is_action_just_pressed("attack_heavy"):
		if start_attack("heavy"):
			return
	if Input.is_action_just_pressed("attack_normal"):
		if start_attack("normal"):
			return

	# Horizontal movement
	var move_dir := Input.get_axis("move_left", "move_right")
	velocity.x = move_dir * move_speed

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		state = State.JUMP
		AudioManager.play_sfx("jump", 0.06)
	elif is_on_floor():
		state = State.WALK if absf(move_dir) > 0.1 else State.IDLE


func _physics_process(delta: float) -> void:
	# Allow combo queuing even while in ATTACK_NORMAL
	if controls_enabled and state == State.ATTACK_NORMAL:
		if Input.is_action_just_pressed("attack_special"):
			start_attack("special")
		elif Input.is_action_just_pressed("attack_heavy"):
			start_attack("heavy")
		elif Input.is_action_just_pressed("attack_normal"):
			start_attack("normal")
	super._physics_process(delta)
