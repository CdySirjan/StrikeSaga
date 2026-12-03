extends Node
## Central game state, progression, economy, upgrades, and JSON save/load manager.

signal coins_changed(new_amount: int)
signal upgrades_changed
signal progress_changed
signal settings_changed

const SAVE_PATH := "user://save_data.json"
const MAX_UPGRADE_LEVEL := 5
const MAX_HEALTH_POTIONS := 3

const FIGHTERS := {
	"blaze": {
		"id": "blaze",
		"name": "BLAZE",
		"title": "Crimson Dragon",
		"description": "Balanced martial artist with fast combos and a Dragon Fireball special.",
		"max_hp": 120.0,
		"speed": 265.0,
		"jump_velocity": -590.0,
		"normal_damage": 12.0,
		"heavy_damage": 24.0,
		"special_damage": 38.0,
		"special_name": "Dragon Fireball",
		"special_type": "projectile",
		"primary_color": Color(0.95, 0.24, 0.18),
		"secondary_color": Color(1.0, 0.72, 0.15),
		"accent_color": Color(1.0, 0.92, 0.55),
		"skin_color": Color(0.96, 0.78, 0.64),
		"hair_style": "headband"
	},
	"volt": {
		"id": "volt",
		"name": "VOLT",
		"title": "Cyber Striker",
		"description": "Blazing fast cyber ninja with rapid hits and a Thunder Surge dash.",
		"max_hp": 105.0,
		"speed": 315.0,
		"jump_velocity": -625.0,
		"normal_damage": 11.0,
		"heavy_damage": 21.0,
		"special_damage": 40.0,
		"special_name": "Thunder Surge",
		"special_type": "dash",
		"primary_color": Color(0.10, 0.74, 0.96),
		"secondary_color": Color(0.12, 0.18, 0.36),
		"accent_color": Color(0.98, 0.95, 0.28),
		"skin_color": Color(0.90, 0.76, 0.68),
		"hair_style": "visor"
	},
	"titan_rex": {
		"id": "titan_rex",
		"name": "REX",
		"title": "Iron Brawler",
		"description": "Armored powerhouse with high health and a Seismic Slam shockwave.",
		"max_hp": 145.0,
		"speed": 230.0,
		"jump_velocity": -555.0,
		"normal_damage": 14.0,
		"heavy_damage": 29.0,
		"special_damage": 44.0,
		"special_name": "Seismic Slam",
		"special_type": "shockwave",
		"primary_color": Color(0.18, 0.78, 0.42),
		"secondary_color": Color(0.24, 0.28, 0.34),
		"accent_color": Color(1.0, 0.58, 0.12),
		"skin_color": Color(0.84, 0.64, 0.48),
		"hair_style": "mohawk"
	}
}

