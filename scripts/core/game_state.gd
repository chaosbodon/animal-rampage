extends Node

const TARGET_TOWERS := BalanceConfig.TARGET_TOWERS
const MAX_BUDDY_LEVEL := 5

var animal_id: String = "shiba"
var loadout_id: String = "default" # "default" or "alt" (2nd combat loadout!)
var game_mode: String = "normal"   # "normal", "hard", "endless"
var ascension_level: int = 0       # 0 .. 5 ("城市喧嚣度")
var endless_loops: int = 0
var xp: float = 0.0
var level: int = 1
var xp_to_next: float = 40.0
var pending_drafts: int = 0
var pending_chest_drafts: int = 0
var pending_evo_drafts: int = 0
var quiet_coins: int = 0
var total_coins_earned: int = 0

var buddies: Dictionary = {}       # buddy_id -> int level (1..5), max BalanceConfig.MAX_SQUAD_BUDDIES
var upgrade_mods: Dictionary = {}
var upgrade_ranks: Dictionary = {} # up_id -> int rank (0..BalanceConfig.MAX_UPGRADE_RANK)
var hero_evolutions: Dictionary = {} # evo_id -> true (isolated transformative hero upgrades!)
var banished_ids: Dictionary = {}  # id -> true (permanently removed from draft pool this run)
var shop_locked_items: Array = []  # Persists locked shop items across acts!
var shop_reroll_cost: int = 10
var manual_aim: bool = false
var draft_rerolls: int = BalanceConfig.BASE_DRAFT_REROLLS
var draft_banishes: int = BalanceConfig.BASE_DRAFT_BANISHES
var preferred_starter_buddy: String = ""
var active_run_boons: Array[String] = []
var active_boon_mods: Dictionary = {}
var last_run_summary: Dictionary = {}

# Open-City Escape Progress & Run Stats
var towers_smashed: int = 0
var escape_progress: float = 0.0   # 0.0 .. 100.0
var total_kills: int = 0
var elites_killed: int = 0
var props_triggered: int = 0
var silence_bonuses: int = 0
var ults_used: int = 0
var max_combo: int = 0
var elapsed_time: float = 0.0
var victory: bool = false
var damage_stats: Dictionary = {
	"hero": 0.0,
	"fusions": 0.0,
	"props": 0.0,
	"buddies": {},
	"total": 0.0,
}

# Zero-Allocation Dirty-Flag Caches (O(1) per-hit lookups during dense 60 FPS swarms!)
var _cache_dirty: bool = true
var _cached_stats: Dictionary = {}
var _cached_arch_points: Dictionary = {}
var _cached_fusions: Array[String] = []
var _cached_synergies: Array[String] = []
var _keybind_version: int = 0
var _key_label_cache: Dictionary = {}
var _key_label_cache_ver: int = -1

const REBINDABLE_ACTIONS := ["active_skill", "ultimate_skill", "toggle_aim", "pause_game"]
const DEFAULT_ACTION_KEYS := {
	"active_skill": [KEY_SPACE],
	"ultimate_skill": [KEY_E, KEY_Q],
	"toggle_aim": [KEY_TAB],
	"pause_game": [KEY_ESCAPE],
}
const ACTION_DISPLAY_NAMES := {
	"active_skill": "主动技",
	"ultimate_skill": "暴走大招",
	"toggle_aim": "切换瞄准",
	"pause_game": "暂停",
}
const RESERVED_KEYBIND_KEYS := [
	KEY_W, KEY_A, KEY_S, KEY_D,
	KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT,
	KEY_1, KEY_2, KEY_3, KEY_4,
	KEY_R, KEY_M, KEY_F,
	KEY_ENTER, KEY_KP_ENTER,
	KEY_META, KEY_CAPSLOCK, KEY_NUMLOCK, KEY_SCROLLLOCK,
]

var last_input_device: String = "kbm"


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if (event as InputEventKey).pressed:
			last_input_device = "kbm"
	elif event is InputEventMouseButton:
		if (event as InputEventMouseButton).pressed:
			last_input_device = "kbm"
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length_squared() > 16.0:
			last_input_device = "kbm"
	elif event is InputEventJoypadButton:
		if (event as InputEventJoypadButton).pressed:
			last_input_device = "gamepad"
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.35:
			last_input_device = "gamepad"


static func get_event_key(event: InputEvent) -> int:
	if not (event is InputEventKey):
		return KEY_NONE
	var kev := event as InputEventKey
	if kev.physical_keycode != KEY_NONE:
		return int(kev.physical_keycode)
	if kev.keycode != KEY_NONE:
		return int(kev.keycode)
	return int(kev.key_label)


func _ready() -> void:
	ensure_input_actions()
	if SaveManager != null:
		SaveManager.save_updated.connect(invalidate_cache)
		manual_aim = bool(SaveManager.get_setting("default_manual_aim", false))


func invalidate_cache() -> void:
	_cache_dirty = true


func _ensure_cache() -> void:
	if not _cache_dirty:
		return
	_cache_dirty = false
	_cached_synergies = _compute_active_synergies()
	_cached_arch_points = _compute_archetype_points()
	_cached_fusions = _compute_active_fusions(_cached_arch_points)
	_cached_stats = _compute_stats(_cached_synergies)
	_cached_stats.make_read_only()


func ensure_input_actions() -> void:
	var bindings := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"active_skill": [KEY_SPACE],
		"ultimate_skill": [KEY_E, KEY_Q],
		"toggle_aim": [KEY_TAB],
		"pause_game": [KEY_ESCAPE],
		"interact": [KEY_F],
	}
	for action_name in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		for keycode in bindings[action_name]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			if not InputMap.action_has_event(action_name, ev):
				InputMap.action_add_event(action_name, ev)
	var rmb := InputEventMouseButton.new()
	rmb.button_index = MOUSE_BUTTON_RIGHT
	if not InputMap.action_has_event("active_skill", rmb):
		InputMap.action_add_event("active_skill", rmb)

	# Full Native Gamepad / Steam Deck Bindings (Left Stick, D-Pad, A/RB, Y/LB, X/Back, Start)!
	var joy_axes := [
		["move_left", JOY_AXIS_LEFT_X, -1.0],
		["move_right", JOY_AXIS_LEFT_X, 1.0],
		["move_up", JOY_AXIS_LEFT_Y, -1.0],
		["move_down", JOY_AXIS_LEFT_Y, 1.0],
	]
	for ja in joy_axes:
		var ev := InputEventJoypadMotion.new()
		ev.device = -1
		ev.axis = int(ja[1])
		ev.axis_value = float(ja[2])
		if not InputMap.action_has_event(String(ja[0]), ev):
			InputMap.action_add_event(String(ja[0]), ev)
	var joy_btns := {
		"move_up": [JOY_BUTTON_DPAD_UP],
		"move_down": [JOY_BUTTON_DPAD_DOWN],
		"move_left": [JOY_BUTTON_DPAD_LEFT],
		"move_right": [JOY_BUTTON_DPAD_RIGHT],
		"active_skill": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER],
		"ultimate_skill": [JOY_BUTTON_Y, JOY_BUTTON_LEFT_SHOULDER],
		"toggle_aim": [JOY_BUTTON_X, JOY_BUTTON_BACK],
		"pause_game": [JOY_BUTTON_START],
		"interact": [JOY_BUTTON_Y],
	}
	for aname in joy_btns.keys():
		for bidx in joy_btns[aname]:
			var jb := InputEventJoypadButton.new()
			jb.device = -1
			jb.button_index = int(bidx)
			if not InputMap.action_has_event(aname, jb):
				InputMap.action_add_event(aname, jb)
	apply_custom_keybinds()


func _is_key_usable_for_action(action_name: String, kc: int) -> Dictionary:
	if kc == KEY_NONE:
		return {"ok": false, "reason": "invalid", "message": I18n.t("无效键位", "Invalid key")}
	if kc in RESERVED_KEYBIND_KEYS:
		return {
			"ok": false,
			"reason": "reserved",
			"message": I18n.t("⚠️ [%s] 为移动/选卡/交互保留键，请按其他键（ESC 取消）", "⚠️ [%s] is reserved for movement/UI, pick another (ESC to cancel)") % OS.get_keycode_string(kc as Key),
		}
	if kc == KEY_SPACE and action_name != "active_skill":
		return {
			"ok": false,
			"reason": "ui_conflict",
			"message": I18n.t("⚠️ [Space] 用于菜单确认与默认主动技，不可改绑到「%s」", "⚠️ [Space] cannot be rebound to [%s]") % I18n.tx(String(ACTION_DISPLAY_NAMES.get(action_name, action_name))),
		}
	if kc == KEY_TAB and action_name != "toggle_aim":
		return {
			"ok": false,
			"reason": "ui_conflict",
			"message": I18n.t("⚠️ [Tab] 为切换瞄准专用键，不可改绑到「%s」", "⚠️ [Tab] is dedicated to Toggle Aim, cannot bind to [%s]") % I18n.tx(String(ACTION_DISPLAY_NAMES.get(action_name, action_name))),
		}
	if kc == KEY_ESCAPE and action_name != "pause_game":
		return {
			"ok": false,
			"reason": "ui_conflict",
			"message": I18n.t("⚠️ [ESC] 为全局返回/暂停键，不可改绑到「%s」", "⚠️ [ESC] is reserved for Back/Pause, cannot bind to [%s]") % I18n.tx(String(ACTION_DISPLAY_NAMES.get(action_name, action_name))),
		}
	return {"ok": true}


