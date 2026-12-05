extends Node

signal achievement_unlocked(ach_data: Dictionary)
signal save_updated

const SAVE_PATH := "user://animal_rampage_save.json"
const SAVE_VERSION := 2

var save_path: String = SAVE_PATH

const GAME_MODES := {
	"normal": {
		"id": "normal",
		"icon": "🌿",
		"name": "舒适逃离",
		"tag": "标准模式",
		"desc": "经典 3 幕 6 座噪音基站 + 街头盲盒补给车 → 击败终极 Boss 冲向阳光大草地！",
		"enemy_hp_mult": 1.0,
		"enemy_spd_mult": 1.0,
		"sf_mult": 1.0,
		"color": Color("#7ED9B8"),
	},
	"hard": {
		"id": "hard",
		"icon": "🔥",
		"name": "暴走狂飙",
		"tag": "困难 · 🌻×1.6",
		"desc": "噪音怪血量 +45%、移速 +15%、精英频出！通关收获 1.6 倍阳光花朵！",
		"enemy_hp_mult": 1.45,
		"enemy_spd_mult": 1.15,
		"sf_mult": 1.6,
		"color": Color("#FF7A6B"),
	},
	"endless": {
		"id": "endless",
		"icon": "♾️",
		"name": "无尽大暴走",
		"tag": "无尽 · 🌻×1.4",
		"desc": "击倒低音炮之王后不结束，进入无限升级循环！挑战极限生存与连击纪录！",
		"enemy_hp_mult": 1.12,
		"enemy_spd_mult": 1.05,
		"sf_mult": 1.4,
		"color": Color("#C5A3FF"),
	},
}

const MODE_ORDER := ["normal", "hard", "endless"]

const ACCESSORIES := [
	{
		"id": "acc_bow",
		"icon": "🎀",
		"name": "粉红蝴蝶结",
		"cost": 0,
		"color": Color("#FF8FAB"),
		"desc": "软萌初始饰品：暴击率 +5%，可可爱爱暴走！",
		"mods": {"crit_chance": 0.05},
	},
	{
		"id": "acc_crown",
		"icon": "👑",
		"name": "阳光小皇冠",
		"cost": 65,
		"color": Color("#FFD166"),
		"desc": "开局刷新机会 +1 次，经验获取 +15%！",
		"mods": {"bonus_rerolls": 1.0, "xp_mult": 0.15},
	},
	{
		"id": "acc_shades",
		"icon": "🕶️",
		"name": "炫酷墨镜",
		"cost": 75,
		"color": Color("#7CC6FE"),
		"desc": "暴走大招更霸气：全伤害 +10%，怒气获取 +15%！",
		"mods": {"damage": 0.10, "rage_gain": 0.15},
	},
	{
		"id": "acc_headphones",
		"icon": "🎧",
		"name": "降噪大耳机",
		"cost": 70,
		"color": Color("#7ED9B8"),
		"desc": "戴上彻底隔绝喧嚣：护甲 +2.5，城市分贝上涨减缓 22%！",
		"mods": {"armor": 2.5, "db_resist": 0.22},
	},
	{
		"id": "acc_sakura",
		"icon": "🌸",
		"name": "樱花发卡",
		"cost": 85,
		"color": Color("#FFB5C8"),
		"desc": "每 12 秒自动绽放一圈樱花降噪波，震退附近怪并回血 +5！",
		"mods": {"sakura_aura": 1.0},
	},
	{
		"id": "acc_scarf",
		"icon": "🧣",
		"name": "暖绒小红围巾",
		"cost": 60,
		"color": Color("#FF7A6B"),
		"desc": "脚底生风：移速 +20，撞飞单车/小黄车伤害 +35%！",
		"mods": {"move_speed": 20.0, "prop_damage": 0.35},
	},
]

const META_UPGRADES := [
	{
		"id": "meta_hp",
		"icon": "🧶",
		"title": "加厚毛绒棉袄",
		"desc": "每级永久 +16 最大生命",
		"max_lv": 5,
		"base_cost": 30,
		"cost_step": 25,
		"color": Color("#FF8FAB"),
		"stat": "max_hp",
		"per_lv": 16.0,
	},
	{
		"id": "meta_dmg",
		"icon": "🐾",
		"title": "气鼓鼓拳套",
		"desc": "每级永久 +7% 主角与小队伤害",
		"max_lv": 5,
		"base_cost": 35,
		"cost_step": 30,
		"color": Color("#FF7A6B"),
		"stat": "damage",
		"per_lv": 0.07,
	},
	{
		"id": "meta_spd",
		"icon": "👟",
		"title": "云朵暴走跑鞋",
		"desc": "每级永久 +12 移速、+10 拾取范围",
		"max_lv": 5,
		"base_cost": 28,
		"cost_step": 22,
		"color": Color("#7ED9B8"),
		"stat": "move_speed",
		"per_lv": 12.0,
	},
	{
		"id": "meta_crit",
		"icon": "🔔",
		"title": "幸运小铃铛",
		"desc": "每级永久 +4% 暴击率、+6% 攻速",
		"max_lv": 5,
		"base_cost": 35,
		"cost_step": 28,
		"color": Color("#FFD166"),
		"stat": "crit_chance",
		"per_lv": 0.04,
	},
	{
		"id": "meta_squad",
		"icon": "🎺",
		"title": "友谊集结号角",
		"desc": "每级永久 +8% 小队技能频率、+8% 怒气获取",
		"max_lv": 5,
		"base_cost": 40,
		"cost_step": 32,
		"color": Color("#C5A3FF"),
		"stat": "buddy_haste",
		"per_lv": 0.08,
	},
	{
		"id": "meta_armor",
		"icon": "🛡️",
		"title": "软糯防护护垫",
		"desc": "每级永久 +1.2 护甲、+0.4 每秒回血",
		"max_lv": 5,
		"base_cost": 30,
		"cost_step": 24,
		"color": Color("#7CC6FE"),
		"stat": "armor",
		"per_lv": 1.2,
	},
]

