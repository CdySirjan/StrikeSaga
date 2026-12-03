extends Area2D
## Energy projectile or ground shockwave spawned by Special attacks.

const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")

signal hit_target(target: Node, damage: float, hit_pos: Vector2)

var direction: float = 1.0
var speed: float = 540.0
var damage: float = 30.0
var knockback_x: float = 340.0
var owner_fighter: Node = null
var is_shockwave: bool = false
var lifetime: float = 1.6
var _hit_done: bool = false

var _sprite: Sprite2D
var _shape: CollisionShape2D


func setup(p_owner: Node, dir: float, dmg: float, p_speed: float, primary: Color, accent: Color, shockwave: bool = false) -> void:
	owner_fighter = p_owner
	direction = signf(dir) if dir != 0.0 else 1.0
	damage = dmg
	speed = p_speed
	is_shockwave = shockwave

	if p_owner and p_owner.is_in_group("player"):
		collision_layer = 8
		collision_mask = 32
	else:
		collision_layer = 16
		collision_mask = 64

	_sprite = Sprite2D.new()
	_sprite.texture = SpriteFactoryScript.create_projectile_texture(primary, accent, 32 if shockwave else 26)
	_sprite.scale = Vector2(2.2, 1.4) if shockwave else Vector2(1.7, 1.7)
	add_child(_sprite)

	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 36) if shockwave else Vector2(36, 32)
	_shape.shape = rect
	add_child(_shape)

	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	if _sprite:
		_sprite.rotation += direction * delta * (3.0 if is_shockwave else 10.0)
	lifetime -= delta
	if lifetime <= 0.0 or position.x < -80.0 or position.x > 1360.0:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _hit_done:
		return
	var target: Node = area.get_parent()
	if target == null or target == owner_fighter:
		return
	if target.has_method("take_hit"):
		_hit_done = true
		var was_blocked: bool = bool(target.call("take_hit", damage, Vector2(direction * knockback_x, -160.0), false, true, owner_fighter))
		hit_target.emit(target, damage, global_position)
		if owner_fighter and owner_fighter.has_method("notify_attack_hit"):
			owner_fighter.call("notify_attack_hit", target, damage, false, true, was_blocked, global_position)
		queue_free()