func _parse_key_list(raw: Variant) -> Array[int]:
	var out: Array[int] = []
	if raw is Array:
		for item in (raw as Array):
			var k := int(item)
			if k != KEY_NONE and not (k in out):
				out.append(k)
	elif raw is int or raw is float:
		var k := int(raw)
		if k != KEY_NONE:
			out.append(k)
	return out


func get_action_keycodes(action_name: String) -> Array[int]:
	var kb: Dictionary = SaveManager.get_setting("keybinds", {}) if SaveManager != null else {}
	var def_list: Array = DEFAULT_ACTION_KEYS.get(action_name, [])
	var parsed: Array[int] = []
	if kb.has(action_name):
		parsed = _parse_key_list(kb[action_name])
	if parsed.is_empty():
		for dk in def_list:
			parsed.append(int(dk))
	return parsed


func validate_keybind(action_name: String, kc: int, _slot_idx: int = 0) -> Dictionary:
	if not (action_name in REBINDABLE_ACTIONS):
		return {"ok": false, "reason": "unknown_action", "message": I18n.t("未知动作", "Unknown action")}
	var chk := _is_key_usable_for_action(action_name, kc)
	if not bool(chk.get("ok", false)):
		return chk
	for other in REBINDABLE_ACTIONS:
		if other == action_name:
			continue
		var other_keys := get_action_keycodes(other)
		if kc in other_keys:
			return {
				"ok": false,
				"reason": "duplicate",
				"conflict_action": other,
				"message": I18n.t("⚠️ [%s] 已被「%s」占用，请换一个键（ESC 取消）", "⚠️ [%s] is already bound to [%s] (ESC to cancel)") % [
					OS.get_keycode_string(kc as Key),
					I18n.tx(String(ACTION_DISPLAY_NAMES.get(other, other))),
				],
			}
	return {"ok": true}


func set_custom_keybind(action_name: String, kc: int, slot_idx: int = 0) -> Dictionary:
	if not (action_name in REBINDABLE_ACTIONS):
		return {"ok": false, "reason": "unknown_action", "message": I18n.t("未知动作", "Unknown action")}
	var cur := get_action_keycodes(action_name)
	if slot_idx == 1 and (kc == KEY_BACKSPACE or kc == KEY_DELETE):
		var trimmed: Array[int] = []
		if cur.size() > 0:
			trimmed.append(cur[0])
		if SaveManager != null:
			var kb_del: Dictionary = (SaveManager.get_setting("keybinds", {}) as Dictionary).duplicate(true)
			if trimmed.is_empty():
				kb_del.erase(action_name)
			else:
				kb_del[action_name] = trimmed
			SaveManager.set_setting("keybinds", kb_del)
		apply_custom_keybinds()
		return {"ok": true, "cleared_secondary": true}

	var v := validate_keybind(action_name, kc, slot_idx)
	if not bool(v.get("ok", false)):
		return v

	var next_keys: Array[int] = []
	if slot_idx == 0:
		next_keys.append(kc)
		# Preserve secondary key (e.g. [E, Q] -> [X, Q]) unless identical or claimed by another action!
		if cur.size() >= 2 and cur[1] != kc:
			var sec_v := validate_keybind(action_name, cur[1], 1)
			if bool(sec_v.get("ok", false)):
				next_keys.append(cur[1])
	else:
		var prim := cur[0] if cur.size() > 0 else int(DEFAULT_ACTION_KEYS[action_name][0])
		next_keys.append(prim)
		if kc != prim:
			next_keys.append(kc)

	if SaveManager != null:
		var kb: Dictionary = (SaveManager.get_setting("keybinds", {}) as Dictionary).duplicate(true)
		kb[action_name] = next_keys
		SaveManager.set_setting("keybinds", kb)
	apply_custom_keybinds()
	return {"ok": true, "keys": next_keys}


func apply_custom_keybinds() -> void:
	var kb: Dictionary = SaveManager.get_setting("keybinds", {}) if SaveManager != null else {}
	var claimed: Dictionary = {} # int keycode -> action_name

	for act in REBINDABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		# Replace keyboard events while preserving mouse & gamepad events!
		var existing := InputMap.action_get_events(act)
		for ev in existing:
			if ev is InputEventKey:
				InputMap.action_erase_event(act, ev)

		var chosen: Array[int] = []
		var cand: Array[int] = []
		if kb.has(act):
			cand = _parse_key_list(kb[act])
		for kc in cand:
			if claimed.has(kc):
				continue
			if not bool(_is_key_usable_for_action(act, kc).get("ok", false)):
				continue
			if not (kc in chosen):
				chosen.append(kc)
				claimed[kc] = act

		if chosen.is_empty():
			for def_kc in DEFAULT_ACTION_KEYS[act]:
				var dk := int(def_kc)
				if claimed.has(dk):
					continue
				chosen.append(dk)
				claimed[dk] = act

		for kc in chosen:
			var nev := InputEventKey.new()
			nev.physical_keycode = kc as Key
			InputMap.action_add_event(act, nev)

		# Always keep KEY_ESCAPE bound as universal pause/back fallback!
		if act == "pause_game" and not (KEY_ESCAPE in chosen):
			var esc_ev := InputEventKey.new()
			esc_ev.physical_keycode = KEY_ESCAPE
			InputMap.action_add_event(act, esc_ev)
	_keybind_version += 1
	_key_label_cache.clear()


static func _joy_btn_name(bidx: int) -> String:
	match bidx:
		JOY_BUTTON_A: return "A"
		JOY_BUTTON_B: return "B"
		JOY_BUTTON_X: return "X"
		JOY_BUTTON_Y: return "Y"
		JOY_BUTTON_LEFT_SHOULDER: return "LB"
		JOY_BUTTON_RIGHT_SHOULDER: return "RB"
		JOY_BUTTON_BACK: return "Back"
		JOY_BUTTON_START: return "Start"
		JOY_BUTTON_DPAD_UP: return "D-Up"
		JOY_BUTTON_DPAD_DOWN: return "D-Down"
		JOY_BUTTON_DPAD_LEFT: return "D-Left"
		JOY_BUTTON_DPAD_RIGHT: return "D-Right"
		_: return "Pad%d" % bidx


static func _mouse_btn_name(bidx: int) -> String:
	match bidx:
		MOUSE_BUTTON_LEFT: return "LMB"
		MOUSE_BUTTON_RIGHT: return "RMB"
		MOUSE_BUTTON_MIDDLE: return "MMB"
		_: return "M%d" % bidx


func get_action_key_label(action_name: String, mode: String = "auto") -> String:
	if not InputMap.has_action(action_name):
		return "?"
	if _key_label_cache_ver != _keybind_version:
		_key_label_cache.clear()
		_key_label_cache_ver = _keybind_version
	var cache_key := action_name + "|" + mode + "|" + last_input_device
	if _key_label_cache.has(cache_key):
		return String(_key_label_cache[cache_key])
	var keys: Array[String] = []
	var mice: Array[String] = []
	var pads: Array[String] = []
	var pause_custom := (action_name == "pause_game") and not (KEY_ESCAPE in get_action_keycodes("pause_game"))
	for ev in InputMap.action_get_events(action_name):
		if ev is InputEventKey:
			var kc := get_event_key(ev)
			if kc != KEY_NONE:
				if pause_custom and kc == KEY_ESCAPE:
					continue
				var ks := OS.get_keycode_string(kc as Key)
				if ks != "" and not (ks in keys):
					keys.append(ks)
		elif ev is InputEventMouseButton:
			var ms := _mouse_btn_name(int((ev as InputEventMouseButton).button_index))
			if not (ms in mice):
				mice.append(ms)
		elif ev is InputEventJoypadButton:
			var ps := _joy_btn_name(int((ev as InputEventJoypadButton).button_index))
			if not (ps in pads):
				pads.append(ps)
	if pause_custom and keys.is_empty():
		keys.append(OS.get_keycode_string(KEY_ESCAPE))

	var res := "?"
	match mode:
		"primary":
			if keys.size() > 0: res = keys[0]
			elif mice.size() > 0: res = mice[0]
			elif pads.size() > 0: res = pads[0]
		"keyboard":
			res = "/".join(keys) if keys.size() > 0 else I18n.t("未绑定", "Unbound")
		"mouse":
			res = "/".join(mice) if mice.size() > 0 else "?"
		"gamepad":
			res = "/".join(pads) if pads.size() > 0 else "?"
		_:
			if last_input_device == "gamepad" and pads.size() > 0:
				res = "/".join(pads)
			elif keys.size() > 0:
				res = "/".join(keys)
			elif mice.size() > 0:
				res = "/".join(mice)
			elif pads.size() > 0:
				res = "/".join(pads)
	_key_label_cache[cache_key] = res
	return res


func format_key_tokens(text: String) -> String:
	var out := text
	var sk := get_action_key_label("active_skill")
	var ult := get_action_key_label("ultimate_skill")
	var aim := get_action_key_label("toggle_aim")
	var inter := get_action_key_label("interact")
	out = out.replace("[Space]", "[%s]" % sk)
	out = out.replace("(Space/右键)", "(%s/右键)" % sk)
	out = out.replace("(Space/RMB)", "(%s/RMB)" % sk)
	out = out.replace("[E]", "[%s]" % ult)
	out = out.replace("(E)", "(%s)" % ult)
	out = out.replace("[Tab]", "[%s]" % aim)
	out = out.replace("按 Tab ", "按 %s " % aim)
	out = out.replace("Press Tab ", "Press %s " % aim)
	out = out.replace("[F]", "[%s]" % inter)
	return out