const BOUNTY_POOL := [
	{"id": "q_kills_140", "icon": "💥", "title": "街头静音扫除", "desc": "单局击飞至少 140 只噪音怪", "type": "kills", "target": 140, "reward": 45},
	{"id": "q_combo_65", "icon": "🔥", "title": "连击狂热秀", "desc": "单局达成 65 连击", "type": "combo", "target": 65, "reward": 50},
	{"id": "q_props_8", "icon": "🚕", "title": "城市保龄球手", "desc": "单局触发 8 次城市互动机关", "type": "props", "target": 8, "reward": 45},
	{"id": "q_towers_3", "icon": "📢", "title": "基站粉碎者", "desc": "单局砸毁至少 3 座噪音基站", "type": "towers", "target": 3, "reward": 55},
	{"id": "q_synergy", "icon": "✨", "title": "默契小队配合", "desc": "单局激活至少 1 组暴走小队羁绊", "type": "synergy", "target": 1, "reward": 45},
	{"id": "q_silence_2", "icon": "🍃", "title": "偷得浮生半日静", "desc": "单局触发 2 次静音舒适奖励", "type": "silence", "target": 2, "reward": 50},
	{"id": "q_hero_shiba", "icon": "🐕", "title": "阿柴的散步时间", "desc": "使用「阿柴」完成 1 局暴走（击飞≥60）", "type": "hero", "hero": "shiba", "target": 60, "reward": 50},
	{"id": "q_hero_cat", "icon": "🐱", "title": "胖橘的鱼干狩猎", "desc": "使用「胖橘」完成 1 局暴走（击飞≥60）", "type": "hero", "hero": "cat", "target": 60, "reward": 50},
	{"id": "q_hero_hamster", "icon": "🐹", "title": "团子的瓜子风暴", "desc": "使用「团子」完成 1 局暴走（击飞≥60）", "type": "hero", "hero": "hamster", "target": 60, "reward": 50},
	{"id": "q_hero_capy", "icon": "🦫", "title": "豚豚的温泉巡游", "desc": "使用「豚豚」完成 1 局暴走（击飞≥60）", "type": "hero", "hero": "capybara", "target": 60, "reward": 50},
	{"id": "q_endless", "icon": "♾️", "title": "无尽街区挑战者", "desc": "在「无尽大暴走」模式坚持满 3 分钟", "type": "endless_sec", "target": 180, "reward": 75},
]

const ACHIEVEMENTS := [
	{"id": "first_tower", "icon": "📢", "title": "静音拆迁户", "desc": "首次砸毁 1 座城市噪音基站", "reward": 25},
	{"id": "first_win", "icon": "🌻", "title": "逃离喧嚣！", "desc": "首次击败低音炮之王并成功逃入阳光大草地", "reward": 80},
	{"id": "hard_win", "icon": "🔥", "title": "狂飙征服者", "desc": "在「暴走狂飙」困难模式下成功通关", "reward": 120},
	{"id": "endless_loop", "icon": "♾️", "title": "无尽街区传奇", "desc": "在「无尽大暴走」模式下击败至少 1 次低音炮 Boss 进入循环", "reward": 100},
	{"id": "combo_50", "icon": "⚡", "title": "停不下来的爪爪", "desc": "单局达成 50 连击", "reward": 35},
	{"id": "combo_120", "icon": "💥", "title": "毛绒割草传说", "desc": "单局达成 120 连击", "reward": 60},
	{"id": "props_15", "icon": "🚕", "title": "街头拆家王", "desc": "单局触发 15 次城市互动机关", "reward": 40},
	{"id": "full_squad", "icon": "🐾", "title": "全员毛绒游行", "desc": "单局集结满编 3 位暴走小伙伴", "reward": 55},
	{"id": "buddy_awaken", "icon": "👑", "title": "终极觉醒！", "desc": "任意一位小伙伴升至 Lv.5 终极觉醒形态", "reward": 50},
	{"id": "synergy_on", "icon": "✨", "title": "绝配拍档", "desc": "单局激活至少 1 组暴走小队羁绊", "reward": 30},
	{"id": "silence_3", "icon": "🍃", "title": "佛系静音禅师", "desc": "单局触发 3 次静音舒适奖励", "reward": 45},
	{"id": "all_heroes", "icon": "🌈", "title": "四大萌宠全通关", "desc": "使用阿柴、胖橘、团子、豚豚全部通关一次", "reward": 150},
]

const BOND_XP_THRESHOLDS := [0, 35, 90, 175, 300] # Lv.1 .. Lv.5
const MAX_PET_BOND_XP_PER_RUN := 12

const RUN_BOONS := [
	{
		"id": "boon_starter_coin",
		"icon": "🪙",
		"title": "黄金零钱袋",
		"cost": 25,
		"color": Color("#FFD166"),
		"desc": "下局开局自带 +35 静音币，抢先在补给车买买买！",
		"mods": {"start_coins": 35.0},
	},
	{
		"id": "boon_voucher",
		"icon": "🎟️",
		"title": "控池特权券",
		"cost": 30,
		"color": Color("#C5A3FF"),
		"desc": "下局选卡刷新 +2 次、卡片禁用 +1 次！",
		"mods": {"bonus_rerolls": 2.0, "bonus_banishes": 1.0},
	},
	{
		"id": "boon_overclock",
		"icon": "⚡",
		"title": "阳光超频祝福",
		"cost": 45,
		"color": Color("#FF7A6B"),
		"desc": "下局全伤害 +12%，开局直接满 100% 暴走怒气！",
		"mods": {"damage": 0.12, "start_full_rage": 1.0},
	},
	{
		"id": "boon_ward",
		"icon": "🛡️",
		"title": "阳光护身符",
		"cost": 35,
		"color": Color("#7ED9B8"),
		"desc": "下局经验获取 +18%，开局自带 +28 护盾！",
		"mods": {"xp_mult": 0.18, "start_shield": 28.0},
	},
]

