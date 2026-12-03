extends Control
## Fighter selection screen displaying the 3 playable heroes, animated previews, and upgraded stats.

const FIGHTER_ORDER: Array[String] = ["blaze", "volt", "titan_rex"]
const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const UIThemeScript = preload("res://scripts/utils/UITheme.gd")

@onready var coin_icon: TextureRect = $TopBar/CoinsPanel/HBox/CoinIcon
@onready var coins_lbl: Label = $TopBar/CoinsPanel/HBox/CoinsLabel
@onready var cards_row: HBoxContainer = $Content/CardsRow
@onready var detail_panel: PanelContainer = $Content/DetailPanel
@onready var detail_name: Label = $Content/DetailPanel/HBox/InfoCol/NameLabel
@onready var detail_desc: Label = $Content/DetailPanel/HBox/InfoCol/DescLabel
@onready var detail_special: Label = $Content/DetailPanel/HBox/InfoCol/SpecialLabel
@onready var hp_bar: ProgressBar = $Content/DetailPanel/HBox/StatsCol/HPRow/Bar
@onready var spd_bar: ProgressBar = $Content/DetailPanel/HBox/StatsCol/SpeedRow/Bar
@onready var pwr_bar: ProgressBar = $Content/DetailPanel/HBox/StatsCol/PowerRow/Bar
@onready var sp_bar: ProgressBar = $Content/DetailPanel/HBox/StatsCol/SpecialRow/Bar

@onready var back_btn: Button = $BottomBar/BackBtn
@onready var shop_btn: Button = $BottomBar/ShopBtn
@onready var next_btn: Button = $BottomBar/NextBtn

var _card_panels: Dictionary = {}
var _card_sprites: Dictionary = {}


func _ready() -> void:
	AudioManager.play_bgm("menu")
	$TopBar/CoinsPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.94), Color(1.0, 0.84, 0.22), 12, 3))
	detail_panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.09, 0.17, 0.94), Color(0.32, 0.80, 0.98), 14, 3))

	UIThemeScript.style_progress_bar(hp_bar, Color(0.20, 0.85, 0.45))
	UIThemeScript.style_progress_bar(spd_bar, Color(0.22, 0.75, 0.98))
	UIThemeScript.style_progress_bar(pwr_bar, Color(0.96, 0.36, 0.24))
	UIThemeScript.style_progress_bar(sp_bar, Color(0.76, 0.34, 0.98))

	UIThemeScript.style_button(back_btn, Color(0.36, 0.40, 0.56), 20)
	UIThemeScript.style_button(shop_btn, Color(0.96, 0.62, 0.14), 20)
	UIThemeScript.style_button(next_btn, Color(0.18, 0.80, 0.44), 24)

	coin_icon.texture = SpriteFactoryScript.create_coin_texture(26)
	coins_lbl.text = "%d COINS" % GameManager.coins

	_build_fighter_cards()
	_select_fighter(GameManager.selected_fighter_id, false)

	back_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	shop_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/Shop.tscn")
	)
	next_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/LevelSelect.tscn")
	)


func _build_fighter_cards() -> void:
	for fid in FIGHTER_ORDER:
		var data := GameManager.get_fighter_data(fid)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(310, 290)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var vbox := VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 10)
		card.add_child(vbox)

		var name_lbl := Label.new()
		name_lbl.text = "%s" % data["name"]
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 28)
		name_lbl.add_theme_color_override("font_color", data["accent_color"])
		vbox.add_child(name_lbl)

		var title_lbl := Label.new()
		title_lbl.text = str(data["title"])
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94))
		vbox.add_child(title_lbl)

		var holder := Control.new()
		holder.custom_minimum_size = Vector2(180, 150)
		holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(holder)

		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = SpriteFactoryScript.get_fighter_sprite_frames(data)
		sprite.position = Vector2(90, 78)
		sprite.scale = Vector2(2.6, 2.6)
		sprite.play("idle")
		holder.add_child(sprite)

		var select_btn := Button.new()
		select_btn.text = "SELECT"
		UIThemeScript.style_button(select_btn, data["primary_color"], 18)
		select_btn.pressed.connect(func(): _select_fighter(fid, true))
		vbox.add_child(select_btn)

		cards_row.add_child(card)
		_card_panels[fid] = card
		_card_sprites[fid] = sprite


func _select_fighter(fid: String, play_fx: bool) -> void:
	GameManager.selected_fighter_id = fid
	GameManager.save_game()

	if play_fx:
		AudioManager.play_sfx("click")
		var spr: AnimatedSprite2D = _card_sprites.get(fid)
		if spr:
			spr.play("attack_special")
			await get_tree().create_timer(0.45).timeout
			if is_instance_valid(spr):
				spr.play("idle")

	for key in _card_panels.keys():
		var card: PanelContainer = _card_panels[key]
		var is_sel: bool = (str(key) == fid)
		var border: Color = Color(1.0, 0.88, 0.22) if is_sel else Color(0.28, 0.32, 0.44)
		var bg: Color = Color(0.14, 0.16, 0.28, 0.96) if is_sel else Color(0.08, 0.09, 0.16, 0.90)
		card.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(bg, border, 14, 4 if is_sel else 2))

	_refresh_details()


func _refresh_details() -> void:
	var stats := GameManager.get_player_stats(GameManager.temp_attack_buff, GameManager.temp_defense_buff)
	var base := GameManager.get_fighter_data()
	detail_name.text = "%s — %s" % [stats["name"], stats["title"]]
	detail_desc.text = str(base["description"])
	detail_special.text = "SPECIAL MOVE: %s (Damage: %d)" % [stats["special_name"], int(round(stats["special_damage"]))]

	hp_bar.max_value = 280.0
	hp_bar.value = float(stats["max_hp"])
	spd_bar.max_value = 450.0
	spd_bar.value = float(stats["speed"])
	pwr_bar.max_value = 60.0
	pwr_bar.value = float(stats["heavy_damage"])
	sp_bar.max_value = 95.0
	sp_bar.value = float(stats["special_damage"])
