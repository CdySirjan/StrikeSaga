extends Control
## Post-match victory/defeat screen with round summary, coin rewards, and progression actions.

const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const UIThemeScript = preload("res://scripts/utils/UITheme.gd")

@onready var panel: PanelContainer = $Center/Panel
@onready var banner_lbl: Label = $Center/Panel/VBox/BannerLabel
@onready var subtitle_lbl: Label = $Center/Panel/VBox/SubtitleLabel
@onready var fighter_sprite: AnimatedSprite2D = $Center/Panel/VBox/BodyRow/PreviewHolder/Sprite
@onready var stats_lbl: Label = $Center/Panel/VBox/BodyRow/DetailsCol/StatsLabel
@onready var rewards_lbl: Label = $Center/Panel/VBox/BodyRow/DetailsCol/RewardsLabel
@onready var balance_lbl: Label = $Center/Panel/VBox/BodyRow/DetailsCol/BalanceRow/BalanceLabel
@onready var coin_icon: TextureRect = $Center/Panel/VBox/BodyRow/DetailsCol/BalanceRow/CoinIcon

@onready var next_btn: Button = $Center/Panel/VBox/ButtonsRow/NextBtn
@onready var retry_btn: Button = $Center/Panel/VBox/ButtonsRow/RetryBtn
@onready var shop_btn: Button = $Center/Panel/VBox/ButtonsRow/ShopBtn
@onready var levels_btn: Button = $Center/Panel/VBox/ButtonsRow/LevelsBtn
@onready var menu_btn: Button = $Center/Panel/VBox/ButtonsRow/MenuBtn


func _ready() -> void:
	AudioManager.play_bgm("menu")
	var res := GameManager.last_match_result
	var won := bool(res.get("won", false))
	var lvl := int(res.get("level", GameManager.current_level))
	var opp_name := str(res.get("opponent_name", "OPPONENT"))
	var is_boss := bool(res.get("is_boss", false))
	var p_rounds := int(res.get("player_rounds", 0))
	var e_rounds := int(res.get("enemy_rounds", 0))

	var border := Color(1.0, 0.84, 0.22) if won else Color(0.95, 0.28, 0.28)
	panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.09, 0.17, 0.96), border, 18, 4))

	UIThemeScript.style_button(next_btn, Color(0.18, 0.80, 0.44), 19)
	UIThemeScript.style_button(retry_btn, Color(0.96, 0.56, 0.16), 19)
	UIThemeScript.style_button(shop_btn, Color(0.24, 0.66, 0.96), 19)
	UIThemeScript.style_button(levels_btn, Color(0.45, 0.48, 0.66), 18)
	UIThemeScript.style_button(menu_btn, Color(0.75, 0.24, 0.30), 18)

	coin_icon.texture = SpriteFactoryScript.create_coin_texture(28)

	if won:
		if is_boss:
			banner_lbl.text = "CHAMPION CROWNED!"
			subtitle_lbl.text = "You defeated Boss %s and conquered Turbo Clash Arcade!" % opp_name
		else:
			banner_lbl.text = "VICTORY!"
			subtitle_lbl.text = "Stage %d Clear — Defeated %s (%d - %d)" % [lvl, opp_name, p_rounds, e_rounds]
		banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.22))
	else:
		banner_lbl.text = "DEFEATED"
		subtitle_lbl.text = "%s prevailed in Stage %d (%d - %d)" % [opp_name, lvl, p_rounds, e_rounds]
		banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.32, 0.32))

	var p_data := GameManager.get_fighter_data()
	fighter_sprite.sprite_frames = SpriteFactoryScript.get_fighter_sprite_frames(p_data)
	fighter_sprite.scale = Vector2(3.2, 3.2)
	fighter_sprite.play("victory" if won else "defeat")

	stats_lbl.text = "Rounds: %d - %d   |   Damage Dealt: %d   |   Max Combo: %d Hits" % [
		p_rounds,
		e_rounds,
		int(res.get("damage_dealt", 0)),
		int(res.get("max_combo", 0))
	]

	var base_c := int(res.get("base_coins", 0))
	var sweep_c := int(res.get("sweep_bonus", 0))
	var first_c := int(res.get("first_clear_bonus", 0))
	var total_c := int(res.get("total_coins", 0))

	var lines: Array[String] = []
	lines.append("Match Reward: +%d Coins" % base_c)
	if sweep_c > 0:
		lines.append("Perfect 2-0 Sweep Bonus: +%d Coins" % sweep_c)
	if first_c > 0:
		lines.append("First Clear Bonus: +%d Coins" % first_c)
	lines.append("TOTAL EARNED: +%d Coins" % total_c)
	rewards_lbl.text = "\n".join(lines)
	balance_lbl.text = "Coin Balance: %d" % GameManager.coins

	var has_next := won and lvl < GameManager.LEVELS.size()
	next_btn.visible = has_next
	next_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		GameManager.current_level = lvl + 1
		get_tree().change_scene_to_file("res://scenes/Battle.tscn")
	)
	retry_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/Battle.tscn")
	)
	shop_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/Shop.tscn")
	)
	levels_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")
	)
	menu_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
