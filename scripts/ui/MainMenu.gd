extends Control
## Main Menu with Play, Shop, Settings modal, Exit, coin balance, and animated fighter showcase.

const SpriteFactoryScript = preload("res://scripts/utils/SpriteFactory.gd")
const UIThemeScript = preload("res://scripts/utils/UITheme.gd")

@onready var arena_bg = $BGViewport/ArenaRenderer
@onready var showcase_player: AnimatedSprite2D = $ShowcaseLayer/PlayerPreview
@onready var showcase_boss: AnimatedSprite2D = $ShowcaseLayer/BossPreview
@onready var coin_icon: TextureRect = $TopRightCoins/HBox/CoinIcon
@onready var coins_lbl: Label = $TopRightCoins/HBox/CoinsLabel

@onready var play_btn: Button = $CenterMenu/Panel/VBox/PlayBtn
@onready var shop_btn: Button = $CenterMenu/Panel/VBox/ShopBtn
@onready var settings_btn: Button = $CenterMenu/Panel/VBox/SettingsBtn
@onready var exit_btn: Button = $CenterMenu/Panel/VBox/ExitBtn

@onready var settings_overlay: ColorRect = $SettingsOverlay
@onready var sfx_slider: HSlider = $SettingsOverlay/Center/Panel/VBox/SFXRow/SFXSlider
@onready var bgm_slider: HSlider = $SettingsOverlay/Center/Panel/VBox/BGMRow/BGMSlider
@onready var touch_mode_btn: Button = $SettingsOverlay/Center/Panel/VBox/TouchRow/TouchModeBtn
@onready var reset_btn: Button = $SettingsOverlay/Center/Panel/VBox/ResetBtn
@onready var close_settings_btn: Button = $SettingsOverlay/Center/Panel/VBox/CloseBtn

var _reset_confirm: bool = false


func _ready() -> void:
	AudioManager.play_bgm("menu")
	arena_bg.set_theme("neon")

	$CenterMenu/Panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.08, 0.08, 0.16, 0.92), Color(1.0, 0.72, 0.18), 16, 4))
	$TopRightCoins.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.94), Color(1.0, 0.84, 0.22), 12, 3))
	$SettingsOverlay/Center/Panel.add_theme_stylebox_override("panel", UIThemeScript.make_panel_style(Color(0.09, 0.10, 0.18, 0.98), Color(0.28, 0.82, 0.98), 16, 4))

	UIThemeScript.style_button(play_btn, Color(0.18, 0.78, 0.42), 26)
	UIThemeScript.style_button(shop_btn, Color(0.96, 0.62, 0.14), 24)
	UIThemeScript.style_button(settings_btn, Color(0.24, 0.64, 0.95), 24)
	UIThemeScript.style_button(exit_btn, Color(0.86, 0.24, 0.28), 22)

	UIThemeScript.style_button(touch_mode_btn, Color(0.32, 0.56, 0.92), 18)
	UIThemeScript.style_button(reset_btn, Color(0.85, 0.22, 0.24), 18)
	UIThemeScript.style_button(close_settings_btn, Color(0.20, 0.76, 0.45), 20)

	coin_icon.texture = SpriteFactoryScript.create_coin_texture(28)
	_update_coins(GameManager.coins)
	GameManager.coins_changed.connect(_update_coins)

	var p_data := GameManager.get_fighter_data()
	showcase_player.sprite_frames = SpriteFactoryScript.get_fighter_sprite_frames(p_data)
	showcase_player.scale = Vector2(3.6, 3.6)
	showcase_player.play("idle")

	var boss_data := GameManager.get_level_data(5)
	showcase_boss.sprite_frames = SpriteFactoryScript.get_fighter_sprite_frames(boss_data)
	showcase_boss.scale = Vector2(4.1, 4.1)
	showcase_boss.flip_h = true
	showcase_boss.play("idle")

	play_btn.pressed.connect(_on_play_pressed)
	shop_btn.pressed.connect(_on_shop_pressed)
	settings_btn.pressed.connect(_on_settings_pressed)
	exit_btn.pressed.connect(_on_exit_pressed)

	sfx_slider.value = GameManager.sfx_volume
	bgm_slider.value = GameManager.bgm_volume
	sfx_slider.value_changed.connect(_on_sfx_changed)
	bgm_slider.value_changed.connect(_on_bgm_changed)
	touch_mode_btn.pressed.connect(_on_touch_mode_pressed)
	reset_btn.pressed.connect(_on_reset_pressed)
	close_settings_btn.pressed.connect(_on_close_settings)

	_refresh_touch_label()
	settings_overlay.visible = false

	if OS.has_feature("web"):
		exit_btn.visible = false


func _update_coins(amount: int) -> void:
	coins_lbl.text = "%d COINS" % amount


func _on_play_pressed() -> void:
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://scenes/FighterSelect.tscn")


func _on_shop_pressed() -> void:
	AudioManager.play_sfx("click")
	get_tree().change_scene_to_file("res://scenes/Shop.tscn")


func _on_settings_pressed() -> void:
	AudioManager.play_sfx("click")
	_reset_confirm = false
	reset_btn.text = "RESET SAVE DATA"
	settings_overlay.visible = true


func _on_close_settings() -> void:
	AudioManager.play_sfx("click")
	GameManager.save_game()
	settings_overlay.visible = false


func _on_sfx_changed(val: float) -> void:
	GameManager.sfx_volume = val
	AudioManager.apply_volumes()


func _on_bgm_changed(val: float) -> void:
	GameManager.bgm_volume = val
	AudioManager.apply_volumes()


func _on_touch_mode_pressed() -> void:
	AudioManager.play_sfx("click")
	match GameManager.touch_controls_mode:
		"auto":
			GameManager.touch_controls_mode = "on"
		"on":
			GameManager.touch_controls_mode = "off"
		_:
			GameManager.touch_controls_mode = "auto"
	_refresh_touch_label()
	GameManager.save_game()


func _refresh_touch_label() -> void:
	touch_mode_btn.text = GameManager.touch_controls_mode.to_upper()


func _on_reset_pressed() -> void:
	if not _reset_confirm:
		_reset_confirm = true
		reset_btn.text = "CLICK AGAIN TO CONFIRM RESET"
		AudioManager.play_sfx("error")
		return
	GameManager.reset_progress()
	_reset_confirm = false
	reset_btn.text = "PROGRESS RESET!"
	AudioManager.play_sfx("buy")


func _on_exit_pressed() -> void:
	AudioManager.play_sfx("click")
	GameManager.save_game()
	get_tree().quit()