const LEVELS := [
	{
		"level": 1,
		"name": "Dojo Courtyard",
		"opponent_name": "KAITO",
		"opponent_title": "Dojo Rookie",
		"difficulty_label": "EASY",
		"stars": 1,
		"is_boss": false,
		"max_hp": 110.0,
		"speed": 205.0,
		"normal_damage": 8.0,
		"heavy_damage": 15.0,
		"special_damage": 24.0,
		"special_type": "dash",
		"ai_level": 1,
		"reward_coins": 60,
		"sweep_bonus": 30,
		"arena_theme": "dojo",
		"primary_color": Color(0.75, 0.68, 0.52),
		"secondary_color": Color(0.28, 0.25, 0.24),
		"accent_color": Color(0.92, 0.38, 0.24),
		"skin_color": Color(0.94, 0.76, 0.62),
		"hair_style": "spiky"
	},
	{
		"level": 2,
		"name": "Neon Alley",
		"opponent_name": "VEX",
		"opponent_title": "Street Enforcer",
		"difficulty_label": "NORMAL",
		"stars": 2,
		"is_boss": false,
		"max_hp": 140.0,
		"speed": 235.0,
		"normal_damage": 10.0,
		"heavy_damage": 19.0,
		"special_damage": 30.0,
		"special_type": "projectile",
		"ai_level": 2,
		"reward_coins": 90,
		"sweep_bonus": 45,
		"arena_theme": "neon",
		"primary_color": Color(0.62, 0.22, 0.88),
		"secondary_color": Color(0.15, 0.15, 0.24),
		"accent_color": Color(0.18, 0.96, 0.85),
		"skin_color": Color(0.86, 0.68, 0.56),
		"hair_style": "visor"
	},
	{
		"level": 3,
		"name": "Cyber Rooftop",
		"opponent_name": "NYX",
		"opponent_title": "Shadow Striker",
		"difficulty_label": "HARD",
		"stars": 3,
		"is_boss": false,
		"max_hp": 165.0,
		"speed": 280.0,
		"normal_damage": 12.0,
		"heavy_damage": 23.0,
		"special_damage": 35.0,
		"special_type": "dash",
		"ai_level": 3,
		"reward_coins": 130,
		"sweep_bonus": 65,
		"arena_theme": "rooftop",
		"primary_color": Color(0.18, 0.22, 0.42),
		"secondary_color": Color(0.88, 0.18, 0.52),
		"accent_color": Color(0.98, 0.42, 0.82),
		"skin_color": Color(0.92, 0.78, 0.74),
		"hair_style": "headband"
	},
	{
		"level": 4,
		"name": "Volcano Temple",
		"opponent_name": "DRAKO",
		"opponent_title": "Crimson Knight",
		"difficulty_label": "VERY HARD",
		"stars": 4,
		"is_boss": false,
		"max_hp": 205.0,
		"speed": 290.0,
		"normal_damage": 14.0,
		"heavy_damage": 27.0,
		"special_damage": 40.0,
		"special_type": "shockwave",
		"ai_level": 4,
		"reward_coins": 180,
		"sweep_bonus": 90,
		"arena_theme": "volcano",
		"primary_color": Color(0.68, 0.14, 0.14),
		"secondary_color": Color(0.26, 0.24, 0.28),
		"accent_color": Color(1.0, 0.64, 0.14),
		"skin_color": Color(0.82, 0.62, 0.50),
		"hair_style": "helmet"
	},
	{
		"level": 5,
		"name": "Obsidian Throne",
		"opponent_name": "KRONOS",
		"opponent_title": "Overlord Boss",
		"difficulty_label": "BOSS",
		"stars": 5,
		"is_boss": true,
		"max_hp": 340.0,
		"speed": 270.0,
		"normal_damage": 17.0,
		"heavy_damage": 33.0,
		"special_damage": 50.0,
		"special_type": "boss_nova",
		"ai_level": 5,
		"reward_coins": 350,
		"sweep_bonus": 175,
		"arena_theme": "throne",
		"primary_color": Color(0.24, 0.08, 0.36),
		"secondary_color": Color(0.95, 0.72, 0.18),
		"accent_color": Color(1.0, 0.20, 0.35),
		"skin_color": Color(0.55, 0.45, 0.62),
		"hair_style": "crown"
	}
]

const UPGRADE_DEFS := {
	"attack": {
		"name": "Power Gauntlets",
		"desc": "+15% Attack Damage per rank",
		"base_cost": 50,
		"cost_step": 45
	},
	"health": {
		"name": "Vitality Core",
		"desc": "+25 Max Health per rank",
		"base_cost": 50,
		"cost_step": 40
	},
	"speed": {
		"name": "Turbo Boots",
		"desc": "+8% Movement Speed per rank",
		"base_cost": 45,
		"cost_step": 40
	},
	"special": {
		"name": "Arcane Amplifier",
		"desc": "+20% Special Damage & faster charge",
		"base_cost": 60,
		"cost_step": 50
	}
}

const POTION_COST := 40
const BUFF_ATTACK_COST := 55
const BUFF_DEFENSE_COST := 55

# Persistent player data
var coins: int = 100
var unlocked_level: int = 1
var cleared_levels: Array = []
var selected_fighter_id: String = "blaze"
var current_level: int = 1

var upgrades := {
	"attack": 0,
	"health": 0,
	"speed": 0,
	"special": 0
}

var health_potions: int = 1
var temp_attack_buff: bool = false
var temp_defense_buff: bool = false

# Settings
var sfx_volume: float = 0.85
var bgm_volume: float = 0.65
var touch_controls_mode: String = "auto" # "auto", "on", "off"

# Last match report for ResultScreen
var last_match_result := {}


func _ready() -> void:
	_ensure_input_map()
	load_game()