func record_damage(bucket: String, amount: float, sub_id: String = "") -> void:
	if amount <= 0.0:
		return
	damage_stats["total"] = float(damage_stats.get("total", 0.0)) + amount
	if bucket == "buddy" and sub_id != "":
		var bd: Dictionary = damage_stats["buddies"]
		bd[sub_id] = float(bd.get(sub_id, 0.0)) + amount
	elif damage_stats.has(bucket):
		damage_stats[bucket] = float(damage_stats[bucket]) + amount
	else:
		damage_stats["hero"] = float(damage_stats["hero"]) + amount


func start_new_run(selected_animal_id: String, p_mode: String = "normal", p_ascension: int = -1, p_loadout: String = "", p_starter_buddy: String = "") -> void:
	animal_id = selected_animal_id if DataCatalog.ANIMALS.has(selected_animal_id) else "shiba"
	game_mode = p_mode if (SaveManager != null and SaveManager.GAME_MODES.has(p_mode)) else "normal"
	if p_ascension >= 0:
		ascension_level = clampi(p_ascension, 0, DataCatalog.ASCENSION_LEVELS.size() - 1)
	elif SaveManager != null:
		ascension_level = clampi(SaveManager.selected_ascension, 0, DataCatalog.ASCENSION_LEVELS.size() - 1)
	else:
		ascension_level = 0
	if p_loadout != "":
		loadout_id = p_loadout
	elif SaveManager != null:
		loadout_id = SaveManager.get_hero_loadout(animal_id)
	else:
		loadout_id = "default"
	endless_loops = 0
	xp = 0.0
	level = 1
	xp_to_next = BalanceConfig.get_xp_for_level(1)
	pending_drafts = 0
	pending_chest_drafts = 0
	pending_evo_drafts = 0
	quiet_coins = 0
	total_coins_earned = 0
	last_run_summary.clear()
	buddies.clear()
	upgrade_mods.clear()
	upgrade_ranks.clear()
	hero_evolutions.clear()
	banished_ids.clear()
	shop_locked_items.clear()
	shop_reroll_cost = 10
	active_run_boons.clear()
	active_boon_mods.clear()
	if SaveManager != null:
		SaveManager.reset_run_achievement_tracker()
		manual_aim = bool(SaveManager.get_setting("default_manual_aim", false))
		var boon_res := SaveManager.consume_run_boons_for_run()
		var b_ids: Array = boon_res.get("boon_ids", [])
		for bid in b_ids:
			active_run_boons.append(String(bid))
		var b_mods: Dictionary = boon_res.get("mods", {})
		for bk in b_mods.keys():
			active_boon_mods[String(bk)] = float(b_mods[bk])
	invalidate_cache()
	var init_stats := get_stats()
	draft_rerolls = BalanceConfig.BASE_DRAFT_REROLLS + int(round(float(init_stats.get("bonus_rerolls", 0.0))))
	draft_banishes = BalanceConfig.BASE_DRAFT_BANISHES + int(round(float(active_boon_mods.get("bonus_banishes", 0.0))))
	var start_coins := int(round(float(active_boon_mods.get("start_coins", 0.0))))
	if start_coins > 0:
		quiet_coins += start_coins
		total_coins_earned += start_coins

	towers_smashed = 0
	escape_progress = 0.0
	total_kills = 0
	elites_killed = 0
	props_triggered = 0
	silence_bonuses = 0
	ults_used = 0
	max_combo = 0
	elapsed_time = 0.0
	victory = false
	damage_stats = {"hero": 0.0, "fusions": 0.0, "props": 0.0, "buddies": {}, "total": 0.0}

	if DataCatalog.BUDDIES.has(p_starter_buddy):
		buddies[p_starter_buddy] = 1
	else:
		# Start with 1 symmetric complementary buddy (every hero starts at exact 1+1 archetype points!)
		match animal_id:
			"shiba": buddies["hedgehog"] = 1   # 💥 Blast 1 + 🔥 Rush 1
			"cat": buddies["fox"] = 1          # 🔥 Rush 1 + ⚡ Volt 1
			"hamster": buddies["bunny"] = 1    # ⚡ Volt 1 + 💥 Blast 1
			"capybara": buddies["frog"] = 1    # 🌸 Zen 1  + ⚡ Volt 1
	invalidate_cache()


func get_animal_data() -> Dictionary:
	return DataCatalog.ANIMALS[animal_id]


func get_loadout_data() -> Dictionary:
	var hmap: Dictionary = DataCatalog.HERO_LOADOUTS.get(animal_id, {})
	return hmap.get(loadout_id, hmap.get("default", {}))


func is_alt_loadout() -> bool:
	return loadout_id == "alt"


func get_ascension_data(p_asc: int = -1) -> Dictionary:
	var idx := ascension_level if p_asc < 0 else p_asc
	return DataCatalog.ASCENSION_LEVELS[clampi(idx, 0, DataCatalog.ASCENSION_LEVELS.size() - 1)]


func get_combined_difficulty_mults(p_mode: String = "", p_ascension: int = -1) -> Dictionary:
	# Blend Mode + Ascension additively (with sane ceilings) so Hard + Ascension Lv.5 never explodes multiplicatively!
	var eff_mode := game_mode if p_mode == "" else p_mode
	var mode_d: Dictionary = SaveManager.GAME_MODES.get(eff_mode, SaveManager.GAME_MODES["normal"]) if SaveManager != null else {"enemy_hp_mult": 1.0, "enemy_spd_mult": 1.0, "sf_mult": 1.0}
	var asc_d: Dictionary = get_ascension_data(p_ascension)
	var m_hp := float(mode_d.get("enemy_hp_mult", 1.0)) - 1.0
	var a_hp := float(asc_d.get("enemy_hp_mult", 1.0)) - 1.0
	var m_spd := float(mode_d.get("enemy_spd_mult", 1.0)) - 1.0
	var a_spd := float(asc_d.get("enemy_spd_mult", 1.0)) - 1.0
	var m_sf := float(mode_d.get("sf_mult", 1.0)) - 1.0
	var a_sf := float(asc_d.get("sf_mult", 1.0)) - 1.0
	var blend_w := 0.65 if (m_hp > 0.20 and a_hp > 0.0) else 1.0
	return {
		"enemy_hp_mult": clampf(1.0 + m_hp + a_hp * blend_w, 1.0, 2.05),
		"enemy_spd_mult": clampf(1.0 + m_spd + a_spd * blend_w, 1.0, 1.28),
		"tower_hp_mult": clampf(float(asc_d.get("tower_hp_mult", 1.0)) + m_hp * 0.35, 1.0, 1.80),
		"sf_mult": clampf(1.0 + m_sf + a_sf * blend_w, 1.0, 2.80),
	}


func add_xp(amount: float) -> bool:
	var xp_mult := 1.0 + float(get_stats().get("xp_mult", 0.0))
	xp += amount * xp_mult
	var leveled := false
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		if level == BalanceConfig.EVO_DRAFT_LEVEL and get_unowned_evolutions().size() > 0:
			pending_evo_drafts += 1
		else:
			pending_drafts += 1
		xp_to_next = BalanceConfig.get_xp_for_level(level)
		leveled = true
	return leveled


func add_coins(base_amount: int) -> int:
	if base_amount <= 0:
		return 0
	var mult := 1.0 + float(get_stats().get("coin_mult", 0.0))
	var gained := maxi(1, int(round(float(base_amount) * mult)))
	quiet_coins += gained
	total_coins_earned += gained
	return gained


func spend_coins(cost: int) -> bool:
	if cost <= 0:
		return true
	if quiet_coins < cost:
		return false
	quiet_coins -= cost
	return true


func has_evolution(evo_id: String) -> bool:
	return bool(hero_evolutions.get(evo_id, false))


func unlock_evolution(evo_id: String) -> bool:
	if evo_id == "" or hero_evolutions.has(evo_id):
		return false
	hero_evolutions[evo_id] = true
	invalidate_cache()
	return true


func get_unowned_evolutions() -> Array:
	var list: Array = DataCatalog.HERO_EVOLUTIONS.get(animal_id, [])
	var out: Array = []
	for ev in list:
		if not has_evolution(String(ev["id"])):
			out.append(ev)
	return out


func roll_evolution_choices() -> Array:
	var pool := get_unowned_evolutions()
	pool.shuffle()
	var choices: Array = []
	for ev in pool:
		if choices.size() >= 3:
			break
		choices.append({
			"kind": "evolution",
			"id": ev["id"],
			"can_banish": false,
			"rarity": 4,
			"rarity_badge": I18n.t("🌟 专属进化", "🌟 Evolution"),
			"badge": I18n.t("🌟 %s 专属形态质变", "🌟 %s Hero Evolution") % I18n.tx(get_animal_data()["short_name"]),
			"icon": ev["icon"],
			"title": I18n.tx(ev["title"]),
			"stat_line": I18n.t("独立进化池 · 永久改变技能形态", "Dedicated Evo Pool · Permanently transforms skills"),
			"desc": I18n.tx(ev["desc"]),
			"synergy_note": I18n.t("✨ 绝不稀释流派卡池的专属进化!", "✨ Exclusive evolution—never dilutes build pool!"),
			"activates_synergy": true,
			"color": ev["color"],
			"card_bg": Color("#FFF8E6"),
		})
	return choices


