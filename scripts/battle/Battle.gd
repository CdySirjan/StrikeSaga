extends Node2D
## Main 2D arcade battle controller: 3-round match flow, HUD, effects, potions, pause, and mobile touch UI.

signal round_ended(winner: String, round_number: int)
signal match_ended(player_won: bool)

const ROUND_DURATION := 60.0
const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const ENEMY_SCENE := preload("res://scenes/Enemy.tscn")
const BOSS_SCENE := preload("res://scenes/Boss.tscn")
const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const UIThemeScript = preload("res://scripts/utils/UITheme.gd")

var _level_data: Dictionary = {}
var _player
var _enemy

var _round_num: int = 1
var _player_wins: int = 0
var _enemy_wins: int = 0
var _round_timer: float = ROUND_DURATION
var _round_active: bool = false
var _match_over: bool = false
var _shake_amount: float = 0.0

var _total_damage_dealt: float = 0.0
var _max_combo_achieved: int = 0
var _active_buffs: Dictionary = {}

@onready var arena_renderer = $ArenaRenderer
@onready var fighters_layer: Node2D = $FightersLayer
@onready var fx_layer: Node2D = $FXLayer
@onready var camera: Camera2D = $Camera2D

# HUD nodes
@onready var player_name_lbl: Label = $HUD/TopBar/PlayerPanel/VBox/HeaderRow/PlayerNameLabel
@onready var player_hp_bar: ProgressBar = $HUD/TopBar/PlayerPanel/VBox/PlayerHPBar
@onready var player_hp_text: Label = $HUD/TopBar/PlayerPanel/VBox/PlayerHPBar/HPLabel
@onready var player_sp_bar: ProgressBar = $HUD/TopBar/PlayerPanel/VBox/PlayerSPBar
@onready var player_pip_1: ColorRect = $HUD/TopBar/PlayerPanel/VBox/HeaderRow/Pips/Pip1
@onready var player_pip_2: ColorRect = $HUD/TopBar/PlayerPanel/VBox/HeaderRow/Pips/Pip2
@onready var buff_label: Label = $HUD/TopBar/PlayerPanel/VBox/BuffsRow/BuffLabel
@onready var potion_btn: Button = $HUD/TopBar/PlayerPanel/VBox/BuffsRow/PotionButton

@onready var level_lbl: Label = $HUD/TopBar/CenterPanel/VBox/LevelLabel
@onready var round_lbl: Label = $HUD/TopBar/CenterPanel/VBox/RoundLabel
@onready var timer_lbl: Label = $HUD/TopBar/CenterPanel/VBox/TimerLabel
@onready var coins_lbl: Label = $HUD/TopBar/CenterPanel/VBox/CoinsRow/CoinsLabel
@onready var coin_icon: TextureRect = $HUD/TopBar/CenterPanel/VBox/CoinsRow/CoinIcon

@onready var enemy_panel: PanelContainer = $HUD/TopBar/EnemyPanel
@onready var enemy_name_lbl: Label = $HUD/TopBar/EnemyPanel/VBox/HeaderRow/EnemyNameLabel
@onready var enemy_hp_bar: ProgressBar = $HUD/TopBar/EnemyPanel/VBox/EnemyHPBar
@onready var enemy_hp_text: Label = $HUD/TopBar/EnemyPanel/VBox/EnemyHPBar/HPLabel
@onready var enemy_sp_bar: ProgressBar = $HUD/TopBar/EnemyPanel/VBox/EnemySPBar
@onready var enemy_pip_1: ColorRect = $HUD/TopBar/EnemyPanel/VBox/HeaderRow/Pips/Pip1
@onready var enemy_pip_2: ColorRect = $HUD/TopBar/EnemyPanel/VBox/HeaderRow/Pips/Pip2

@onready var combo_label: Label = $HUD/ComboLabel
@onready var announce_label: Label = $HUD/AnnouncementLabel
@onready var pause_btn: Button = $HUD/PauseButton
@onready var touch_layer: Control = $HUD/TouchControls
@onready var pause_overlay: ColorRect = $HUD/PauseOverlay
@onready var resume_btn: Button = $HUD/PauseOverlay/Center/Panel/VBox/ResumeBtn
@onready var restart_btn: Button = $HUD/PauseOverlay/Center/Panel/VBox/RestartBtn
@onready var levels_btn: Button = $HUD/PauseOverlay/Center/Panel/VBox/LevelsBtn
@onready var menu_btn: Button = $HUD/PauseOverlay/Center/Panel/VBox/MenuBtn


