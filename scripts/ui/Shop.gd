extends Control
## In-game shop for permanent fighter upgrades, health recovery potions, and temporary match buffs.

const UPGRADE_ORDER: Array[String] = ["attack", "health", "speed", "special"]
const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const UIThemeScript = preload("res://scripts/utils/UITheme.gd")

@onready var coin_icon: TextureRect = $TopBar/CoinsPanel/HBox/CoinIcon
@onready var coins_lbl: Label = $TopBar/CoinsPanel/HBox/CoinsLabel
@onready var status_lbl: Label = $StatusLabel

@onready var perm_list: VBoxContainer = $Columns/PermPanel/VBox/List
@onready var temp_list: VBoxContainer = $Columns/TempPanel/VBox/List

@onready var back_btn: Button = $BottomBar/BackBtn
@onready var play_btn: Button = $BottomBar/PlayBtn

var _upgrade_rows: Dictionary = {}
var _potion_btn: Button
var _potion_info: Label
var _atk_buff_btn: Button
var _atk_buff_info: Label
var _def_buff_btn: Button
var _def_buff_info: Label


func _ready() -> void:
	AudioManager.play_bgm("menu")
	$TopBar/CoinsPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.94), Color(1.0, 0.84, 0.22), 12, 3))
	$Columns/PermPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.09, 0.17, 0.94), Color(0.28, 0.78, 0.98), 14, 3))
	$Columns/TempPanel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.09, 0.17, 0.94), Color(0.98, 0.56, 0.20), 14, 3))

	UIThemeScript.style_button(back_btn, Color(0.36, 0.40, 0.56), 20)
	UIThemeScript.style_button(play_btn, Color(0.18, 0.80, 0.44), 22)

	coin_icon.texture = SpriteFactoryScript.create_coin_texture(26)
	status_lbl.text = "Spend coins to power up your fighters!"

	_build_permanent_rows()
	_build_consumable_rows()
	_refresh_shop()

	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.upgrades_changed.connect(_refresh_shop)

	back_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
	)
	play_btn.pressed.connect(func():
		AudioManager.play_sfx("click")
		get_tree().change_scene_to_file("res://scenes/FighterSelect.tscn")
	)


func _build_permanent_rows() -> void:
	for key in UPGRADE_ORDER:
		var def: Dictionary = GameManager.UPGRADE_DEFS[key]
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.12, 0.13, 0.22, 0.92), Color(0.26, 0.34, 0.48), 10, 2))

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		box.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info)

		var title_lbl := Label.new()
		title_lbl.add_theme_font_size_override("font_size", 19)
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
		info.add_child(title_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(def["desc"])
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94))
		info.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(150, 46)
		UIThemeScript.style_button(buy_btn, Color(0.22, 0.72, 0.96), 16)
		buy_btn.pressed.connect(func(): _buy_perm(key))
		hbox.add_child(buy_btn)

		perm_list.add_child(box)
		_upgrade_rows[key] = {"title": title_lbl, "btn": buy_btn, "name": def["name"]}


func _build_consumable_rows() -> void:
	# 1. Health Recovery Potion
	var p_row := _create_item_row(
		"Healing Elixir",
		"Restores +45 HP during battle (Press H or tap Potion button). Max %d." % GameManager.MAX_HEALTH_POTIONS,
		Color(0.20, 0.80, 0.44),
		_on_buy_potion
	)
	_potion_info = p_row["status"]
	_potion_btn = p_row["btn"]

	# 2. Temporary Attack Buff
	var a_row := _create_item_row(
		"Fury Tonic (1 Match)",
		"Temporary +25% Attack & Special Damage for your next match.",
		Color(0.95, 0.34, 0.24),
		_on_buy_atk_buff
	)
	_atk_buff_info = a_row["status"]
	_atk_buff_btn = a_row["btn"]

	# 3. Temporary Defense Buff
	var d_row := _create_item_row(
		"Iron Shield (1 Match)",
		"Temporary -25% Incoming Damage for your next match.",
		Color(0.26, 0.66, 0.98),
		_on_buy_def_buff
	)
	_def_buff_info = d_row["status"]
	_def_buff_btn = d_row["btn"]