func roll_curse_choices(count: int = 3) -> Array:
	var pool: Array = []
	for up in DataCatalog.HERO_UPGRADES:
		if String(up.get("archetype", "")) != "curse":
			continue
		var uid := String(up["id"])
		if banished_ids.has(uid):
			continue
		if int(upgrade_ranks.get(uid, 0)) >= DataCatalog.get_upgrade_max_rank(uid):
			continue
		pool.append(up)
	pool.shuffle()
	var choices: Array = []
	for i in range(mini(count, pool.size())):
		var up: Dictionary = pool[i]
		var c_mods: Dictionary = up["mods"]
		choices.append({
			"kind": "upgrade",
			"id": up["id"],
			"archetype": "curse",
			"can_banish": false,
			"rarity": 4,
			"rarity_badge": I18n.t("🎲 变律遗物", "🎲 Curse Relic"),
			"badge": I18n.t("🔮 神龛血契 · 唯一变律", "🔮 Shrine Blood Pact · Unique Relic"),
			"icon": up["icon"],
			"title": I18n.tx(up["title"]),
			"stat_line": format_mods_summary(c_mods),
			"desc": I18n.tx(up["desc"]),
			"synergy_note": I18n.t("⚡ 改变战斗节奏的高收益契约!", "⚡ High-reward rule-bending pact!"),
			"activates_synergy": true,
			"mods": c_mods,
			"color": up["color"],
			"card_bg": Color("#F9F2FF"),
		})
	return choices


func roll_shrine_offers(player_hp: float, player_max_hp: float, p_quiet_coins: int) -> Array:
	var hp_cost := mini(int(round(player_max_hp * 0.20)), maxi(0, int(floor(player_hp)) - 1))
	var db_cost := 18.0 if hp_cost <= 1 else 0.0
	var offers: Array = [
		{
			"id": "curse_bargain",
			"icon": "🩸",
			"title": I18n.t("血契遗物祭坛", "Blood Pact Relic Altar"),
			"cost_line": (I18n.t("消耗 %d 点生命（不致死）", "Pay %d HP (non-lethal)") % hp_cost) if hp_cost > 1 else I18n.t("激怒 +18 dB 城市分贝", "Spike +18 dB City Noise"),
			"reward_line": I18n.t("3 选 1 变律遗物 · +25 🪙", "Pick 1 of 3 Curse Relics · +25 🪙"),
			"desc": I18n.t("献上部分生命（至少保留 1 HP）向黑市神龛求取一枚改变构筑规则的稀有变律遗物！", "Offer some HP (never lethal) to draft a rare rule-bending Curse Relic!"),
			"hp_cost": hp_cost,
			"db_cost": db_cost,
			"coin_reward": 25,
			"color": Color("#B983FF"),
		},
		{
			"id": "noise_gamble",
			"icon": "📢",
			"title": I18n.t("喧嚣豪赌 · 黄金宝箱", "Noise Gamble · Gold Chest"),
			"cost_line": I18n.t("城市分贝 +28 dB · 立刻刷出伏兵", "City Noise +28 dB · Ambush Wave"),
			"reward_line": I18n.t("黄金觉醒宝箱 +1 · +35% 怒气 · +20 🪙", "Gold Chest +1 · +35% Rage · +20 🪙"),
			"desc": I18n.t("敲响神龛洪钟引爆周围分贝警报并击退伏兵，换取一颗立即开启的黄金觉醒宝箱！", "Ring the shrine bell to trigger an ambush and claim an instant Gold Awakening Chest!"),
			"db_cost": 28.0,
			"coin_reward": 20,
			"rage_reward": 35.0,
			"color": Color("#FF7A6B"),
		},
	]
	if p_quiet_coins >= 18:
		offers.append({
			"id": "coin_blessing",
			"icon": "🪙",
			"title": I18n.t("静谧祈愿 · 全能祝福", "Quiet Prayer · Full Blessing"),
			"cost_line": I18n.t("消耗 18 枚静音币", "Pay 18 Quiet Coins"),
			"reward_line": I18n.t("回血 45% + 25 护盾 · -25 dB · 刷新 +1", "Heal 45% + 25 Shield · -25 dB · +1 Reroll"),
			"desc": I18n.t("向街头神龛投入静音币，立刻大幅恢复状态、压低城市分贝并获赠选卡刷新次数！", "Toss Quiet Coins to restore HP & Shield, slash city noise, and gain a draft reroll!"),
			"coin_cost": 18,
			"heal_pct": 0.45,
			"shield_gain": 25.0,
			"db_drop": 25.0,
			"reroll_gain": 1,
			"color": Color("#64C987"),
		})
	else:
		offers.append({
			"id": "safe_bow",
			"icon": "🙏",
			"title": I18n.t("诚心一鞠躬", "Humble Bow"),
			"cost_line": I18n.t("无消耗 · 安全祝福", "Free · Safe Blessing"),
			"reward_line": I18n.t("回复 12 生命 · 城市分贝 -10 dB", "Heal +12 HP · City Noise -10 dB"),
			"desc": I18n.t("静音币不足 18 枚时也可虔诚祈祷，稳妥恢复少量状态后继续前进。", "Offer a polite bow for free to recover a bit of HP and calm the street."),
			"heal_flat": 12.0,
			"db_drop": 10.0,
			"color": Color("#7ED9B8"),
		})
	return offers


func _get_shop_chips() -> Array:
	return [
		{"id": "chip_dmg", "icon": "💥", "title": I18n.t("超频火力芯片", "Overclock Firepower Chip"), "mods": {"damage": 0.16, "boss_dmg_mult": 0.10}, "cost": 24, "color": Color("#FF8C42"), "desc": I18n.t("街头改装火力模块，永久提升全伤害与对精英/Boss 威力！", "Street-tuned power module boosting all DMG and Elite/Boss damage!")},
		{"id": "chip_crit", "icon": "🎯", "title": I18n.t("霓虹精准镜片", "Neon Precision Lens"), "mods": {"crit_chance": 0.11, "attack_speed": 0.10}, "cost": 24, "color": Color("#FF7AA2"), "desc": I18n.t("暴击与攻速双重强化，暴击溢出自动按 1:2 转为暴伤！", "Boosts Crit & ATK SPD—overflow Crit converts 1:2 into Crit DMG!")},
		{"id": "chip_tank", "icon": "🛡️", "title": I18n.t("加厚防噪绒甲", "Padded Quiet Vest"), "mods": {"max_hp": 32.0, "armor": 2.5, "instant_heal": 35.0}, "cost": 20, "color": Color("#7ED9B8"), "desc": I18n.t("立刻回血并大幅提高最大生命与护甲，硬抗怪潮！", "Heals immediately while boosting Max HP & Armor to shrug off swarms!")},
		{"id": "chip_haste", "icon": "⚡", "title": I18n.t("涡轮冲刺芯片", "Turbo Dash Chip"), "mods": {"move_speed": 22.0, "skill_cd_mult": -0.10, "buddy_haste": 0.14}, "cost": 22, "color": Color("#7CC6FE"), "desc": I18n.t("跑得更快、主动技冷却更短、小队出手更勤快！", "Move faster, cut Skill CD, and speed up your entire buddy squad!")},
	]


func _make_shop_upgrade_item(up: Dictionary, price_scale: float) -> Dictionary:
	var is_curse := String(up.get("archetype", "")) == "curse"
	var rar := 4 if is_curse else (3 if randf() < 0.72 else 4)
	var rdata: Dictionary = DataCatalog.CARD_RARITIES.get(rar, DataCatalog.CARD_RARITIES[3])
	var mods: Dictionary = up["mods"] if is_curse else scale_mods_by_rarity(up["mods"], float(rdata["mult"]))
	return {
		"slot_type": "upgrade",
		"id": up["id"],
		"icon": up["icon"],
		"title": I18n.tx(up["title"]),
		"badge": I18n.t("🎲 黑市禁忌遗物 (风险自担)", "🎲 Black-Market Relic (High Risk)") if is_curse else (I18n.t("%s · 商店特供", "%s · Shop Special") % I18n.tx(rdata["badge"])),
		"stat_line": format_mods_summary(mods),
		"desc": I18n.tx(up["desc"]),
		"mods": mods,
		"cost": int(round((34.0 if is_curse else (24.0 if rar == 3 else 36.0)) * price_scale)),
		"color": up["color"],
		"locked": false,
		"sold": false,
	}


func _make_shop_buddy_item(bid: String, price_scale: float) -> Dictionary:
	var bd: Dictionary = DataCatalog.BUDDIES[bid]
	var lv := int(buddies.get(bid, 0))
	var is_aw := (lv + 1 >= MAX_BUDDY_LEVEL)
	return {
		"slot_type": "buddy",
		"id": bid,
		"icon": bd["icon"],
		"title": I18n.tx(bd["name"]),
		"badge": I18n.t("👑 觉醒券 Lv.5", "👑 Awaken Pass Lv.5") if is_aw else (I18n.t("🐾 招募券", "🐾 Recruit Pass") if lv == 0 else (I18n.t("⬆️ 升阶券 Lv.%d→%d", "⬆️ Rank Up Lv.%d→%d") % [lv, lv + 1])),
		"stat_line": I18n.tx(bd["role"]),
		"desc": I18n.tx(bd["awaken_desc"] if is_aw else bd["desc"]),
		"cost": int(round((40.0 if is_aw else (22.0 + float(lv) * 5.0)) * price_scale)),
		"color": Color("#FFB703") if is_aw else bd["accent"],
		"locked": false,
		"sold": false,
	}