func _ready() -> void:
	_level_data = GameManager.get_level_data()
	_active_buffs = GameManager.consume_match_buffs()

	arena_renderer.set_theme(str(_level_data.get("arena_theme", "dojo")))
	AudioManager.play_bgm("boss" if bool(_level_data.get("is_boss", false)) else "battle")

	_setup_hud_styles()
	_spawn_fighters()
	_setup_touch_controls()
	_connect_ui_signals()
	_update_coins_ui(GameManager.coins)
	GameManager.coins_changed.connect(_update_coins_ui)

	pause_overlay.visible = false
	combo_label.visible = false
	_start_round(1)


func _setup_hud_styles() -> void:
	var is_boss: bool = bool(_level_data.get("is_boss", false))
	UIThemeScript.style_progress_bar(player_hp_bar, Color(0.16, 0.85, 0.42), Color(0.08, 0.09, 0.14), Color.WHITE)
	UIThemeScript.style_progress_bar(player_sp_bar, Color(0.18, 0.72, 0.98), Color(0.08, 0.09, 0.14), Color(0.6, 0.9, 1.0))

	var enemy_bar_col := Color(0.88, 0.14, 0.42) if is_boss else Color(0.95, 0.28, 0.22)
	UIThemeScript.style_progress_bar(enemy_hp_bar, enemy_bar_col, Color(0.08, 0.09, 0.14), Color(1.0, 0.84, 0.25) if is_boss else Color.WHITE)
	UIThemeScript.style_progress_bar(enemy_sp_bar, Color(0.95, 0.56, 0.14), Color(0.08, 0.09, 0.14), Color(1.0, 0.78, 0.45))

	if is_boss:
		enemy_hp_bar.custom_minimum_size.y = 34
		enemy_panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.16, 0.04, 0.22, 0.94), Color(1.0, 0.72, 0.18), 12, 4))
	else:
		enemy_panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.90), Color(0.95, 0.30, 0.28), 10, 2))

	$HUD/TopBar/PlayerPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.90), Color(0.24, 0.80, 0.98), 10, 2))
	$HUD/TopBar/CenterPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.08, 0.15, 0.92), Color(0.96, 0.74, 0.22), 10, 2))
	$HUD/PauseOverlay/Center/Panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.98), Color(0.96, 0.74, 0.22), 16, 4))

	UIThemeScript.style_button(potion_btn, Color(0.18, 0.76, 0.42), 14)
	UIThemeScript.style_button(pause_btn, Color(0.32, 0.36, 0.52), 18)
	UIThemeScript.style_button(resume_btn, Color(0.20, 0.78, 0.45), 22)
	UIThemeScript.style_button(restart_btn, Color(0.95, 0.58, 0.16), 20)
	UIThemeScript.style_button(levels_btn, Color(0.22, 0.62, 0.95), 20)
	UIThemeScript.style_button(menu_btn, Color(0.85, 0.25, 0.28), 20)

	coin_icon.texture = SpriteFactoryScript.create_coin_texture(24)

	var p_data := GameManager.get_fighter_data()
	player_name_lbl.text = "%s (%s)" % [p_data["name"], p_data["title"]]
	var boss_prefix := "BOSS: " if is_boss else ""
	enemy_name_lbl.text = "%s%s (%s)" % [boss_prefix, _level_data["opponent_name"], _level_data["opponent_title"]]
	level_lbl.text = "LVL %d - %s" % [int(_level_data["level"]), str(_level_data["name"]).to_upper()]

	var buffs_txt: Array[String] = []
	if bool(_active_buffs.get("attack_buff", false)):
		buffs_txt.append("ATK +25%")
	if bool(_active_buffs.get("defense_buff", false)):
		buffs_txt.append("DEF +25%")
	buff_label.text = "ACTIVE: " + " | ".join(buffs_txt) if not buffs_txt.is_empty() else "NO TEMP BUFFS"
	_refresh_potion_btn()