func _create_item_row(title: String, desc: String, btn_col: Color, callback: Callable) -> Dictionary:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.12, 0.13, 0.22, 0.92), Color(0.32, 0.36, 0.48), 10, 2))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	box.add_child(hbox)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(info)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.3))
	info.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.78, 0.84, 0.94))
	info.add_child(desc_lbl)

	var status_text := Label.new()
	status_text.add_theme_font_size_override("font_size", 14)
	status_text.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62))
	info.add_child(status_text)

	var buy_btn := Button.new()
	buy_btn.custom_minimum_size = Vector2(150, 48)
	UIThemeScript.style_button(buy_btn, btn_col, 16)
	buy_btn.pressed.connect(callback)
	hbox.add_child(buy_btn)

	temp_list.add_child(box)
	return {"status": status_text, "btn": buy_btn}


func _on_coins_changed(_amount: int) -> void:
	_refresh_shop()


func _refresh_shop() -> void:
	coins_lbl.text = "%d COINS" % GameManager.coins

	for key in UPGRADE_ORDER:
		var row: Dictionary = _upgrade_rows[key]
		var lvl := GameManager.get_upgrade_level(key)
		var is_max := lvl >= GameManager.MAX_UPGRADE_LEVEL
		var cost := GameManager.get_upgrade_cost(key)
		var title_lbl: Label = row["title"]
		var btn: Button = row["btn"]
		title_lbl.text = "%s  (Rank %d / %d)" % [row["name"], lvl, GameManager.MAX_UPGRADE_LEVEL]
		if is_max:
			btn.text = "MAXED"
			btn.disabled = true
		else:
			btn.text = "BUY (%d)" % cost
			btn.disabled = not GameManager.can_afford(cost)

	# Consumables
	_potion_info.text = "Owned: %d / %d" % [GameManager.health_potions, GameManager.MAX_HEALTH_POTIONS]
	if GameManager.health_potions >= GameManager.MAX_HEALTH_POTIONS:
		_potion_btn.text = "FULL"
		_potion_btn.disabled = true
	else:
		_potion_btn.text = "BUY (%d)" % GameManager.POTION_COST
		_potion_btn.disabled = not GameManager.can_afford(GameManager.POTION_COST)

	_atk_buff_info.text = "Status: ACTIVE FOR NEXT MATCH" if GameManager.temp_attack_buff else "Status: Inactive"
	if GameManager.temp_attack_buff:
		_atk_buff_btn.text = "ACTIVE"
		_atk_buff_btn.disabled = true
	else:
		_atk_buff_btn.text = "BUY (%d)" % GameManager.BUFF_ATTACK_COST
		_atk_buff_btn.disabled = not GameManager.can_afford(GameManager.BUFF_ATTACK_COST)

	_def_buff_info.text = "Status: ACTIVE FOR NEXT MATCH" if GameManager.temp_defense_buff else "Status: Inactive"
	if GameManager.temp_defense_buff:
		_def_buff_btn.text = "ACTIVE"
		_def_buff_btn.disabled = true
	else:
		_def_buff_btn.text = "BUY (%d)" % GameManager.BUFF_DEFENSE_COST
		_def_buff_btn.disabled = not GameManager.can_afford(GameManager.BUFF_DEFENSE_COST)


func _buy_perm(key: String) -> void:
	if GameManager.buy_upgrade(key):
		AudioManager.play_sfx("buy")
		_show_status("Upgraded %s!" % GameManager.UPGRADE_DEFS[key]["name"], Color(0.35, 1.0, 0.55))
	else:
		AudioManager.play_sfx("error")
		_show_status("Not enough coins!", Color(1.0, 0.35, 0.35))


func _on_buy_potion() -> void:
	if GameManager.buy_potion():
		AudioManager.play_sfx("buy")
		_show_status("Purchased Healing Elixir!", Color(0.35, 1.0, 0.55))
	else:
		AudioManager.play_sfx("error")
		_show_status("Cannot buy potion!", Color(1.0, 0.35, 0.35))


func _on_buy_atk_buff() -> void:
	if GameManager.buy_attack_buff():
		AudioManager.play_sfx("buy")
		_show_status("Fury Tonic activated for next match!", Color(1.0, 0.72, 0.25))
	else:
		AudioManager.play_sfx("error")
		_show_status("Not enough coins!", Color(1.0, 0.35, 0.35))


func _on_buy_def_buff() -> void:
	if GameManager.buy_defense_buff():
		AudioManager.play_sfx("buy")
		_show_status("Iron Shield activated for next match!", Color(0.42, 0.88, 1.0))
	else:
		AudioManager.play_sfx("error")
		_show_status("Not enough coins!", Color(1.0, 0.35, 0.35))


func _show_status(msg: String, col: Color) -> void:
	status_lbl.text = msg
	status_lbl.add_theme_color_override("font_color", col)