func _make_shop_chip_item(ch: Dictionary, price_scale: float) -> Dictionary:
	return {
		"slot_type": "chip",
		"id": ch["id"],
		"icon": ch["icon"],
		"title": ch["title"],
		"badge": I18n.t("🔧 改装芯片", "🔧 Street Mod"),
		"stat_line": format_mods_summary(ch["mods"]),
		"desc": ch["desc"],
		"mods": ch["mods"],
		"cost": int(round(float(ch["cost"]) * price_scale)),
		"color": ch["color"],
		"locked": false,
		"sold": false,
	}


func _make_shop_utility_item(uid: String, price_scale: float) -> Dictionary:
	if uid == "util_draft_pack":
		return {
			"slot_type": "utility",
			"id": "util_draft_pack",
			"icon": "🎟️",
			"title": I18n.t("盲盒控池礼券", "Draft Control Voucher"),
			"badge": I18n.t("🎟️ 策略补给", "🎟️ Utility"),
			"stat_line": I18n.t("刷新 +2 次 · 禁用 +1 次 · 怒气 +35%", "Rerolls +2 · Banish +1 · Rage +35%"),
			"desc": I18n.t("立刻获得 2 次选卡刷新、1 次卡片禁用机会并补充 35% 暴走怒气！", "Gain 2 Draft Rerolls, 1 Banish, and +35% Rampage Rage instantly!"),
			"cost": int(round(16.0 * price_scale)),
			"color": Color("#C5A3FF"),
			"locked": false,
			"sold": false,
		}
	return {
		"slot_type": "utility",
		"id": "util_bento",
		"icon": "🍱",
		"title": I18n.t("全糖豪华便当", "Deluxe Sweet Bento"),
		"badge": I18n.t("🍱 战地补给", "🍱 Field Ration"),
		"stat_line": I18n.t("回复 65 生命 · +30 护盾 · 怒气 +40%", "Heal +65 HP · +30 Shield · Rage +40%"),
		"desc": I18n.t("瞬间恢复大量生命、叠加厚实护盾并大幅充能大招，备战下一幕！", "Instantly restore HP, stack a sturdy Shield, and charge Ult for the next act!"),
		"cost": int(round(14.0 * price_scale)),
		"color": Color("#7ED9B8"),
		"locked": false,
		"sold": false,
	}


func is_shop_item_valid(item: Dictionary) -> bool:
	var stype := String(item.get("slot_type", ""))
	var iid := String(item.get("id", ""))
	if iid != "" and banished_ids.has(iid):
		return false
	if stype == "buddy":
		var lv := int(buddies.get(iid, 0))
		if (lv == 0 and buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES) or lv >= MAX_BUDDY_LEVEL:
			return false
	elif stype == "upgrade" and iid != "" and not iid.begins_with("supply_box_"):
		if get_upgrade_rank(iid) >= DataCatalog.get_upgrade_max_rank(iid):
			return false
	return true


func _pick_replacement_shop_item(used_ids: Dictionary, prefer_type: String, price_scale: float) -> Dictionary:
	var try_order: Array = ["upgrade", "buddy", "chip", "utility"]
	if prefer_type == "buddy":
		try_order = ["buddy", "upgrade", "chip", "utility"]
	for kind in try_order:
		match kind:
			"upgrade":
				var normal_cand: Array = []
				var curse_cand: Array = []
				for up in DataCatalog.HERO_UPGRADES:
					var uid := String(up["id"])
					if banished_ids.has(uid) or used_ids.has(uid):
						continue
					if get_upgrade_rank(uid) < DataCatalog.get_upgrade_max_rank(uid):
						if String(up.get("archetype", "")) == "curse":
							curse_cand.append(up)
						else:
							normal_cand.append(up)
				normal_cand.shuffle()
				curse_cand.shuffle()
				var offer_curse := (curse_cand.size() > 0) and (normal_cand.is_empty() or randf() < 0.20)
				var pick: Dictionary = curse_cand[0] if offer_curse else (normal_cand[0] if normal_cand.size() > 0 else {})
				if not pick.is_empty():
					return _make_shop_upgrade_item(pick, price_scale)
			"buddy":
				var squad_full := buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES
				var bcand: Array = []
				for bid in DataCatalog.BUDDY_IDS:
					if banished_ids.has(bid) or used_ids.has(bid):
						continue
					var lv := int(buddies.get(bid, 0))
					if squad_full and lv == 0:
						continue
					if lv < MAX_BUDDY_LEVEL:
						bcand.append(bid)
				bcand.shuffle()
				if bcand.size() > 0:
					return _make_shop_buddy_item(String(bcand[0]), price_scale)
			"chip":
				var chip_cand: Array = []
				for ch_item in _get_shop_chips():
					if not used_ids.has(String(ch_item["id"])):
						chip_cand.append(ch_item)
				if chip_cand.size() > 0:
					return _make_shop_chip_item(chip_cand[randi() % chip_cand.size()], price_scale)
			"utility":
				var util_opts: Array = []
				if not used_ids.has("util_draft_pack"):
					util_opts.append("util_draft_pack")
				if not used_ids.has("util_bento"):
					util_opts.append("util_bento")
				if util_opts.size() > 0:
					var picked_util := String(util_opts[randi() % util_opts.size()])
					return _make_shop_utility_item(picked_util, price_scale)
	var fallback_chips := _get_shop_chips()
	return _make_shop_chip_item(fallback_chips[0], price_scale)


func validate_shop_inventory(inventory: Array, act_idx: int = 1) -> Array:
	var price_scale := 1.0 + float(maxi(0, act_idx - 1)) * 0.25 + float(endless_loops) * 0.35
	var out: Array = []
	var used_ids: Dictionary = {}
	var replace_indices: Array[int] = []
	for i in range(inventory.size()):
		var it: Dictionary = (inventory[i] as Dictionary).duplicate(true)
		var iid := String(it.get("id", ""))
		if bool(it.get("sold", false)):
			out.append(it)
			if iid != "":
				used_ids[iid] = true
			continue
		if is_shop_item_valid(it) and (iid == "" or not used_ids.has(iid)):
			if String(it.get("slot_type", "")) == "buddy" and DataCatalog.BUDDIES.has(iid):
				var refreshed := _make_shop_buddy_item(iid, price_scale)
				refreshed["locked"] = bool(it.get("locked", false))
				refreshed["sold"] = false
				it = refreshed
			out.append(it)
			if iid != "":
				used_ids[iid] = true
		else:
			out.append(it)
			replace_indices.append(i)
	for ri in replace_indices:
		var old_type := String((out[ri] as Dictionary).get("slot_type", ""))
		var rep := _pick_replacement_shop_item(used_ids, old_type, price_scale)
		var rep_id := String(rep.get("id", ""))
		if rep_id != "":
			used_ids[rep_id] = true
		out[ri] = rep
	return out


func roll_shop_inventory(act_idx: int = 1) -> Array:
	var items: Array = []
	var used_ids: Dictionary = {}
	# Carry over locked items first and track their IDs to guarantee ZERO duplicates!
	for locked in shop_locked_items:
		var cp: Dictionary = (locked as Dictionary).duplicate(true)
		if not is_shop_item_valid(cp):
			continue
		var lid := String(cp.get("id", ""))
		if lid != "" and used_ids.has(lid):
			continue
		cp["locked"] = true
		cp["sold"] = false
		items.append(cp)
		if lid != "":
			used_ids[lid] = true
	shop_locked_items.clear()

	var price_scale := 1.0 + float(maxi(0, act_idx - 1)) * 0.25 + float(endless_loops) * 0.35

	# Slot A: High-Rarity BD Upgrade (with ~20% opt-in Black-Market Curse Relic!)
	if items.size() < 4:
		var normal_cand: Array = []
		var curse_cand: Array = []
		for up in DataCatalog.HERO_UPGRADES:
			var uid := String(up["id"])
			if banished_ids.has(uid) or used_ids.has(uid):
				continue
			if get_upgrade_rank(uid) < DataCatalog.get_upgrade_max_rank(uid):
				if String(up.get("archetype", "")) == "curse":
					curse_cand.append(up)
				else:
					normal_cand.append(up)
		normal_cand.shuffle()
		curse_cand.shuffle()
		var offer_curse := (curse_cand.size() > 0) and (normal_cand.is_empty() or randf() < 0.20)
		var pick: Dictionary = curse_cand[0] if offer_curse else (normal_cand[0] if normal_cand.size() > 0 else {})
		if not pick.is_empty():
			used_ids[String(pick["id"])] = true
			items.append(_make_shop_upgrade_item(pick, price_scale))

	# Slot B: Buddy Recruit / Upgrade Voucher!
	if items.size() < 4:
		var squad_full := buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES
		var bcand: Array = []
		for bid in DataCatalog.BUDDY_IDS:
			if banished_ids.has(bid) or used_ids.has(bid):
				continue
			var lv := int(buddies.get(bid, 0))
			if squad_full and lv == 0:
				continue
			if lv < MAX_BUDDY_LEVEL:
				bcand.append(bid)
		bcand.shuffle()
		if bcand.size() > 0:
			var bid := String(bcand[0])
			used_ids[bid] = true
			items.append(_make_shop_buddy_item(bid, price_scale))

	# Slot C: Overclock Stat Chip (pure power boost, deduplicated!)
	var chips := _get_shop_chips()
	if items.size() < 4:
		var chip_cand: Array = []
		for ch_item in chips:
			if not used_ids.has(String(ch_item["id"])):
				chip_cand.append(ch_item)
		if chip_cand.size() > 0:
			var ch: Dictionary = chip_cand[randi() % chip_cand.size()]
			used_ids[String(ch["id"])] = true
			items.append(_make_shop_chip_item(ch, price_scale))

	# Slot D: Tactical Supply (Heal + Shield OR Reroll + Banish Pack, deduplicated with chip fallback!)
	while items.size() < 4:
		var util_opts: Array = []
		if not used_ids.has("util_draft_pack"):
			util_opts.append("util_draft_pack")
		if not used_ids.has("util_bento"):
			util_opts.append("util_bento")
		if util_opts.size() > 0:
			var picked_util := ""
			if util_opts.size() == 2:
				picked_util = "util_draft_pack" if (items.size() == 3 and randf() < 0.55) else "util_bento"
			else:
				picked_util = String(util_opts[0])
			used_ids[picked_util] = true
			items.append(_make_shop_utility_item(picked_util, price_scale))
		else:
			var fb_chips: Array = []
			for ch_item in chips:
				if not used_ids.has(String(ch_item["id"])):
					fb_chips.append(ch_item)
			if fb_chips.is_empty():
				break
			var ch_fb: Dictionary = fb_chips[randi() % fb_chips.size()]
			used_ids[String(ch_fb["id"])] = true
			items.append(_make_shop_chip_item(ch_fb, price_scale))

	return items