func _spawn_fighters() -> void:
	var p_stats := GameManager.get_player_stats(
		bool(_active_buffs.get("attack_buff", false)),
		bool(_active_buffs.get("defense_buff", false))
	)
	_player = PLAYER_SCENE.instantiate()
	fighters_layer.add_child(_player)
	_player.initialize_fighter(p_stats, Vector2(310, 590), true)

	var is_boss: bool = bool(_level_data.get("is_boss", false))
	_enemy = BOSS_SCENE.instantiate() if is_boss else ENEMY_SCENE.instantiate()
	fighters_layer.add_child(_enemy)
	_enemy.initialize_fighter(_level_data, Vector2(970, 590), false)

	_player.opponent = _enemy
	_enemy.opponent = _player

	_player.health_changed.connect(_on_player_health_changed)
	_player.special_changed.connect(_on_player_special_changed)
	_player.attack_landed.connect(_on_fighter_attack_landed)
	_player.combo_updated.connect(_on_player_combo_updated)
	_player.fighter_defeated.connect(_on_fighter_defeated)

	_enemy.health_changed.connect(_on_enemy_health_changed)
	_enemy.special_changed.connect(_on_enemy_special_changed)
	_enemy.attack_landed.connect(_on_fighter_attack_landed)
	_enemy.fighter_defeated.connect(_on_fighter_defeated)


func _setup_touch_controls() -> void:
	touch_layer.visible = GameManager.should_show_touch_controls()
	if not touch_layer.visible:
		return

	$HUD/TouchControls/LeftCluster/BtnLeft.configure("move_left", "◀", Color(0.25, 0.72, 0.98))
	$HUD/TouchControls/LeftCluster/BtnRight.configure("move_right", "▶", Color(0.25, 0.72, 0.98))
	$HUD/TouchControls/LeftCluster/BtnJump.configure("jump", "▲", Color(0.32, 0.88, 0.55))

	$HUD/TouchControls/RightCluster/BtnNormal.configure("attack_normal", "ATK", Color(0.98, 0.65, 0.18))
	$HUD/TouchControls/RightCluster/BtnHeavy.configure("attack_heavy", "HVY", Color(0.95, 0.26, 0.26))
	$HUD/TouchControls/RightCluster/BtnSpecial.configure("attack_special", "SP", Color(0.68, 0.30, 0.98))
	$HUD/TouchControls/RightCluster/BtnBlock.configure("block", "BLK", Color(0.25, 0.84, 0.95))


func _connect_ui_signals() -> void:
	potion_btn.pressed.connect(_on_potion_pressed)
	pause_btn.pressed.connect(_toggle_pause)
	resume_btn.pressed.connect(_toggle_pause)
	restart_btn.pressed.connect(_on_restart_pressed)
	levels_btn.pressed.connect(_on_levels_pressed)
	menu_btn.pressed.connect(_on_menu_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_game"):
		_toggle_pause()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H:
		_on_potion_pressed()


func _process(delta: float) -> void:
	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 36.0)
		camera.offset = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
	else:
		camera.offset = Vector2.ZERO

	if _round_active and not _match_over:
		_round_timer = maxf(0.0, _round_timer - delta)
		timer_lbl.text = "%02d" % int(ceil(_round_timer))
		if _round_timer <= 10.0:
			timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.28))
		else:
			timer_lbl.add_theme_color_override("font_color", Color.WHITE)
		if _round_timer <= 0.0:
			_handle_time_up()


func _start_round(round_index: int) -> void:
	_round_num = round_index
	_round_timer = ROUND_DURATION
	_round_active = false
	round_lbl.text = "ROUND %d" % _round_num
	timer_lbl.text = "%02d" % int(ROUND_DURATION)
	timer_lbl.add_theme_color_override("font_color", Color.WHITE)

	_player.controls_enabled = false
	_enemy.controls_enabled = false
	_player.reset_for_round(Vector2(310, 590), true)
	_enemy.reset_for_round(Vector2(970, 590), false)
	_refresh_potion_btn()

	_show_announcement("ROUND %d" % _round_num, Color(1.0, 0.88, 0.25))
	AudioManager.play_sfx("round_start")
	await get_tree().create_timer(1.15).timeout
	if _match_over or not is_inside_tree():
		return
	_show_announcement("FIGHT!", Color(1.0, 0.36, 0.22))
	_round_active = true
	_player.controls_enabled = true
	_enemy.controls_enabled = true
	_refresh_potion_btn()
	await get_tree().create_timer(0.75).timeout
	if is_inside_tree() and _round_active:
		announce_label.visible = false


