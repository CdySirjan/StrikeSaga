extends Control
## Level progression screen showing 5 stages, opponent previews, rewards, and Boss stage.

const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const UIThemeScript = preload("res://scripts/utils/UITheme.gd")

@onready var coin_icon: TextureRect = $TopBar/CoinsPanel/HBox/CoinIcon
@onready var coins_lbl: Label = $TopBar/CoinsPanel/HBox/CoinsLabel
@onready var levels_row: HBoxContainer = $Content/LevelsRow
@onready var info_panel: PanelContainer = $Content/InfoPanel
@onready var info_title: Label = $Content/InfoPanel/HBox/Left/TitleLabel
@onready var info_stats: Label = $Content/InfoPanel/HBox/Left/StatsLabel
@onready var info_reward: Label = $Content/InfoPanel/HBox/Right/RewardLabel
@onready var info_buffs: Label = $Content/InfoPanel/HBox/Right/BuffsLabel

@onready var back_btn: Button = $BottomBar/BackBtn
@onready var shop_btn: Button = $BottomBar/ShopBtn
@onready var fight_btn: Button = $BottomBar/FightBtn

var _card_panels: Dictionary = {}


func _ready() -> void:
	AudioManager.play_bgm("menu")
	$TopBar/CoinsPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.94), Color(1.0, 0.84, 0.22), 12, 3))
	info_panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.09, 0.17, 0.94), Color(0.95, 0.56, 0.18), 14, 3))

	UIThemeScript.style_button(back_btn, Color(0.36, 0.40, 0.56), 20)
	UIThemeScript.style_button(shop_btn, Color(0.96, 0.62, 0.14), 20)
	UIThemeScript.style_button(fight_btn, Color(0.92, 0.22, 0.24), 26)

	coin_icon.texture = SpriteFactoryScript.create_coin_texture(26)
	coins_lbl.text = "%d COINS" % GameManager.coins

	if GameManager.current_level > GameManager.unlocked_level:
		GameManager.current_level = GameManager.unlocked_level

	_build_level_cards()
	_select_level(GameManager.current_level, false)

	back_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/FighterSelect.tscn")
	)
	shop_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/Shop.tscn")
	)
	fight_btn.pressed.connect(_on_fight_pressed)


func _build_level_cards() -> void:
	for lvl_data in GameManager.LEVELS:
		var lvl := int(lvl_data["level"])
		var unlocked := lvl <= GameManager.unlocked_level
		var cleared := GameManager.cleared_levels.has(lvl)
		var is_boss := bool(lvl_data["is_boss"])

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 8)
		card.add_child(vbox)

		var badge := Label.new()
		badge.text = ("FINAL BOSS" if is_boss else "LEVEL %d" % lvl) + ("  ✓" if cleared else "")
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", Color(1.0, 0.35, 0.45) if is_boss else Color(1.0, 0.85, 0.28))
		vbox.add_child(badge)

		var arena_lbl := Label.new()
		arena_lbl.text = str(lvl_data["name"])
		arena_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		arena_lbl.add_theme_font_size_override("font_size", 15)
		arena_lbl.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
		vbox.add_child(arena_lbl)

		var holder := Control.new()
		holder.custom_minimum_size = Vector2(140, 145)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(holder)

		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = SpriteFactoryScript.get_fighter_sprite_frames(lvl_data)
		sprite.position = Vector2(70, 78)
		sprite.scale = Vector2(2.6 if is_boss else 2.2, 2.6 if is_boss else 2.2)
		sprite.flip_h = true
		sprite.modulate = Color.WHITE if unlocked else Color(0.22, 0.22, 0.28, 0.85)
		sprite.play("idle")
		holder.add_child(sprite)

		var opp_lbl := Label.new()
		opp_lbl.text = str(lvl_data["opponent_name"]) if unlocked else "LOCKED"
		opp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		opp_lbl.add_theme_font_size_override("font_size", 20)
		vbox.add_child(opp_lbl)

		var stars := ""
		for _s in range(int(lvl_data["stars"])):
			stars += "★"
		var diff_lbl := Label.new()
		diff_lbl.text = "%s %s" % [stars, str(lvl_data["difficulty_label"])]
		diff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diff_lbl.add_theme_font_size_override("font_size", 14)
		diff_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.28))
		vbox.add_child(diff_lbl)

		var pick_btn := Button.new()
		pick_btn.text = "SELECT" if unlocked else "LOCKED"
		pick_btn.disabled = not unlocked
		UIThemeScript.style_button(pick_btn, Color(0.72, 0.18, 0.42) if is_boss else Color(0.24, 0.62, 0.94), 16)
		pick_btn.pressed.connect(func(): _select_level(lvl, true))
		vbox.add_child(pick_btn)

		levels_row.add_child(card)
		_card_panels[lvl] = card


func _select_level(lvl: int, play_sfx: bool) -> void:
	if lvl > GameManager.unlocked_level:
		return
	GameManager.current_level = lvl
	if play_sfx:
		AudioManager.play_sfx("click")

	for key in _card_panels.keys():
		var card: PanelContainer = _card_panels[key]
		var is_sel: bool = (int(key) == lvl)
		var is_boss: bool = (int(key) == 5)
		var border: Color = Color(1.0, 0.88, 0.22) if is_sel else (Color(0.78, 0.22, 0.42) if is_boss else Color(0.28, 0.32, 0.44))
		var bg: Color = Color(0.15, 0.16, 0.28, 0.96) if is_sel else Color(0.08, 0.09, 0.16, 0.90)
		card.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(bg, border, 12, 4 if is_sel else 2))

	var data := GameManager.get_level_data(lvl)
	var boss_tag := " [BOSS BATTLE]" if bool(data["is_boss"]) else ""
	info_title.text = "STAGE %d: %s — vs %s (%s)%s" % [lvl, str(data["name"]).to_upper(), data["opponent_name"], data["opponent_title"], boss_tag]
	info_stats.text = "Opponent HP: %d  |  Speed: %d  |  Heavy Dmg: %d  |  Best of 3 Rounds" % [int(data["max_hp"]), int(data["speed"]), int(data["heavy_damage"])]
	info_reward.text = "Win Reward: +%d Coins  |  2-0 Sweep Bonus: +%d Coins" % [int(data["reward_coins"]), int(data["sweep_bonus"])]

	var active: Array[String] = []
	if GameManager.health_potions > 0:
		active.append("Potions x%d" % GameManager.health_potions)
	if GameManager.temp_attack_buff:
		active.append("Fury Tonic (+25% ATK)")
	if GameManager.temp_defense_buff:
		active.append("Iron Shield (-25% DMG)")
	info_buffs.text = "Prepared Items: " + (", ".join(active) if not active.is_empty() else "None (Visit Shop to upgrade!)")


func _on_fight_pressed() -> void:
	AudioManager.play_sfx("round_start")
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")