var sunflowers: int = 0
var meta_levels: Dictionary = {}
var run_boons: Dictionary = {} # boon_id -> int charges
var achievements: Dictionary = {}
var unlocked_accessories: Array = ["acc_bow"]
var equipped_accessory: String = "acc_bow"
var hero_bond_xp: Dictionary = {"shiba": 0, "cat": 0, "hamster": 0, "capybara": 0}
var pet_bond_xp_cycle: Dictionary = {} # aid -> int pet XP gained since last run finished
var hero_loadouts: Dictionary = {"shiba": "default", "cat": "default", "hamster": "default", "capybara": "default"}
var max_ascension_unlocked: int = 0
var selected_ascension: int = 0
var enemy_kills_by_type: Dictionary = {}
var discovered_fusions: Array = []
var discovered_evolutions: Array = []
var run_history: Array = []
var active_bounties: Array = [] # Array of bounty id Strings (always 3)
var records: Dictionary = {
	"runs_played": 0,
	"victories": 0,
	"best_kills": 0,
	"best_combo": 0,
	"fastest_win_sec": 0.0,
	"best_endless_sec": 0.0,
	"best_endless_loops": 0,
	"cleared_animals": [],
}
var audio_prefs: Dictionary = {
	"bgm_enabled": true,
	"sfx_enabled": true,
	"master_volume": 0.90,
	"bgm_volume": 0.78,
	"sfx_volume": 0.88,
}
var settings: Dictionary = {
	"fullscreen": false,
	"shake_scale": 1.0,
	"show_damage_numbers": true,
	"default_manual_aim": false,
	"show_minimap": true,
	"high_contrast_bullets": false,
	"keybinds": {},
	"tutorial_done": false,
}

var current_run_achievements: Array = []
var _save_pending: bool = false
var _save_debounce_timer: float = 0.0
var _batching_save: bool = false


func _ready() -> void:
	load_save()
	_ensure_bounties()
	apply_display_mode()


func apply_display_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var want_fs := bool(settings.get("fullscreen", false))
	var cur := DisplayServer.window_get_mode()
	if want_fs and cur != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not want_fs and cur == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func get_setting(key: String, default_val: Variant = null) -> Variant:
	return settings.get(key, default_val)


func set_setting(key: String, val: Variant) -> void:
	settings[key] = val
	if key == "fullscreen":
		apply_display_mode()
	request_save()


func reset_save_data() -> void:
	sunflowers = 0
	meta_levels.clear()
	run_boons.clear()
	achievements.clear()
	unlocked_accessories = ["acc_bow"]
	equipped_accessory = "acc_bow"
	hero_bond_xp = {"shiba": 0, "cat": 0, "hamster": 0, "capybara": 0}
	pet_bond_xp_cycle.clear()
	hero_loadouts = {"shiba": "default", "cat": "default", "hamster": "default", "capybara": "default"}
	max_ascension_unlocked = 0
	selected_ascension = 0
	enemy_kills_by_type.clear()
	discovered_fusions.clear()
	discovered_evolutions.clear()
	run_history.clear()
	active_bounties.clear()
	records = {
		"runs_played": 0,
		"victories": 0,
		"best_kills": 0,
		"best_combo": 0,
		"fastest_win_sec": 0.0,
		"best_endless_sec": 0.0,
		"best_endless_loops": 0,
		"cleared_animals": [],
	}
	settings["tutorial_done"] = false
	_ensure_bounties()
	save_now()


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	if txt.strip_edges() == "":
		return {}
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary


func load_save() -> void:
	var d := _read_json_dict(save_path)
	if d.is_empty():
		var bak_path := save_path + ".bak"
		var bak := _read_json_dict(bak_path)
		if not bak.is_empty():
			push_warning("Primary save missing or corrupted; recovered from backup: " + bak_path)
			d = bak
		else:
			return
	# Reset in-memory save state to clean defaults so sparse/partial JSON never retains stale fields
	sunflowers = 0
	meta_levels.clear()
	run_boons.clear()
	achievements.clear()
	unlocked_accessories = ["acc_bow"]
	equipped_accessory = "acc_bow"
	hero_bond_xp = {"shiba": 0, "cat": 0, "hamster": 0, "capybara": 0}
	pet_bond_xp_cycle.clear()
	hero_loadouts = {"shiba": "default", "cat": "default", "hamster": "default", "capybara": "default"}
	max_ascension_unlocked = 0
	selected_ascension = 0
	enemy_kills_by_type.clear()
	discovered_fusions.clear()
	discovered_evolutions.clear()
	run_history.clear()
	active_bounties.clear()
	current_run_achievements.clear()
	records = {
		"runs_played": 0,
		"victories": 0,
		"best_kills": 0,
		"best_combo": 0,
		"fastest_win_sec": 0.0,
		"best_endless_sec": 0.0,
		"best_endless_loops": 0,
		"cleared_animals": [],
	}
	audio_prefs = {
		"bgm_enabled": true,
		"sfx_enabled": true,
		"master_volume": 0.90,
		"bgm_volume": 0.78,
		"sfx_volume": 0.88,
	}
	settings = {
		"fullscreen": false,
		"shake_scale": 1.0,
		"show_damage_numbers": true,
		"default_manual_aim": false,
		"show_minimap": true,
		"high_contrast_bullets": false,
		"keybinds": {},
		"tutorial_done": false,
	}
	sunflowers = maxi(0, int(d.get("sunflowers", 0)))
	if typeof(d.get("meta_levels")) == TYPE_DICTIONARY:
		meta_levels = d["meta_levels"].duplicate()
	if typeof(d.get("run_boons")) == TYPE_DICTIONARY:
		run_boons.clear()
		var rb: Dictionary = d["run_boons"]
		for bk in rb.keys():
			var cnt := maxi(0, int(rb[bk]))
			if cnt > 0:
				run_boons[String(bk)] = cnt
	if typeof(d.get("achievements")) == TYPE_DICTIONARY:
		achievements = d["achievements"].duplicate()
	if typeof(d.get("unlocked_accessories")) == TYPE_ARRAY:
		unlocked_accessories = d["unlocked_accessories"].duplicate()
	if not ("acc_bow" in unlocked_accessories):
		unlocked_accessories.append("acc_bow")
	equipped_accessory = String(d.get("equipped_accessory", "acc_bow"))
	if typeof(d.get("hero_bond_xp")) == TYPE_DICTIONARY:
		var hb: Dictionary = d["hero_bond_xp"]
		for aid in ["shiba", "cat", "hamster", "capybara"]:
			hero_bond_xp[aid] = maxi(0, int(hb.get(aid, 0)))
	if typeof(d.get("pet_bond_xp_cycle")) == TYPE_DICTIONARY:
		pet_bond_xp_cycle.clear()
		var pbc: Dictionary = d["pet_bond_xp_cycle"]
		for aid in pbc.keys():
			pet_bond_xp_cycle[String(aid)] = clampi(int(pbc[aid]), 0, MAX_PET_BOND_XP_PER_RUN)
	if typeof(d.get("active_bounties")) == TYPE_ARRAY:
		active_bounties = d["active_bounties"].duplicate()
	if typeof(d.get("records")) == TYPE_DICTIONARY:
		var r: Dictionary = d["records"]
		records["runs_played"] = int(r.get("runs_played", 0))
		records["victories"] = int(r.get("victories", 0))
		records["best_kills"] = int(r.get("best_kills", 0))
		records["best_combo"] = int(r.get("best_combo", 0))
		records["fastest_win_sec"] = float(r.get("fastest_win_sec", 0.0))
		records["best_endless_sec"] = float(r.get("best_endless_sec", 0.0))
		records["best_endless_loops"] = int(r.get("best_endless_loops", 0))
		if typeof(r.get("cleared_animals")) == TYPE_ARRAY:
			records["cleared_animals"] = r["cleared_animals"].duplicate()
	if typeof(d.get("audio_prefs")) == TYPE_DICTIONARY:
		var ap: Dictionary = d["audio_prefs"]
		audio_prefs["bgm_enabled"] = bool(ap.get("bgm_enabled", true))
		audio_prefs["sfx_enabled"] = bool(ap.get("sfx_enabled", true))
		audio_prefs["master_volume"] = clampf(float(ap.get("master_volume", 0.90)), 0.0, 1.0)
		audio_prefs["bgm_volume"] = clampf(float(ap.get("bgm_volume", 0.78)), 0.0, 1.0)
		audio_prefs["sfx_volume"] = clampf(float(ap.get("sfx_volume", 0.88)), 0.0, 1.0)
	if typeof(d.get("settings")) == TYPE_DICTIONARY:
		var st: Dictionary = d["settings"]
		settings["fullscreen"] = bool(st.get("fullscreen", false))
		settings["shake_scale"] = clampf(float(st.get("shake_scale", 1.0)), 0.0, 1.0)
		settings["show_damage_numbers"] = bool(st.get("show_damage_numbers", true))
		settings["default_manual_aim"] = bool(st.get("default_manual_aim", false))
		settings["show_minimap"] = bool(st.get("show_minimap", true))
		settings["high_contrast_bullets"] = bool(st.get("high_contrast_bullets", false))
		if typeof(st.get("keybinds")) == TYPE_DICTIONARY:
			settings["keybinds"] = (st["keybinds"] as Dictionary).duplicate()
		settings["tutorial_done"] = bool(st.get("tutorial_done", false))
	if typeof(d.get("hero_loadouts")) == TYPE_DICTIONARY:
		var hl: Dictionary = d["hero_loadouts"]
		for k in ["shiba", "cat", "hamster", "capybara"]:
			hero_loadouts[k] = String(hl.get(k, "default"))
	var default_max_asc := 1 if int(records.get("victories", 0)) >= 1 else 0
	max_ascension_unlocked = clampi(int(d.get("max_ascension_unlocked", default_max_asc)), 0, 5)
	selected_ascension = clampi(int(d.get("selected_ascension", 0)), 0, max_ascension_unlocked)
	if typeof(d.get("enemy_kills_by_type")) == TYPE_DICTIONARY:
		enemy_kills_by_type = (d["enemy_kills_by_type"] as Dictionary).duplicate()
	if typeof(d.get("discovered_fusions")) == TYPE_ARRAY:
		discovered_fusions = (d["discovered_fusions"] as Array).duplicate()
	if typeof(d.get("discovered_evolutions")) == TYPE_ARRAY:
		discovered_evolutions = (d["discovered_evolutions"] as Array).duplicate()
	if typeof(d.get("run_history")) == TYPE_ARRAY:
		run_history = (d["run_history"] as Array).duplicate()
	# Auto-mark tutorial complete for veteran saves migrating from v1
	if int(d.get("save_version", 1)) < 2 and int(records.get("runs_played", 0)) >= 2:
		settings["tutorial_done"] = true
	_ensure_bounties()