func _on_fighter_defeated(fighter: Node) -> void:
	if not _round_active or _match_over:
		return
	_round_active = false
	_player.controls_enabled = false
	_enemy.controls_enabled = false
	_shake_amount = 14.0

	if fighter == _enemy:
		_player.set_victory()
		_finish_round("player", "K.O.!")
	else:
		_enemy.set_victory()
		_finish_round("enemy", "K.O.!")


func _handle_time_up() -> void:
	if not _round_active or _match_over:
		return
	_round_active = false
	_player.controls_enabled = false
	_enemy.controls_enabled = false

	var p_pct: float = float(_player.current_hp) / maxf(1.0, float(_player.max_hp))
	var e_pct: float = float(_enemy.current_hp) / maxf(1.0, float(_enemy.max_hp))
	if is_equal_approx(p_pct, e_pct):
		_finish_round("draw", "TIME UP - DRAW!")
	elif p_pct > e_pct:
		_player.set_victory()
		_finish_round("player", "TIME UP!")
	else:
		_enemy.set_victory()
		_finish_round("enemy", "TIME UP!")


func _finish_round(winner: String, banner: String) -> void:
	_refresh_potion_btn()
	_show_announcement(banner, Color(1.0, 0.82, 0.22))

	if winner == "player":
		_player_wins += 1
	elif winner == "enemy":
		_enemy_wins += 1

	_update_round_pips()
	round_ended.emit(winner, _round_num)

	await get_tree().create_timer(1.3).timeout
	if not is_inside_tree():
		return

	if _player_wins >= 2 or _enemy_wins >= 2:
		_conclude_match(_player_wins >= 2)
		return

	if winner == "player":
		_show_announcement("YOU WIN THE ROUND!", Color(0.32, 0.96, 0.55))
	elif winner == "enemy":
		_show_announcement("OPPONENT WINS THE ROUND", Color(1.0, 0.36, 0.36))
	else:
		_show_announcement("DRAW ROUND - REMATCH!", Color(0.95, 0.85, 0.4))

	await get_tree().create_timer(1.25).timeout
	if not is_inside_tree():
		return
	_start_round(_round_num + 1 if winner != "draw" else _round_num)


func _conclude_match(player_won: bool) -> void:
	_match_over = true
	match_ended.emit(player_won)
	if player_won:
		_show_announcement("MATCH VICTORY!", Color(1.0, 0.88, 0.22))
		AudioManager.play_sfx("victory")
	else:
		_show_announcement("DEFEATED!", Color(1.0, 0.28, 0.28))
		AudioManager.play_sfx("defeat")

	GameManager.record_match_result(player_won, _player_wins, _enemy_wins, _total_damage_dealt, _max_combo_achieved)
	await get_tree().create_timer(1.85).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/ResultScreen.tscn")


func _update_round_pips() -> void:
	var lit := Color(1.0, 0.84, 0.16)
	var dim := Color(0.24, 0.26, 0.34)
	player_pip_1.color = lit if _player_wins >= 1 else dim
	player_pip_2.color = lit if _player_wins >= 2 else dim
	enemy_pip_1.color = lit if _enemy_wins >= 1 else dim
	enemy_pip_2.color = lit if _enemy_wins >= 2 else dim