func save_locked_shop_items(inventory: Array) -> void:
	shop_locked_items.clear()
	for it in inventory:
		if bool(it.get("locked", false)) and not bool(it.get("sold", false)):
			shop_locked_items.append((it as Dictionary).duplicate(true))


func add_buddy_level(buddy_id: String) -> int:
	if banished_ids.has(buddy_id):
		return 0
	if not buddies.has(buddy_id) and buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES:
		return 0
	var cur := int(buddies.get(buddy_id, 0))
	var nxt := mini(MAX_BUDDY_LEVEL, cur + 1)
	buddies[buddy_id] = nxt
	invalidate_cache()
	return nxt


func replace_buddy(old_bid: String, new_bid: String) -> int:
	if not buddies.has(old_bid) or not DataCatalog.BUDDIES.has(new_bid) or buddies.has(new_bid):
		return 0
	var old_lv := int(buddies[old_bid])
	var inherited_lv := clampi(maxi(1, old_lv - 1), 1, MAX_BUDDY_LEVEL)
	buddies.erase(old_bid)
	buddies[new_bid] = inherited_lv
	invalidate_cache()
	return inherited_lv


func apply_upgrade_mods(mods: Dictionary, up_id: String = "") -> void:
	if up_id != "" and banished_ids.has(up_id):
		return
	if up_id != "" and not up_id.begins_with("supply_box_"):
		var max_rk := DataCatalog.get_upgrade_max_rank(up_id)
		var cur_rk := int(upgrade_ranks.get(up_id, 0))
		if cur_rk >= max_rk:
			return
		upgrade_ranks[up_id] = cur_rk + 1
	for k in mods.keys():
		if k == "instant_heal" or k == "instant_rage":
			continue
		upgrade_mods[k] = float(upgrade_mods.get(k, 0.0)) + float(mods[k])
	invalidate_cache()


func get_upgrade_rank(up_id: String) -> int:
	return int(upgrade_ranks.get(up_id, 0))


func get_archetype_points() -> Dictionary:
	_ensure_cache()
	return _cached_arch_points


func _compute_archetype_points() -> Dictionary:
	var pts := {"volt": 0, "blast": 0, "zen": 0, "rush": 0}
	var h_arch: String = String(DataCatalog.HERO_ARCHETYPE.get(animal_id, ""))
	if loadout_id == "alt":
		var l_archs: Array = get_loadout_data().get("archetypes", [])
		if l_archs.size() > 0:
			h_arch = String(l_archs[0])
	if pts.has(h_arch):
		pts[h_arch] = int(pts[h_arch]) + 1
	for bid in buddies.keys():
		var b_arch: String = String(DataCatalog.BUDDY_ARCHETYPE.get(String(bid), ""))
		if pts.has(b_arch):
			pts[b_arch] = int(pts[b_arch]) + 1
	for up in DataCatalog.HERO_UPGRADES:
		var rk := get_upgrade_rank(String(up["id"]))
		if rk > 0:
			var a_id := String(up.get("archetype", ""))
			if pts.has(a_id):
				pts[a_id] = int(pts[a_id]) + rk
	return pts


func get_archetype_tier(arch_id: String) -> int:
	_ensure_cache()
	var p := int(_cached_arch_points.get(arch_id, 0))
	if p >= BalanceConfig.RESONANCE_TIER_2:
		return 4
	if p >= BalanceConfig.RESONANCE_TIER_1:
		return 2
	return 0


func get_active_fusions() -> Array[String]:
	_ensure_cache()
	return _cached_fusions