func _ensure_input_map() -> void:
	var default_keys := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_W, KEY_UP],
		"attack_normal": [KEY_J],
		"attack_heavy": [KEY_K],
		"attack_special": [KEY_L],
		"block": [KEY_SPACE],
		"pause_game": [KEY_ESCAPE]
	}
	for action_name in default_keys.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			for keycode in default_keys[action_name]:
				var ev := InputEventKey.new()
				ev.physical_keycode = int(keycode) as Key
				InputMap.action_add_event(action_name, ev)


func should_show_touch_controls() -> bool:
	if touch_controls_mode == "on":
		return true
	if touch_controls_mode == "off":
		return false
	return OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()


func get_fighter_data(fighter_id: String = "") -> Dictionary:
	var fid := fighter_id if fighter_id != "" else selected_fighter_id
	if not FIGHTERS.has(fid):
		fid = "blaze"
	return FIGHTERS[fid].duplicate(true)


func get_level_data(level_num: int = -1) -> Dictionary:
	var idx := (level_num if level_num > 0 else current_level) - 1
	idx = clampi(idx, 0, LEVELS.size() - 1)
	return LEVELS[idx].duplicate(true)


func get_upgrade_level(key: String) -> int:
	return int(upgrades.get(key, 0))


func get_upgrade_cost(key: String) -> int:
	var lvl := get_upgrade_level(key)
	if lvl >= MAX_UPGRADE_LEVEL:
		return 0
	var def: Dictionary = UPGRADE_DEFS[key]
	return int(def["base_cost"]) + lvl * int(def["cost_step"])


func can_afford(amount: int) -> bool:
	return coins >= amount


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	coins_changed.emit(coins)
	save_game()


func spend_coins(amount: int) -> bool:
	if coins < amount or amount <= 0:
		return false
	coins -= amount
	coins_changed.emit(coins)
	save_game()
	return true


func buy_upgrade(key: String) -> bool:
	if not UPGRADE_DEFS.has(key):
		return false
	var lvl := get_upgrade_level(key)
	if lvl >= MAX_UPGRADE_LEVEL:
		return false
	var cost := get_upgrade_cost(key)
	if not spend_coins(cost):
		return false
	upgrades[key] = lvl + 1
	upgrades_changed.emit()
	save_game()
	return true


func buy_potion() -> bool:
	if health_potions >= MAX_HEALTH_POTIONS:
		return false
	if not spend_coins(POTION_COST):
		return false
	health_potions += 1
	upgrades_changed.emit()
	save_game()
	return true


func buy_attack_buff() -> bool:
	if temp_attack_buff:
		return false
	if not spend_coins(BUFF_ATTACK_COST):
		return false
	temp_attack_buff = true
	upgrades_changed.emit()
	save_game()
	return true


func buy_defense_buff() -> bool:
	if temp_defense_buff:
		return false
	if not spend_coins(BUFF_DEFENSE_COST):
		return false
	temp_defense_buff = true
	upgrades_changed.emit()
	save_game()
	return true


func consume_match_buffs() -> Dictionary:
	var active := {
		"attack_buff": temp_attack_buff,
		"defense_buff": temp_defense_buff
	}
	if temp_attack_buff or temp_defense_buff:
		temp_attack_buff = false
		temp_defense_buff = false
		upgrades_changed.emit()
		save_game()
	return active


func use_health_potion() -> bool:
	if health_potions <= 0:
		return false
	health_potions -= 1
	upgrades_changed.emit()
	save_game()
	return true


func get_player_stats(use_attack_buff: bool = false, use_defense_buff: bool = false) -> Dictionary:
	var base := get_fighter_data()
	var atk_mult := 1.0 + 0.15 * float(get_upgrade_level("attack"))
	if use_attack_buff:
		atk_mult *= 1.25
	var hp_bonus := 25.0 * float(get_upgrade_level("health"))
	var spd_mult := 1.0 + 0.08 * float(get_upgrade_level("speed"))
	var sp_mult := 1.0 + 0.20 * float(get_upgrade_level("special"))
	var sp_gain_mult := 1.0 + 0.15 * float(get_upgrade_level("special"))
	var dmg_taken_mult := 0.75 if use_defense_buff else 1.0

	return {
		"id": base["id"],
		"name": base["name"],
		"title": base["title"],
		"max_hp": base["max_hp"] + hp_bonus,
		"speed": base["speed"] * spd_mult,
		"jump_velocity": base["jump_velocity"],
		"normal_damage": base["normal_damage"] * atk_mult,
		"heavy_damage": base["heavy_damage"] * atk_mult,
		"special_damage": base["special_damage"] * sp_mult * (1.25 if use_attack_buff else 1.0),
		"special_gain_mult": sp_gain_mult,
		"damage_taken_mult": dmg_taken_mult,
		"special_name": base["special_name"],
		"special_type": base["special_type"],
		"primary_color": base["primary_color"],
		"secondary_color": base["secondary_color"],
		"accent_color": base["accent_color"],
		"skin_color": base["skin_color"],
		"hair_style": base["hair_style"],
		"is_boss": false
	}