func _show_announcement(text: String, col: Color) -> void:
	announce_label.text = text
	announce_label.add_theme_color_override("font_color", col)
	announce_label.visible = true
	announce_label.scale = Vector2(0.7, 0.7)
	announce_label.pivot_offset = announce_label.size * 0.5
	var tw := create_tween()
	tw.tween_property(announce_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_player_health_changed(hp: float, max_v: float) -> void:
	player_hp_bar.max_value = max_v
	player_hp_bar.value = hp
	player_hp_text.text = "%d / %d" % [int(ceil(hp)), int(round(max_v))]


func _on_player_special_changed(sp: float, max_v: float) -> void:
	player_sp_bar.max_value = max_v
	player_sp_bar.value = sp


func _on_enemy_health_changed(hp: float, max_v: float) -> void:
	enemy_hp_bar.max_value = max_v
	enemy_hp_bar.value = hp
	enemy_hp_text.text = "%d / %d" % [int(ceil(hp)), int(round(max_v))]


func _on_enemy_special_changed(sp: float, max_v: float) -> void:
	enemy_sp_bar.max_value = max_v
	enemy_sp_bar.value = sp


func _on_player_combo_updated(count: int) -> void:
	if count >= 2:
		_max_combo_achieved = maxi(_max_combo_achieved, count)
		combo_label.text = "%d HIT COMBO!" % count
		combo_label.visible = true
		combo_label.scale = Vector2(1.25, 1.25)
		var tw := create_tween()
		tw.tween_property(combo_label, "scale", Vector2.ONE, 0.14)
	else:
		combo_label.visible = false


func _on_fighter_attack_landed(target: Node, damage: float, is_heavy: bool, is_special: bool, was_blocked: bool, hit_pos: Vector2) -> void:
	if target == _enemy:
		_total_damage_dealt += damage

	if is_heavy or is_special:
		_shake_amount = 9.0 if is_special else 6.0
	elif not was_blocked:
		_shake_amount = 3.0

	_spawn_floating_hit_text(hit_pos, damage, is_heavy, is_special, was_blocked)
	_spawn_hit_spark(hit_pos, Color(0.4, 0.88, 1.0) if was_blocked else (Color(1.0, 0.85, 0.2) if is_special else Color(1.0, 0.42, 0.2)))


func _spawn_floating_hit_text(pos: Vector2, damage: float, is_heavy: bool, is_special: bool, was_blocked: bool, is_heal: bool = false) -> void:
	var lbl := Label.new()
	if is_heal:
		lbl.text = "+%d HP!" % int(round(damage))
	else:
		var prefix := "BLOCK " if was_blocked else ("SPECIAL! " if is_special else ("CRIT! " if is_heavy else ""))
		lbl.text = "%s-%d" % [prefix, int(round(damage))]
	lbl.position = pos + Vector2(-40, -25)
	lbl.add_theme_font_size_override("font_size", 24 if (is_heavy or is_special or is_heal) else 19)
	var col: Color = Color(0.35, 1.0, 0.45) if is_heal else (Color(0.45, 0.9, 1.0) if was_blocked else (Color(1.0, 0.9, 0.25) if is_special else Color(1.0, 0.38, 0.25)))
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	fx_layer.add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.55)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(lbl.queue_free)


func _spawn_hit_spark(pos: Vector2, col: Color) -> void:
	var spark := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(8):
		var a := float(i) * TAU / 8.0
		var r := 24.0 if i % 2 == 0 else 9.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	spark.polygon = pts
	spark.color = col
	spark.position = pos
	fx_layer.add_child(spark)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(spark, "scale", Vector2(1.7, 1.7), 0.16)
	tw.tween_property(spark, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(spark.queue_free)


func _on_potion_pressed() -> void:
	if not _round_active or _match_over or _player == null:
		return
	if _player.current_hp >= _player.max_hp:
		return
	if GameManager.use_health_potion():
		_player.heal(45.0)
		AudioManager.play_sfx("heal")
		_spawn_floating_hit_text(_player.global_position + Vector2(0, -90), 45.0, false, false, false, true)
		_refresh_potion_btn()


func _refresh_potion_btn() -> void:
	var count := GameManager.health_potions
	potion_btn.text = "HEAL POTION [H] (x%d)" % count
	potion_btn.disabled = count <= 0 or not _round_active or _match_over


func _update_coins_ui(amount: int) -> void:
	coins_lbl.text = str(amount)


func _toggle_pause() -> void:
	if _match_over:
		return
	var paused := not get_tree().paused
	get_tree().paused = paused
	pause_overlay.visible = paused
	AudioManager.play_sfx("click")


func _on_restart_pressed() -> void:
	get_tree().paused = false
	AudioManager.play_sfx("click")
	get_tree().reload_current_scene()


func _on_levels_pressed() -> void:
	get_tree().paused = false
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")


func _on_menu_pressed() -> void:
	get_tree().paused = false
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
