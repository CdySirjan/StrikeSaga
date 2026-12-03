extends "res://scripts/fighters/Enemy.gd"
## Final Level Boss with larger stature, Phase 2 rage boost, and multi-wave special attacks.

var _enraged: bool = false
var _rage_pulse: float = 0.0


func reset_for_round(start_pos: Vector2, face_right: bool) -> void:
	_enraged = false
	_rage_pulse = 0.0
	super.reset_for_round(start_pos, face_right)


func _physics_process(delta: float) -> void:
	if not _enraged and current_hp > 0.0 and current_hp <= max_hp * 0.5:
		_enraged = true
		move_speed *= 1.15
		special_gain_mult = 1.45
		AudioManager.play_sfx("special")

	if _enraged and anim_sprite and state != State.HITSTUN and state != State.DEFEAT:
		_rage_pulse += delta * 7.0
		var tint := 0.65 + 0.35 * sin(_rage_pulse)
		anim_sprite.modulate = Color(1.0, 0.72 + 0.28 * tint, 0.72 + 0.28 * tint)

	super._physics_process(delta)