func _process(delta: float) -> void:
	if _save_pending:
		_save_debounce_timer -= delta
		if _save_debounce_timer <= 0.0:
			flush_pending_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		flush_pending_save()


func _exit_tree() -> void:
	flush_pending_save()


func request_save(debounce_sec: float = 0.35) -> void:
	save_updated.emit()
	if _batching_save:
		return
	if not is_inside_tree():
		save_now()
		return
	_save_pending = true
	_save_debounce_timer = maxf(0.05, debounce_sec)


func flush_pending_save() -> void:
	if _save_pending:
		save_now()


func save_now() -> void:
	_save_pending = false
	_save_debounce_timer = 0.0
	var payload := {
		"save_version": SAVE_VERSION,
		"sunflowers": sunflowers,
		"meta_levels": meta_levels,
		"run_boons": run_boons,
		"achievements": achievements,
		"unlocked_accessories": unlocked_accessories,
		"equipped_accessory": equipped_accessory,
		"hero_bond_xp": hero_bond_xp,
		"pet_bond_xp_cycle": pet_bond_xp_cycle,
		"hero_loadouts": hero_loadouts,
		"max_ascension_unlocked": max_ascension_unlocked,
		"selected_ascension": selected_ascension,
		"enemy_kills_by_type": enemy_kills_by_type,
		"discovered_fusions": discovered_fusions,
		"discovered_evolutions": discovered_evolutions,
		"run_history": run_history,
		"active_bounties": active_bounties,
		"records": records,
		"audio_prefs": audio_prefs,
		"settings": settings,
	}
	var json_txt := JSON.stringify(payload, "\t")
	var tmp_path := save_path + ".tmp"
	var bak_path := save_path + ".bak"
	var abs_save := ProjectSettings.globalize_path(save_path)
	var base_dir := abs_save.get_base_dir()
	if base_dir != "":
		DirAccess.make_dir_recursive_absolute(base_dir)

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		push_error("Failed to open temp save file: " + tmp_path)
		return
	f.store_string(json_txt)
	f.flush()
	f.close()

	# Verify temp file integrity before touching primary save!
	if _read_json_dict(tmp_path).is_empty():
		push_error("Temp save verification failed; aborting write to preserve existing save.")
		return

	var abs_tmp := ProjectSettings.globalize_path(tmp_path)
	var abs_bak := ProjectSettings.globalize_path(bak_path)

	# Keep last known-good primary save as .bak before atomic replacement
	if FileAccess.file_exists(save_path) and not _read_json_dict(save_path).is_empty():
		DirAccess.copy_absolute(abs_save, abs_bak)

	var rename_err := DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		# Fallback if OS rename over existing file fails
		DirAccess.copy_absolute(abs_tmp, abs_save)
		DirAccess.remove_absolute(abs_tmp)
	save_updated.emit()


func _ensure_bounties() -> void:
	var valid: Array = []
	for qid in active_bounties:
		if not get_bounty_data(String(qid)).is_empty() and not (qid in valid):
			valid.append(qid)
	active_bounties = valid
	var pool_ids: Array = []
	for b in BOUNTY_POOL:
		var bid := String(b["id"])
		if not (bid in active_bounties):
			pool_ids.append(bid)
	pool_ids.shuffle()
	while active_bounties.size() < 3 and pool_ids.size() > 0:
		active_bounties.append(pool_ids.pop_front())


func get_bounty_data(qid: String) -> Dictionary:
	for b in BOUNTY_POOL:
		if String(b["id"]) == qid:
			return b
	return {}


func get_active_bounty_list() -> Array:
	_ensure_bounties()
	var out: Array = []
	for qid in active_bounties:
		var d := get_bounty_data(String(qid))
		if not d.is_empty():
			out.append(d)
	return out


func set_audio_pref(key: String, val: Variant) -> void:
	audio_prefs[key] = val
	request_save()


# --- Hero Bond / Affection System (Lv.1 .. Lv.5) ---

func get_hero_bond_level(aid: String) -> int:
	var xp := int(hero_bond_xp.get(aid, 0))
	var lv := 1
	for i in range(1, BOND_XP_THRESHOLDS.size()):
		if xp >= int(BOND_XP_THRESHOLDS[i]):
			lv = i + 1
	return lv


func get_hero_bond_progress(aid: String) -> Dictionary:
	var xp := int(hero_bond_xp.get(aid, 0))
	var lv := get_hero_bond_level(aid)
	if lv >= BOND_XP_THRESHOLDS.size():
		return {"level": lv, "xp": xp, "cur": 1, "need": 1, "maxed": true}
	var lo := int(BOND_XP_THRESHOLDS[lv - 1])
	var hi := int(BOND_XP_THRESHOLDS[lv])
	return {"level": lv, "xp": xp, "cur": xp - lo, "need": hi - lo, "maxed": false}


func add_hero_bond_xp(aid: String, amount: int) -> bool:
	var prev_lv := get_hero_bond_level(aid)
	hero_bond_xp[aid] = mini(int(BOND_XP_THRESHOLDS[BOND_XP_THRESHOLDS.size() - 1]), int(hero_bond_xp.get(aid, 0)) + amount)
	var new_lv := get_hero_bond_level(aid)
	request_save()
	return new_lv > prev_lv


func get_remaining_pet_bond_xp(aid: String) -> int:
	var used := int(pet_bond_xp_cycle.get(aid, 0))
	return maxi(0, MAX_PET_BOND_XP_PER_RUN - used)