func _compute_active_fusions(pts: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for f in DataCatalog.DUO_FUSIONS:
		var req: Array = f["req"]
		if int(pts.get(String(req[0]), 0)) >= BalanceConfig.FUSION_REQ_POINTS and int(pts.get(String(req[1]), 0)) >= BalanceConfig.FUSION_REQ_POINTS:
			out.append(String(f["id"]))
	return out


func has_fusion(fid: String) -> bool:
	_ensure_cache()
	return fid in _cached_fusions


func get_active_synergies() -> Array[String]:
	_ensure_cache()
	return _cached_synergies


func _compute_active_synergies() -> Array[String]:
	var active: Array[String] = []
	for syn in DataCatalog.SYNERGIES:
		var req: Array = syn["req_buddies"]
		var min_b: int = int(syn["min_buddies"])
		if min_b > 0:
			if buddies.size() >= min_b:
				active.append(String(syn["id"]))
		elif req.size() > 0:
			var ok := true
			for bid in req:
				if not buddies.has(bid):
					ok = false
					break
			if ok:
				active.append(String(syn["id"]))
	return active


func has_synergy(syn_id: String) -> bool:
	_ensure_cache()
	return syn_id in _cached_synergies


func get_stats() -> Dictionary:
	_ensure_cache()
	return _cached_stats


func banish_choice(choice_id: String) -> bool:
	if draft_banishes <= 0 or choice_id == "" or choice_id.begins_with("supply_box_"):
		return false
	if banished_ids.has(choice_id):
		return false
	draft_banishes -= 1
	banished_ids[choice_id] = true
	return true


func is_banished(choice_id: String) -> bool:
	return banished_ids.has(choice_id)


func roll_card_rarity(is_chest: bool = false) -> int:
	var r := randf()
	var lv_bonus := clampf(float(level - 1) * 0.035, 0.0, 0.30) + float(endless_loops) * 0.08
	var p4 := (0.14 if is_chest else 0.04) + lv_bonus * 0.35
	var p3 := (0.34 if is_chest else 0.16) + lv_bonus * 0.65
	var p2 := (0.38 if is_chest else 0.36) + lv_bonus * 0.25
	if r < p4:
		return 4
	if r < p4 + p3:
		return 3
	if r < p4 + p3 + p2:
		return 2
	return 1


static func scale_mods_by_rarity(raw_mods: Dictionary, mult: float) -> Dictionary:
	var out: Dictionary = {}
	for k in raw_mods.keys():
		var v := float(raw_mods[k])
		# Only scale beneficial (positive) stats; skill_cd_mult is beneficial when negative!
		var is_beneficial := (v < 0.0) if (k == "skill_cd_mult") else (v > 0.0)
		out[k] = v * mult if is_beneficial else v
	return out


static func format_mods_summary(mods: Dictionary) -> String:
	var labels := {
		"damage": [I18n.t("伤害", "DMG"), true],
		"attack_speed": [I18n.t("攻速", "ASPD"), true],
		"crit_chance": [I18n.t("暴击", "Crit"), true],
		"max_hp": [I18n.t("生命", "Max HP"), false],
		"armor": [I18n.t("护甲", "Armor"), false],
		"move_speed": [I18n.t("移速", "SPD"), false],
		"pickup_range": [I18n.t("拾取", "Pickup"), false],
		"area_mult": [I18n.t("范围", "Area"), true],
		"buddy_haste": [I18n.t("小队攻频", "Squad"), true],
		"rage_gain": [I18n.t("怒气", "Rage"), true],
		"hp_regen": [I18n.t("回血/s", "Regen/s"), false],
		"skill_cd_mult": [I18n.t("主动冷却", "Skill CD"), true],
		"prop_damage": [I18n.t("机关威力", "Prop DMG"), true],
		"silence_bonus": [I18n.t("静音收益", "Silence"), true],
		"xp_mult": [I18n.t("经验", "XP"), true],
		"coin_mult": [I18n.t("静音币", "Coins"), true],
		"db_resist": [I18n.t("噪音抗性", "dB Res"), true],
		"boss_dmg_mult": [I18n.t("精英/Boss伤", "Boss DMG"), true],
		"instant_heal": [I18n.t("立刻回血", "Heal"), false],
		"instant_rage": [I18n.t("立刻怒气", "Rage"), false],
	}
	var parts: Array[String] = []
	for k in mods.keys():
		if not labels.has(k):
			continue
		var info: Array = labels[k]
		var name_s: String = String(info[0])
		var is_pct: bool = bool(info[1])
		var v := float(mods[k])
		if absf(v) < 0.001:
			continue
		var sign_s := "+" if v > 0.0 else ""
		if is_pct:
			parts.append("%s %s%d%%" % [name_s, sign_s, int(round(v * 100.0))])
		elif absf(v - round(v)) < 0.05:
			parts.append("%s %s%d" % [name_s, sign_s, int(round(v))])
		else:
			parts.append("%s %s%.1f" % [name_s, sign_s, v])
	return " · ".join(parts)


func get_stat_saturation_note(mods: Dictionary) -> String:
	var st := get_stats()
	var notes: Array[String] = []
	if mods.has("crit_chance") and float(mods["crit_chance"]) > 0.0 and float(st["crit_chance"]) >= BalanceConfig.MAX_CRIT_CHANCE - 0.001:
		notes.append(I18n.t("🎯 暴击溢出自动转暴伤×2!", "🎯 Crit overflow converts 1:2 to Crit DMG!"))
	if mods.has("damage") and float(mods["damage"]) > 0.0 and float(st["damage"]) >= BalanceConfig.MAX_DAMAGE_MULT + float(endless_loops) * 0.35:
		notes.append(I18n.t("⚡ 伤害已入软上限(40%增益)", "⚡ DMG in soft-cap (40% efficiency)"))
	if mods.has("attack_speed") and float(mods["attack_speed"]) > 0.0 and float(st["attack_speed"]) >= BalanceConfig.MAX_ATTACK_SPEED + float(endless_loops) * 0.15:
		notes.append(I18n.t("⚡ 攻速已入软上限(35%增益)", "⚡ ASPD in soft-cap (35% efficiency)"))
	return "  ".join(notes)


func _compute_stats(active_syns: Array[String]) -> Dictionary:
	var base: Dictionary = DataCatalog.ANIMALS[animal_id]["base_stats"]
	var stats := {
		"max_hp": float(base.get("max_hp", 115.0)),
		"move_speed": float(base.get("move_speed", 285.0)),
		"damage": float(base.get("damage", 1.0)),
		"attack_speed": float(base.get("attack_speed", 1.0)),
		"crit_chance": float(base.get("crit_chance", 0.12)),
		"crit_dmg_bonus": 0.0,
		"armor": float(base.get("armor", 2.0)),
		"pickup_range": float(base.get("pickup_range", 145.0)),
		"skill_cd_mult": float(base.get("skill_cd_mult", 0.9)),
		"rage_gain": float(base.get("rage_gain", 1.1)),
		"hp_regen": 0.4,
		"area_mult": 1.0,
		"buddy_haste": 1.0,
		"prop_damage": 1.0,
		"silence_bonus": 1.0,
		"xp_mult": 0.0,
		"coin_mult": 0.0,
		"db_resist": 0.0,
		"bonus_rerolls": 0.0,
		"sakura_aura": 0.0,
		"boss_dmg_mult": 1.0,
	}

	# Apply Hero Alternate Loadout stat modifiers!
	var lmods: Dictionary = get_loadout_data().get("mods", {})
	for lk in lmods.keys():
		if stats.has(lk):
			stats[lk] = float(stats[lk]) + float(lmods[lk])

	# Apply permanent Sunny Meadow Workshop + Hero Bond + Equipped Accessory bonuses!
	if SaveManager != null:
		var meta := SaveManager.get_meta_bonuses(animal_id)
		for mk in meta.keys():
			if stats.has(mk):
				stats[mk] = float(stats[mk]) + float(meta[mk])

	# Apply repeatable Sunny Meadow Run Boon bonuses for this run!
	for bk in active_boon_mods.keys():
		if stats.has(bk):
			stats[bk] = float(stats[bk]) + float(active_boon_mods[bk])

	# Apply mid-run upgrade cards
	for k in upgrade_mods.keys():
		if stats.has(k):
			stats[k] = float(stats[k]) + float(upgrade_mods[k])

	# Synergies now deliver visible active-play combo mechanics rather than passive stat bloat!
	if "zen_spa" in active_syns:
		stats["hp_regen"] = float(stats["hp_regen"]) + 1.0

	# Soft-cap curves + Endless overclock headroom + Crit Overflow -> Bonus Crit Damage (1:2)!
	var loops_f := float(endless_loops)
	var dmg_soft := BalanceConfig.MAX_DAMAGE_MULT + loops_f * 0.35
	var dmg_hard := BalanceConfig.HARD_MAX_DAMAGE_MULT + loops_f * 0.80
	var aspd_soft := BalanceConfig.MAX_ATTACK_SPEED + loops_f * 0.15
	var aspd_hard := BalanceConfig.HARD_MAX_ATTACK_SPEED + loops_f * 0.25

	var raw_crit := maxf(0.0, float(stats["crit_chance"]))
	if raw_crit > BalanceConfig.MAX_CRIT_CHANCE:
		stats["crit_dmg_bonus"] = (raw_crit - BalanceConfig.MAX_CRIT_CHANCE) * BalanceConfig.CRIT_OVERFLOW_TO_DMG_RATIO
		stats["crit_chance"] = BalanceConfig.MAX_CRIT_CHANCE
	else:
		stats["crit_chance"] = raw_crit

	stats["max_hp"] = clampf(stats["max_hp"], 60.0, 380.0 + loops_f * 40.0)
	stats["move_speed"] = clampf(stats["move_speed"], 200.0, 465.0)
	stats["damage"] = BalanceConfig.apply_soft_cap(maxf(0.6, float(stats["damage"])), dmg_soft, dmg_hard, 0.40)
	stats["attack_speed"] = BalanceConfig.apply_soft_cap(maxf(0.6, float(stats["attack_speed"])), aspd_soft, aspd_hard, 0.35)
	stats["pickup_range"] = BalanceConfig.apply_soft_cap(maxf(80.0, float(stats["pickup_range"])), BalanceConfig.MAX_PICKUP_RANGE, BalanceConfig.HARD_MAX_PICKUP_RANGE, 0.35)
	stats["skill_cd_mult"] = clampf(stats["skill_cd_mult"], 0.44, 1.3)
	stats["area_mult"] = BalanceConfig.apply_soft_cap(maxf(0.85, float(stats["area_mult"])), BalanceConfig.MAX_AREA_MULT, BalanceConfig.HARD_MAX_AREA_MULT, 0.35)
	stats["buddy_haste"] = BalanceConfig.apply_soft_cap(maxf(0.8, float(stats["buddy_haste"])), BalanceConfig.MAX_BUDDY_HASTE, BalanceConfig.HARD_MAX_BUDDY_HASTE, 0.35)
	stats["armor"] = maxf(0.0, float(stats["armor"]))
	stats["hp_regen"] = maxf(0.0, float(stats["hp_regen"]))
	stats["db_resist"] = clampf(float(stats["db_resist"]), -0.5, 0.5)
	stats["boss_dmg_mult"] = clampf(float(stats["boss_dmg_mult"]), 1.0, 2.25)
	return stats


func _get_buddy_synergy_note(bid: String) -> Dictionary:
	var note := ""
	var activates := false
	for syn in DataCatalog.SYNERGIES:
		var req: Array = syn["req_buddies"]
		if bid in req:
			note = I18n.t("%s 羁绊：%s", "%s Synergy: %s") % [syn["icon"], I18n.tx(syn["name"])]
			if not buddies.has(bid):
				var others_ready := true
				for ob in req:
					if ob != bid and not buddies.has(ob):
						others_ready = false
						break
				if others_ready:
					activates = true
					note = I18n.t("🎉 立刻激活 %s %s!!", "🎉 Activates %s %s!!") % [syn["icon"], I18n.tx(syn["name"])]
			break
	if not activates and not buddies.has(bid) and buddies.size() == BalanceConfig.MAX_SQUAD_BUDDIES - 1:
		activates = true
		note = I18n.t("🎉 满编激活 🔥 暴走合体冲锋!!", "🎉 Activates 🔥 Full-Squad Stampede!!")
	return {"note": note, "activates": activates}


func roll_draft_choices(is_chest: bool = false) -> Array:
	var choices: Array = []

	# Tactical 3-Buddy Cap: offer upgrades/awakenings for recruited buddies + occasional swap candidate when full!
	var squad_full := buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES
	var upgrade_buddies: Array = []
	var swap_buddies: Array = []
	for bid in DataCatalog.BUDDY_IDS:
		if banished_ids.has(bid):
			continue
		var lv := int(buddies.get(bid, 0))
		if squad_full and lv == 0:
			swap_buddies.append(bid)
		elif lv < MAX_BUDDY_LEVEL:
			upgrade_buddies.append(bid)
	upgrade_buddies.shuffle()
	swap_buddies.shuffle()

	# Clear pacing: Chest = 2 Buddies; Level-Up = 1 Buddy on Lv.2 / squad<2 / even levels, 0 Buddies (3 BD cards) on odd levels >= 3!
	var target_buddies := 2 if is_chest else (1 if (level <= 2 or buddies.size() < 2 or (level % 2 == 0)) else 0)
	var buddy_picks: Array = []
	for bid in upgrade_buddies:
		if buddy_picks.size() >= target_buddies:
			break
		buddy_picks.append({"id": bid, "swap": false})
	if squad_full and target_buddies >= 1 and swap_buddies.size() > 0:
		var want_swap := buddy_picks.is_empty() or (buddy_picks.size() < target_buddies) or ((is_chest or randf() < 0.35) and buddy_picks.size() >= 1)
		if want_swap:
			if buddy_picks.size() >= target_buddies:
				buddy_picks[buddy_picks.size() - 1] = {"id": swap_buddies[0], "swap": true}
			else:
				buddy_picks.append({"id": swap_buddies[0], "swap": true})

	var cur_pts := get_archetype_points()
	for bp in buddy_picks:
		var bid := String(bp["id"])
		var is_swap := bool(bp["swap"])
		var bdata: Dictionary = DataCatalog.BUDDIES[bid]
		var cur_lv := int(buddies.get(bid, 0))
		var next_lv := cur_lv + 1
		var is_awaken := (not is_swap) and (next_lv == MAX_BUDDY_LEVEL)
		var syn_info := _get_buddy_synergy_note(bid)
		var b_arch := String(DataCatalog.BUDDY_ARCHETYPE.get(bid, ""))
		var arch_tag := ""
		if b_arch != "" and DataCatalog.BD_ARCHETYPES.has(b_arch):
			var bad: Dictionary = DataCatalog.BD_ARCHETYPES[b_arch]
			arch_tag = " · %s%s" % [bad["icon"], I18n.tx(bad["short"])]
		var badge := ""
		var desc_txt: String = I18n.tx(String(bdata["desc"]))
		var syn_note: String = String(syn_info["note"])
		var rar_val := 2 if cur_lv > 0 else 1
		var rar_badge := I18n.t("🐾 小队", "🐾 Squad") if cur_lv == 0 else I18n.t("⬆️ 升阶", "⬆️ Rank Up")
		if is_swap:
			badge = I18n.t("🔄 满编替换入队 (3/3)%s", "🔄 Squad Swap (3/3)%s") % arch_tag
			rar_badge = I18n.t("🔄 换阵", "🔄 Swap")
			rar_val = 2
			syn_note = I18n.t("🔄 选定后可替换任意 1 位现有小伙伴（继承旧等级-1，最低Lv.1）", "🔄 Replaces 1 existing buddy (inherits old level -1, min Lv.1)")
			if String(syn_info["note"]) != "":
				syn_note = String(syn_info["note"]) + "\n" + syn_note
		elif cur_lv == 0:
			badge = I18n.t("🌟 招募(%d/%d)%s", "🌟 Recruit(%d/%d)%s") % [buddies.size() + 1, BalanceConfig.MAX_SQUAD_BUDDIES, arch_tag]
		elif is_awaken:
			badge = I18n.t("👑 ★终极觉醒 Lv.5!!", "👑 ★Awakened Lv.5!!")
			rar_badge = I18n.t("👑 觉醒", "👑 Awaken")
			rar_val = 4
			desc_txt = I18n.tx(String(bdata["awaken_desc"]))
		else:
			badge = I18n.t("⬆️ 升阶 Lv.%d→Lv.%d%s", "⬆️ Lv.%d→Lv.%d%s") % [cur_lv, next_lv, arch_tag]
			desc_txt = I18n.t("伤害提升、范围扩大、联动更紧密！\n", "Higher DMG, wider area & faster synergy!\n") + desc_txt
		choices.append({
			"kind": "buddy",
			"id": bid,
			"requires_swap": is_swap,
			"can_banish": (cur_lv == 0) and not is_swap,
			"rarity": rar_val,
			"rarity_badge": rar_badge,
			"badge": badge,
			"icon": bdata["icon"],
			"title": I18n.tx(bdata["name"]),
			"stat_line": "",
			"desc": desc_txt,
			"synergy_note": syn_note,
			"activates_synergy": bool(syn_info["activates"]),
			"color": Color("#FFB703") if (is_awaken or bool(syn_info["activates"])) else bdata["accent"],
			"card_bg": Color("#FFFBF0") if (is_awaken or bool(syn_info["activates"])) else Color("#FFFDF8"),
		})

	# Finite-Rank Archetype BD Cards ONLY (Curse Relics moved to dedicated Street Shrines & Black-Market Shop Slot A!)
	var weighted_pool: Array = []
	for up in DataCatalog.HERO_UPGRADES:
		var a_id := String(up.get("archetype", "volt"))
		if a_id == "curse":
			continue
		var uid_s := String(up["id"])
		if banished_ids.has(uid_s):
			continue
		var rk := int(upgrade_ranks.get(uid_s, 0))
		var max_rk := int(up.get("max_rank", BalanceConfig.MAX_UPGRADE_RANK))
		if rk < max_rk:
			var w := 2 if int(cur_pts.get(a_id, 0)) >= 1 else 1
			for _copy in range(w):
				weighted_pool.append(up)
	weighted_pool.shuffle()
	var picked_ids: Dictionary = {}
	for up in weighted_pool:
		if choices.size() >= 3:
			break
		var uid := String(up["id"])
		if picked_ids.has(uid):
			continue
		picked_ids[uid] = true
		var rk := int(upgrade_ranks.get(uid, 0))
		var arch_id := String(up.get("archetype", "volt"))
		var rarity := roll_card_rarity(is_chest)
		var rdata: Dictionary = DataCatalog.CARD_RARITIES.get(rarity, DataCatalog.CARD_RARITIES[1])
		var scaled_mods := scale_mods_by_rarity(up["mods"], float(rdata["mult"]))
		var ad: Dictionary = DataCatalog.BD_ARCHETYPES[arch_id]
		var cur_p := int(cur_pts.get(arch_id, 0))
		var nxt_p := cur_p + 1
		var bd_note := I18n.t("%s %s流 (%d→%d)", "%s %s (%d→%d)") % [ad["icon"], I18n.tx(ad["short"]), cur_p, nxt_p]
		var hl := false
		if nxt_p == BalanceConfig.RESONANCE_TIER_1:
			bd_note = I18n.t("✨ 立刻激活 %s 2件套：%s!", "✨ Activates %s 2pc: %s!") % [ad["icon"], I18n.tx(ad["tier2_name"])]
			hl = true
		elif nxt_p == BalanceConfig.RESONANCE_TIER_2:
			bd_note = I18n.t("🌟 立刻觉醒 %s 4件套：%s!!", "🌟 Awakens %s 4pc: %s!!") % [ad["icon"], I18n.tx(ad["tier4_name"])]
			hl = true
		# Check if reaching 2 points also unlocks a Cross-Archetype Duo Fusion!
		if nxt_p == BalanceConfig.FUSION_REQ_POINTS:
			for f in DataCatalog.DUO_FUSIONS:
				var req: Array = f["req"]
				var other_a := String(req[1]) if String(req[0]) == arch_id else (String(req[0]) if String(req[1]) == arch_id else "")
				if other_a != "" and int(cur_pts.get(other_a, 0)) >= BalanceConfig.FUSION_REQ_POINTS:
					bd_note = I18n.t("💫 解锁双核融合：%s %s!!", "💫 Unlocks Fusion: %s %s!!") % [f["icon"], I18n.tx(f["name"])]
					hl = true
					break
		var sat_note := get_stat_saturation_note(scaled_mods)
		if sat_note != "":
			bd_note = bd_note + "\n" + sat_note
		choices.append({
			"kind": "upgrade",
			"id": up["id"],
			"archetype": arch_id,
			"can_banish": true,
			"rarity": rarity,
			"rarity_badge": I18n.tx(String(rdata["badge"])),
			"badge": I18n.t("%s · %s %s流 Lv.%d→%d", "%s · %s %s Lv.%d→%d") % [I18n.tx(rdata["badge"]), ad["icon"], I18n.tx(ad["short"]), rk, rk + 1],
			"icon": up["icon"],
			"title": I18n.tx(up["title"]),
			"stat_line": format_mods_summary(scaled_mods),
			"desc": I18n.tx(up["desc"]),
			"synergy_note": bd_note,
			"activates_synergy": hl,
			"mods": scaled_mods,
			"color": Color("#FFB703") if hl else (rdata["color"] if rarity >= 3 else up["color"]),
			"card_bg": Color("#FFFBF0") if hl else rdata["bg"],
		})

	# Late-game Endless fallback if every buddy & upgrade is completely maxed!
	while choices.size() < 3:
		choices.append({
			"kind": "upgrade",
			"id": "supply_box_%d" % choices.size(),
			"can_banish": false,
			"rarity": 2,
			"rarity_badge": I18n.t("🍱 补给", "🍱 Ration"),
			"badge": I18n.t("🍱 战地补给包", "🍱 Field Supply"),
			"icon": "🍱",
			"title": I18n.t("能量便当补给", "Power Bento Box"),
			"stat_line": I18n.t("立刻回血 +60 · 立刻怒气 +40 · 伤害 +6%", "Heal +60 · Rage +40 · DMG +6%"),
			"desc": I18n.t("所有构筑已满级！立刻恢复 60 生命、补充 40% 暴走怒气并永久提升 +6% 伤害！", "All upgrades maxed! Instantly heal 60 HP, gain +40% Rage, and +6% DMG permanently!"),
			"synergy_note": "",
			"activates_synergy": false,
			"mods": {"instant_heal": 60.0, "instant_rage": 40.0, "damage": 0.06},
			"color": Color("#7ED9B8"),
			"card_bg": Color("#F1FCF5"),
		})

	return choices