func record_match_result(won: bool, player_rounds: int, enemy_rounds: int, damage_dealt: float, max_combo: int) -> Dictionary:
	var lvl_data := get_level_data(current_level)
	var base_coins := 0
	var sweep_bonus := 0
	var first_clear_bonus := 0

	if won:
		base_coins = int(lvl_data["reward_coins"])
		if enemy_rounds == 0 and player_rounds >= 2:
			sweep_bonus = int(lvl_data["sweep_bonus"])
		if not cleared_levels.has(current_level):
			cleared_levels.append(current_level)
			first_clear_bonus = 40 * current_level
		if current_level >= unlocked_level and unlocked_level < LEVELS.size():
			unlocked_level = current_level + 1
			progress_changed.emit()
	else:
		# Small consolation reward for battle effort
		base_coins = 10 + player_rounds * 10

	var total_coins := base_coins + sweep_bonus + first_clear_bonus
	add_coins(total_coins)

	last_match_result = {
		"won": won,
		"level": current_level,
		"opponent_name": lvl_data["opponent_name"],
		"opponent_title": lvl_data["opponent_title"],
		"is_boss": lvl_data["is_boss"],
		"player_rounds": player_rounds,
		"enemy_rounds": enemy_rounds,
		"base_coins": base_coins,
		"sweep_bonus": sweep_bonus,
		"first_clear_bonus": first_clear_bonus,
		"total_coins": total_coins,
		"damage_dealt": int(round(damage_dealt)),
		"max_combo": max_combo
	}
	save_game()
	return last_match_result


func save_game() -> void:
	var data := {
		"coins": coins,
		"unlocked_level": unlocked_level,
		"cleared_levels": cleared_levels,
		"selected_fighter_id": selected_fighter_id,
		"upgrades": upgrades,
		"health_potions": health_potions,
		"temp_attack_buff": temp_attack_buff,
		"temp_defense_buff": temp_defense_buff,
		"sfx_volume": sfx_volume,
		"bgm_volume": bgm_volume,
		"touch_controls_mode": touch_controls_mode
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data, "\t"))
		file.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed

	coins = int(data.get("coins", 100))
	unlocked_level = clampi(int(data.get("unlocked_level", 1)), 1, LEVELS.size())
	var saved_cleared: Variant = data.get("cleared_levels", [])
	if typeof(saved_cleared) == TYPE_ARRAY:
		cleared_levels = saved_cleared
	var fid := str(data.get("selected_fighter_id", "blaze"))
	if FIGHTERS.has(fid):
		selected_fighter_id = fid

	var saved_upgrades: Variant = data.get("upgrades", {})
	if typeof(saved_upgrades) == TYPE_DICTIONARY:
		for key in upgrades.keys():
			upgrades[key] = clampi(int(saved_upgrades.get(key, 0)), 0, MAX_UPGRADE_LEVEL)

	health_potions = clampi(int(data.get("health_potions", 1)), 0, MAX_HEALTH_POTIONS)
	temp_attack_buff = bool(data.get("temp_attack_buff", false))
	temp_defense_buff = bool(data.get("temp_defense_buff", false))
	sfx_volume = clampf(float(data.get("sfx_volume", 0.85)), 0.0, 1.0)
	bgm_volume = clampf(float(data.get("bgm_volume", 0.65)), 0.0, 1.0)
	var t_mode := str(data.get("touch_controls_mode", "auto"))
	if t_mode in ["auto", "on", "off"]:
		touch_controls_mode = t_mode


func reset_progress() -> void:
	coins = 100
	unlocked_level = 1
	cleared_levels = []
	selected_fighter_id = "blaze"
	current_level = 1
	upgrades = {"attack": 0, "health": 0, "speed": 0, "special": 0}
	health_potions = 1
	temp_attack_buff = false
	temp_defense_buff = false
	save_game()
	coins_changed.emit(coins)
	upgrades_changed.emit()
	progress_changed.emit()