func try_add_pet_bond_xp(aid: String, amount: int) -> Dictionary:
	var rem := get_remaining_pet_bond_xp(aid)
	if rem <= 0 or amount <= 0:
		return {"granted": 0, "leveled_up": false, "capped": true, "remaining": 0}
	var granted := mini(rem, amount)
	pet_bond_xp_cycle[aid] = int(pet_bond_xp_cycle.get(aid, 0)) + granted
	var leveled := add_hero_bond_xp(aid, granted)
	var new_rem := get_remaining_pet_bond_xp(aid)
	return {"granted": granted, "leveled_up": leveled, "capped": new_rem <= 0, "remaining": new_rem}


# --- Milestone C2: Alternate Loadouts, Ascension 0-5 & Dynamic Codex ---

func is_alt_loadout_unlocked(aid: String) -> bool:
	if get_hero_bond_level(aid) >= 2:
		return true
	if int(records.get("victories", 0)) >= 1:
		return true
	var cleared: Array = records.get("cleared_animals", [])
	return aid in cleared


func get_hero_loadout(aid: String) -> String:
	var lid := String(hero_loadouts.get(aid, "default"))
	if lid == "alt" and not is_alt_loadout_unlocked(aid):
		return "default"
	return lid


func set_hero_loadout(aid: String, lid: String) -> void:
	if lid == "alt" and not is_alt_loadout_unlocked(aid):
		return
	hero_loadouts[aid] = lid
	request_save()


func set_selected_ascension(lv: int) -> void:
	selected_ascension = clampi(lv, 0, max_ascension_unlocked)
	request_save()


func record_enemy_kill(etype: String) -> void:
	enemy_kills_by_type[etype] = int(enemy_kills_by_type.get(etype, 0)) + 1


func record_fusion_discovered(fid: String) -> void:
	if not (fid in discovered_fusions):
		discovered_fusions.append(fid)


func record_evolution_discovered(eid: String) -> void:
	if not (eid in discovered_evolutions):
		discovered_evolutions.append(eid)


# --- Accessories Wardrobe ---

func get_accessory_data(acc_id: String) -> Dictionary:
	for a in ACCESSORIES:
		if String(a["id"]) == acc_id:
			return a
	return {}


func is_accessory_unlocked(acc_id: String) -> bool:
	return acc_id in unlocked_accessories


func buy_or_equip_accessory(acc_id: String) -> bool:
	if acc_id == "none":
		equipped_accessory = "none"
		save_now()
		return true
	var data := get_accessory_data(acc_id)
	if data.is_empty():
		return false
	if is_accessory_unlocked(acc_id):
		equipped_accessory = acc_id
		save_now()
		return true
	var cost := int(data["cost"])
	if sunflowers < cost:
		return false
	sunflowers -= cost
	unlocked_accessories.append(acc_id)
	equipped_accessory = acc_id
	save_now()
	return true


# --- Workshop Permanent Meta Upgrades ---

func get_meta_level(upgrade_id: String) -> int:
	return int(meta_levels.get(upgrade_id, 0))


func get_meta_cost(up: Dictionary) -> int:
	var lv := get_meta_level(String(up["id"]))
	return int(up["base_cost"]) + lv * int(up["cost_step"])


func buy_meta_upgrade(upgrade_id: String) -> bool:
	for up in META_UPGRADES:
		if String(up["id"]) == upgrade_id:
			var lv := get_meta_level(upgrade_id)
			if lv >= int(up["max_lv"]):
				return false
			var cost := get_meta_cost(up)
			if sunflowers < cost:
				return false
			sunflowers -= cost
			meta_levels[upgrade_id] = lv + 1
			save_now()
			return true
	return false


func get_run_boon_data(boon_id: String) -> Dictionary:
	for b in RUN_BOONS:
		if String(b["id"]) == boon_id:
			return b
	return {}


func get_run_boon_count(boon_id: String) -> int:
	return maxi(0, int(run_boons.get(boon_id, 0)))


func buy_run_boon(boon_id: String) -> bool:
	var b := get_run_boon_data(boon_id)
	if b.is_empty():
		return false
	var cost := int(b["cost"])
	if sunflowers < cost:
		return false
	sunflowers -= cost
	run_boons[boon_id] = mini(99, get_run_boon_count(boon_id) + 1)
	save_now()
	return true


func consume_run_boons_for_run() -> Dictionary:
	var consumed_ids: Array[String] = []
	var mods: Dictionary = {}
	var changed := false
	for b in RUN_BOONS:
		var bid := String(b["id"])
		var cnt := get_run_boon_count(bid)
		if cnt > 0:
			changed = true
			consumed_ids.append(bid)
			if cnt - 1 <= 0:
				run_boons.erase(bid)
			else:
				run_boons[bid] = cnt - 1
			var bmods: Dictionary = b.get("mods", {})
			for k in bmods.keys():
				mods[k] = float(mods.get(k, 0.0)) + float(bmods[k])
	if changed:
		request_save()
	return {"boon_ids": consumed_ids, "mods": mods}


func get_meta_bonuses(animal_id: String = "") -> Dictionary:
	var hp_lv := get_meta_level("meta_hp")
	var dmg_lv := get_meta_level("meta_dmg")
	var spd_lv := get_meta_level("meta_spd")
	var crit_lv := get_meta_level("meta_crit")
	var sq_lv := get_meta_level("meta_squad")
	var arm_lv := get_meta_level("meta_armor")
	var out := {
		"max_hp": float(hp_lv) * 16.0,
		"damage": float(dmg_lv) * 0.07,
		"move_speed": float(spd_lv) * 12.0,
		"pickup_range": float(spd_lv) * 10.0,
		"crit_chance": float(crit_lv) * 0.04,
		"attack_speed": float(crit_lv) * 0.06,
		"buddy_haste": float(sq_lv) * 0.08,
		"rage_gain": float(sq_lv) * 0.08,
		"armor": float(arm_lv) * 1.2,
		"hp_regen": float(arm_lv) * 0.4,
		"prop_damage": 0.0,
		"skill_cd_mult": 0.0,
		"xp_mult": 0.0,
		"db_resist": 0.0,
		"bonus_rerolls": 0.0,
		"sakura_aura": 0.0,
	}

	# Add Hero Bond Level bonuses (Lv.2..5 -> +8 HP, +4% Attack Speed, -4% Skill CD per level!)
	if animal_id != "":
		var bond_extra := maxi(0, get_hero_bond_level(animal_id) - 1)
		out["max_hp"] = float(out["max_hp"]) + float(bond_extra) * 8.0
		out["attack_speed"] = float(out["attack_speed"]) + float(bond_extra) * 0.04
		out["skill_cd_mult"] = float(out["skill_cd_mult"]) - float(bond_extra) * 0.04

	# Add Equipped Wearable Accessory bonuses!
	var acc := get_accessory_data(equipped_accessory)
	if not acc.is_empty():
		var mods: Dictionary = acc.get("mods", {})
		for k in mods.keys():
			if out.has(k):
				out[k] = float(out[k]) + float(mods[k])
	return out


func get_achievement_data(ach_id: String) -> Dictionary:
	for a in ACHIEVEMENTS:
		if String(a["id"]) == ach_id:
			return a
	return {}


func is_achievement_unlocked(ach_id: String) -> bool:
	return bool(achievements.get(ach_id, false))


func get_unlocked_count() -> int:
	var n := 0
	for a in ACHIEVEMENTS:
		if is_achievement_unlocked(String(a["id"])):
			n += 1
	return n


func reset_run_achievement_tracker() -> void:
	current_run_achievements.clear()


func try_unlock_achievement(ach_id: String) -> bool:
	if is_achievement_unlocked(ach_id):
		return false
	var data := get_achievement_data(ach_id)
	if data.is_empty():
		return false
	achievements[ach_id] = true
	sunflowers += int(data["reward"])
	current_run_achievements.append(data)
	request_save(0.25)
	achievement_unlocked.emit(data)
	return true


func record_run_result(
	is_victory_or_summary: Variant,
	animal_id: String = "shiba",
	game_mode: String = "normal",
	endless_loops: int = 0,
	kills: int = 0,
	elites: int = 0,
	towers: int = 0,
	props: int = 0,
	silence: int = 0,
	max_combo: int = 0,
	elapsed: float = 0.0,
	buddies: Dictionary = {},
	synergies: Array = [],
	ascension: int = 0,
	loadout_id: String = "default",
	fusions: Array = [],
	evolutions: Array = [],
	quiet_coins: int = 0
) -> Dictionary:
	var is_victory := false
	if typeof(is_victory_or_summary) == TYPE_DICTIONARY:
		var s: Dictionary = is_victory_or_summary
		is_victory = bool(s.get("is_victory", s.get("victory", false)))
		animal_id = String(s.get("animal_id", animal_id))
		game_mode = String(s.get("game_mode", s.get("mode", game_mode)))
		endless_loops = int(s.get("endless_loops", endless_loops))
		kills = int(s.get("kills", s.get("total_kills", kills)))
		elites = int(s.get("elites", s.get("elites_killed", elites)))
		towers = int(s.get("towers", s.get("towers_smashed", towers)))
		props = int(s.get("props", s.get("props_triggered", props)))
		silence = int(s.get("silence", s.get("silence_bonuses", silence)))
		max_combo = int(s.get("max_combo", max_combo))
		elapsed = float(s.get("elapsed", s.get("elapsed_time", elapsed)))
		if typeof(s.get("buddies")) == TYPE_DICTIONARY:
			buddies = s["buddies"]
		if typeof(s.get("synergies")) == TYPE_ARRAY:
			synergies = s["synergies"]
		ascension = int(s.get("ascension", s.get("ascension_level", ascension)))
		loadout_id = String(s.get("loadout_id", s.get("loadout", loadout_id)))
		if typeof(s.get("fusions")) == TYPE_ARRAY:
			fusions = s["fusions"]
		if typeof(s.get("evolutions")) == TYPE_ARRAY:
			evolutions = s["evolutions"]
		quiet_coins = int(s.get("quiet_coins", quiet_coins))
	else:
		is_victory = bool(is_victory_or_summary)

	_batching_save = true
	records["runs_played"] = int(records.get("runs_played", 0)) + 1
	records["best_kills"] = maxi(int(records.get("best_kills", 0)), kills)
	records["best_combo"] = maxi(int(records.get("best_combo", 0)), max_combo)

	if game_mode == "endless":
		records["best_endless_sec"] = maxf(float(records.get("best_endless_sec", 0.0)), elapsed)
		records["best_endless_loops"] = maxi(int(records.get("best_endless_loops", 0)), endless_loops)

	var asc_unlocked_now := false
	if is_victory:
		records["victories"] = int(records.get("victories", 0)) + 1
		var prev_fast := float(records.get("fastest_win_sec", 0.0))
		if prev_fast <= 0.1 or elapsed < prev_fast:
			records["fastest_win_sec"] = elapsed
		var cleared: Array = records.get("cleared_animals", [])
		if not (animal_id in cleared):
			cleared.append(animal_id)
			records["cleared_animals"] = cleared
		if ascension >= max_ascension_unlocked and max_ascension_unlocked < 5:
			max_ascension_unlocked = clampi(ascension + 1, 1, 5)
			asc_unlocked_now = true

	# Grant Hero Bond XP for playing together!
	var bond_gain := 18 + towers * 6 + (25 if is_victory else 0) + endless_loops * 12 + ascension * 5
	var bond_leveled := add_hero_bond_xp(animal_id, bond_gain)

	# Compute Sunflower reward breakdown with blended Mode + Ascension multiplier (unified with GameState.get_combined_difficulty_mults!)
	var sf_mult := 1.0
	if GameState != null:
		sf_mult = float(GameState.get_combined_difficulty_mults(game_mode, ascension).get("sf_mult", 1.0))
	else:
		var mode_data: Dictionary = GAME_MODES.get(game_mode, GAME_MODES["normal"])
		var asc_data: Dictionary = DataCatalog.ASCENSION_LEVELS[clampi(ascension, 0, DataCatalog.ASCENSION_LEVELS.size() - 1)]
		var m_hp := float(mode_data.get("enemy_hp_mult", 1.0)) - 1.0
		var a_hp := float(asc_data.get("enemy_hp_mult", 1.0)) - 1.0
		var m_sf := float(mode_data.get("sf_mult", 1.0)) - 1.0
		var a_sf := float(asc_data.get("sf_mult", 1.0)) - 1.0
		var blend_w := 0.65 if (m_hp > 0.20 and a_hp > 0.0) else 1.0
		sf_mult = clampf(1.0 + m_sf + a_sf * blend_w, 1.0, 2.80)
	var from_kills := kills / 6
	var from_towers := towers * 15
	var from_elites := elites * 8
	var from_props := props * 2
	var from_win := (60 if is_victory else 0) + endless_loops * 45
	var run_earned := int(round(float(maxi(10, from_kills + from_towers + from_elites + from_props + from_win)) * sf_mult))
	var coins_left := maxi(0, quiet_coins)
	var coin_sunflower_bonus := coins_left / 5
	sunflowers += run_earned + coin_sunflower_bonus

	# Record into Last-10 Run History Wall!
	for fid in fusions:
		record_fusion_discovered(String(fid))
	for eid in evolutions:
		record_evolution_discovered(String(eid))
	run_history.push_front({
		"victory": is_victory,
		"animal_id": animal_id,
		"loadout": loadout_id,
		"mode": game_mode,
		"ascension": ascension,
		"kills": kills,
		"towers": towers,
		"elapsed": int(round(elapsed)),
		"fusions": fusions.duplicate(),
		"evolutions": evolutions.duplicate(),
		"sunflowers": run_earned + coin_sunflower_bonus,
		"coin_bonus": coin_sunflower_bonus,
	})
	while run_history.size() > 10:
		run_history.pop_back()

	# Evaluate Rolling Bounty Quests!
	var completed_bounties: Array = []
	var bounty_reward_total := 0
	var remaining: Array = []
	for qid in active_bounties:
		var q := get_bounty_data(String(qid))
		if q.is_empty():
			continue
		var done := false
		match String(q["type"]):
			"kills": done = kills >= int(q["target"])
			"combo": done = max_combo >= int(q["target"])
			"props": done = props >= int(q["target"])
			"towers": done = towers >= int(q["target"])
			"synergy": done = synergies.size() >= int(q["target"])
			"silence": done = silence >= int(q["target"])
			"hero": done = (animal_id == String(q["hero"]) and kills >= int(q["target"]))
			"endless_sec": done = (game_mode == "endless" and elapsed >= float(q["target"]))
		if done:
			completed_bounties.append(q)
			var rew := int(q["reward"])
			bounty_reward_total += rew
			sunflowers += rew
		else:
			remaining.append(qid)
	active_bounties = remaining
	_ensure_bounties()

	# Check achievements
	if towers >= 1: try_unlock_achievement("first_tower")
	if is_victory: try_unlock_achievement("first_win")
	if is_victory and game_mode == "hard": try_unlock_achievement("hard_win")
	if endless_loops >= 1: try_unlock_achievement("endless_loop")
	if max_combo >= 50: try_unlock_achievement("combo_50")
	if max_combo >= 120: try_unlock_achievement("combo_120")
	if props >= 15: try_unlock_achievement("props_15")
	if buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES: try_unlock_achievement("full_squad")
	for bid in buddies.keys():
		if int(buddies[bid]) >= 5:
			try_unlock_achievement("buddy_awaken")
			break
	if synergies.size() >= 1: try_unlock_achievement("synergy_on")
	if silence >= 3: try_unlock_achievement("silence_3")
	var cleared_arr: Array = records.get("cleared_animals", [])
	if cleared_arr.size() >= 4:
		try_unlock_achievement("all_heroes")

	pet_bond_xp_cycle.clear()
	_batching_save = false
	save_now()
	return {
		"run_earned": run_earned,
		"coin_sunflower_bonus": coin_sunflower_bonus,
		"quiet_coins_left": coins_left,
		"bounty_earned": bounty_reward_total,
		"sunflowers_earned": run_earned + coin_sunflower_bonus + bounty_reward_total,
		"completed_bounties": completed_bounties,
		"bond_gain": bond_gain,
		"bond_leveled": bond_leveled,
		"bond_level": get_hero_bond_level(animal_id),
		"total_sunflowers": sunflowers,
		"new_achievements": current_run_achievements.duplicate(),
		"synergies": synergies.duplicate(),
		"game_mode": game_mode,
		"endless_loops": endless_loops,
		"ascension_unlocked": asc_unlocked_now,
		"max_ascension_unlocked": max_ascension_unlocked,
	}
