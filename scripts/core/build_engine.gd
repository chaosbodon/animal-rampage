class_name BuildEngine
extends RefCounted

# ==============================================================================
# DATA-DRIVEN REUSABLE BD BUILD EVENT & LINKAGE ENGINE
# Guarantees:
# - Every proc obeys an internal cooldown (ICD) -> zero frame spikes in dense swarms!
# - Every proc attack passes is_proc = true -> zero infinite proc-triggers-proc loops!
# - All 4 Archetypes (Volt/Blast/Zen/Rush), 2/4-Piece Resonances & 4 Duo Fusions
#   execute through clean event hooks decoupled from BattleArena combat logic.
# ==============================================================================

var _icds: Dictionary = {} # key -> float seconds remaining
var _volt_detonations: int = 0
var _zen_4pc_timer: float = 5.5
var _delayed_bombs: Array = [] # {pos, timer, max_time, dmg, radius, recipe, color}
var _announced_resonances: Dictionary = {} # "volt_2" / "volt_4" -> true
var _announced_fusions: Dictionary = {}    # "volt_blast" -> true
var _enemy_buf_stack: Array = []
var _enemy_buf_depth: int = 0
var _prop_buf_stack: Array = []
var _prop_buf_depth: int = 0


func _acquire_enemy_buf() -> Array[NoiseEnemy]:
	if _enemy_buf_depth >= _enemy_buf_stack.size():
		var nb: Array[NoiseEnemy] = []
		_enemy_buf_stack.append(nb)
	var buf: Array[NoiseEnemy] = _enemy_buf_stack[_enemy_buf_depth]
	_enemy_buf_depth += 1
	return buf


func _release_enemy_buf() -> void:
	_enemy_buf_depth = maxi(0, _enemy_buf_depth - 1)


func _acquire_prop_buf() -> Array[ArenaProp]:
	if _prop_buf_depth >= _prop_buf_stack.size():
		var pb: Array[ArenaProp] = []
		_prop_buf_stack.append(pb)
	var buf: Array[ArenaProp] = _prop_buf_stack[_prop_buf_depth]
	_prop_buf_depth += 1
	return buf


func _release_prop_buf() -> void:
	_prop_buf_depth = maxi(0, _prop_buf_depth - 1)


func reset() -> void:
	_icds.clear()
	_volt_detonations = 0
	_zen_4pc_timer = 5.5
	_delayed_bombs.clear()
	_announced_resonances.clear()
	_announced_fusions.clear()
	_enemy_buf_depth = 0
	_prop_buf_depth = 0


func _ready_icd(key: String, cd_sec: float) -> bool:
	if float(_icds.get(key, 0.0)) > 0.0:
		return false
	_icds[key] = cd_sec
	return true


func check_and_announce_milestones(arena: Node) -> void:
	var pts := GameState.get_archetype_points()
	for arch_id in DataCatalog.ARCHETYPE_ORDER:
		var p: int = int(pts.get(arch_id, 0))
		var ad: Dictionary = DataCatalog.BD_ARCHETYPES[arch_id]
		if p >= BalanceConfig.RESONANCE_TIER_2:
			var k4 := "%s_4" % arch_id
			if not _announced_resonances.has(k4):
				_announced_resonances[k4] = true
				_announced_resonances["%s_2" % arch_id] = true
				AudioSynth.play("achievement", -4.0)
				arena.vfx.play_combo_fx(_arch_demo_recipe(arch_id), arena.player.position, arena.player.last_move_dir, 1.05)
				arena.vfx.spawn_text(arena.player.position + Vector2(0, -90), I18n.t("🌟 4件套流派觉醒：%s %s!!", "🌟 4pc Awakening: %s %s!!") % [ad["icon"], I18n.tx(ad["tier4_name"])], ad["color"], 21, 2.0, true)
		elif p >= BalanceConfig.RESONANCE_TIER_1:
			var k2 := "%s_2" % arch_id
			if not _announced_resonances.has(k2):
				_announced_resonances[k2] = true
				AudioSynth.play("merge", -5.0)
				arena.vfx.spawn_ring(arena.player.position, 22.0, 200.0, ad["color"], 8.0, 0.45, true)
				arena.vfx.spawn_text(arena.player.position + Vector2(0, -84), I18n.t("✨ 2件套流派共振：%s %s！", "✨ 2pc Resonance: %s %s!") % [ad["icon"], I18n.tx(ad["tier2_name"])], ad["color"], 19, 1.7, true)

	for fid in GameState.get_active_fusions():
		if not _announced_fusions.has(fid):
			_announced_fusions[fid] = true
			for f in DataCatalog.DUO_FUSIONS:
				if String(f["id"]) == fid:
					AudioSynth.play("ult", -4.0, 1.15)
					arena.add_shake(10.0)
					arena.vfx.play_combo_fx("fusion_" + fid, arena.player.position, arena.player.last_move_dir, 1.15)
					arena.vfx.spawn_text(arena.player.position + Vector2(0, -104), I18n.t("💫 跨流派融合技解锁：%s %s!!", "💫 Duo Fusion Unlocked: %s %s!!") % [f["icon"], I18n.tx(f["name"])], f["color"], 22, 2.3, true)
					break


func _arch_demo_recipe(arch_id: String) -> String:
	match arch_id:
		"volt": return "volt_pillar"
		"blast": return "blast_detonate"
		"zen": return "zen_bloom"
		_: return "rush_slash"


func step(delta: float, arena: Node) -> void:
	for k in _icds.keys():
		var nv := float(_icds[k]) - delta
		if nv <= 0.0:
			_icds.erase(k)
		else:
			_icds[k] = nv

	# Zen 4-Piece Keystone: Every 6s blooms a 3D Absolute Silence Domain deleting projectiles & healing!
	if GameState.get_archetype_tier("zen") >= 4:
		_zen_4pc_timer -= delta
		if _zen_4pc_timer <= 0.0:
			_zen_4pc_timer = 6.0
			_trigger_zen_4pc_domain(arena, arena.player.position)

	# Step delayed explosive bombs (from Blast 4pc & Blast+Rush Duo Fusion!)
	var bi := _delayed_bombs.size() - 1
	while bi >= 0:
		var bm: Dictionary = _delayed_bombs[bi]
		bm["timer"] = float(bm["timer"]) - delta
		if float(bm["timer"]) <= 0.0:
			_delayed_bombs.remove_at(bi)
			_detonate_delayed_bomb(arena, bm)
		bi -= 1


func draw_overlays(canvas: CanvasItem) -> void:
	for bm in _delayed_bombs:
		var pos: Vector2 = bm["pos"]
		var r: float = float(bm["radius"])
		var col: Color = bm["color"]
		var prog := clampf(1.0 - float(bm["timer"]) / maxf(0.01, float(bm["max_time"])), 0.0, 1.0)
		canvas.draw_set_transform(pos, 0.0, Vector2(1.0, 0.66))
		canvas.draw_circle(Vector2.ZERO, r * prog, Color(col.r, col.g, col.b, 0.24))
		canvas.draw_arc(Vector2.ZERO, r, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.85), 3.0)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		CartoonRenderer.draw_outlined_circle(canvas, pos + Vector2(0, -6.0), 10.0 + prog * 4.0, col, 2.2)


# ==============================================================================
# COMBAT EVENT HOOKS (STRICT is_proc GUARD -> ZERO INFINITE RECURSION!)
# ==============================================================================

func on_enemy_hit(arena: Node, e: NoiseEnemy, dmg: float, is_crit: bool, is_finisher: bool, is_proc: bool, source_tag: String = "") -> void:
	if is_proc or e == null or not is_instance_valid(e):
		return
	var stats := GameState.get_stats()
	var dmg_mult := float(stats["damage"])
	var area_mult := float(stats["area_mult"])

	# --- 1) ⚡ VOLT: Apply Shock & Check 3-Stack Detonation (scales cleanly Lv.1..Lv.3!) ---
	var volt_claw := GameState.get_upgrade_rank("bd_volt_claw")
	var volt_chain := GameState.get_upgrade_rank("bd_volt_chain")
	var volt_tier := GameState.get_archetype_tier("volt")
	if (volt_claw > 0 or volt_tier >= 2 or source_tag == "volt" or (volt_chain > 0 and is_finisher)) and (is_crit or is_finisher or source_tag == "volt"):
		var add_s := 2 if ((is_finisher and volt_claw >= 2) or (is_crit and volt_claw >= 3)) else 1
		var stacks := e.apply_status("shock", add_s, 4.5)
		if stacks >= BalanceConfig.MAX_SHOCK_STACKS and (volt_chain > 0 or volt_tier >= 2):
			if _ready_icd("volt_det", 0.45):
				e.clear_status("shock")
				if _detonate_volt_shock(arena, e, dmg_mult, area_mult, volt_chain, volt_tier):
					return # Duo Fusion consumed statuses cleanly; don't immediately re-stamp on same hit!

	# --- 2) 💥 BLAST: Apply Bomb Mark & Check Early Detonation (Lv.1 = 3 hits, 2pc = 2 hits; Lv.2+ crits also mark!) ---
	var blast_sticker := GameState.get_upgrade_rank("bd_blast_sticker")
	var blast_chain := GameState.get_upgrade_rank("bd_blast_chain")
	var blast_tier := GameState.get_archetype_tier("blast")
	if (blast_sticker > 0 or blast_chain > 0 or blast_tier >= 2 or source_tag == "blast"):
		if e.has_status("mark"):
			var hits := e.increment_mark_hit()
			var req_hits := 2 if blast_tier >= 2 else 3
			var early_cd := 0.55 if blast_tier >= 2 else 0.72
			if (blast_tier >= 2 or blast_sticker > 0) and hits >= req_hits and _ready_icd("blast_early", early_cd):
				e.clear_status("mark")
				_detonate_blast_mark(arena, e, dmg_mult, area_mult, blast_tier)
		elif is_finisher or (is_crit and blast_sticker >= 2) or source_tag in ["skill", "blast", "vehicle"]:
			e.apply_status("mark", 1, 5.5)

	# --- 3) 🌸 ZEN: Apply Soothe Status (Zen Breeze 35%/55%/80% + Lotus 18%/26%/34%!) ---
	var zen_breeze := GameState.get_upgrade_rank("bd_zen_breeze")
	var zen_lotus := GameState.get_upgrade_rank("bd_zen_lotus")
	var zen_tier := GameState.get_archetype_tier("zen")
	var breeze_chance := (0.35 if zen_breeze <= 1 else (0.55 if zen_breeze == 2 else 0.80)) if zen_breeze > 0 else 0.0
	var lotus_chance := (0.18 + float(zen_lotus - 1) * 0.08) if zen_lotus > 0 else 0.0
	var soothe_chance := maxf(breeze_chance, lotus_chance)
	if zen_breeze > 0 or zen_lotus > 0 or zen_tier >= 2 or source_tag == "zen":
		var trigger_soothe := ((is_finisher or is_crit) if zen_breeze > 0 else false) or source_tag == "zen" or (is_finisher and zen_tier >= 2)
		if trigger_soothe or randf() < soothe_chance:
			e.apply_status("soothe", 1, 4.8)
			if zen_breeze > 0 and _ready_icd("zen_calm_tick", 0.9):
				arena.lower_city_db(0.5 + float(zen_breeze - 1) * 0.35)

	# --- 4) 🔥 RUSH: High-Momentum Crit launches 3D Neon Shadow Slash! ---
	var rush_blade := GameState.get_upgrade_rank("bd_rush_blade")
	if rush_blade > 0 and is_crit and arena.player.momentum >= 0.72 and _ready_icd("rush_blade", 0.55):
		var raw_dir: Vector2 = e.position - arena.player.position
		var sdir: Vector2 = raw_dir.normalized() if raw_dir.length() > 0.1 else arena.player.last_move_dir
		var sdmg := (22.0 + float(rush_blade) * 8.0) * dmg_mult
		var sr := 155.0 * area_mult
		AudioSynth.play("crit", -9.0, 1.32)
		arena.vfx.play_combo_fx("rush_slash", e.position, sdir, 0.92)
		var r_hits := _acquire_enemy_buf()
		arena.spatial_grid.query_radius(e.position, sr, r_hits)
		for other in r_hits:
			if not other.dead:
				arena._damage_enemy(other, sdmg, sdir, 180.0, true, 0.15, 0.0, false, true)
		_release_enemy_buf()

	# --- 5) DUO FUSION 💥🔥 (Blast + Rush): High-Momentum Crit drops a Delayed Trail Bomb! ---
	if GameState.has_fusion("blast_rush") and is_crit and arena.player.momentum >= 0.75 and _ready_icd("fusion_br_crit", 1.80):
		_spawn_delayed_bomb(e.position, 0.55, 48.0 * dmg_mult, 135.0 * area_mult, "fusion_blast_rush", Color("#FF7A6B"))


func on_enemy_killed(arena: Node, e: NoiseEnemy, is_proc: bool) -> void:
	if e == null or not is_instance_valid(e):
		return
	var stats := GameState.get_stats()
	var dmg_mult := float(stats["damage"])
	var area_mult := float(stats["area_mult"])

	# 💥 Blast Chain / Sticker Mark Detonation on Death!
	var has_blast_death := (GameState.get_upgrade_rank("bd_blast_chain") > 0 or GameState.get_archetype_tier("blast") >= 2)
	if e.has_status("mark") and (has_blast_death or GameState.get_upgrade_rank("bd_blast_sticker") > 0):
		var death_cd := 0.25 if has_blast_death else 0.55
		if (has_blast_death and not is_proc) or _ready_icd("blast_death", death_cd):
			e.clear_status("mark")
			_detonate_blast_mark(arena, e, dmg_mult, area_mult, GameState.get_archetype_tier("blast"))

	# 🌸 Zen Soothe Death Rewards (2pc dB drop + Lotus Bloom heal wave!)
	if e.has_status("soothe"):
		if GameState.get_archetype_tier("zen") >= 2:
			arena.lower_city_db(2.5)
			arena.player.heal(2.5, arena)
		var lotus_rk := GameState.get_upgrade_rank("bd_zen_lotus")
		if lotus_rk > 0 and _ready_icd("zen_lotus", 1.25):
			arena.player.heal(5.0 + float(lotus_rk) * 3.0, arena)
			arena.lower_city_db(6.0)
			arena.vfx.spawn_vfx_sprite("sakura", e.position, 210.0, 0.50, randf() * TAU, 2.0, Color.WHITE, 0.42, 1.15)
			arena.vfx.spawn_ring(e.position, 16.0, 155.0 * area_mult, Color("#7ED9B8"), 5.5, 0.38, true)
			var ldmg := (22.0 + float(lotus_rk) * 8.0) * dmg_mult
			var l_hits := _acquire_enemy_buf()
			arena.spatial_grid.query_radius(e.position, 155.0 * area_mult, l_hits)
			for other in l_hits:
				if not other.dead:
					arena._damage_enemy(other, ldmg, (other.position - e.position).normalized(), 200.0, false, 0.3, 1.5, false, true)
			_release_enemy_buf()


func on_player_active_skill(arena: Node, pos: Vector2, dir: Vector2) -> void:
	var stats := GameState.get_stats()
	var dmg_mult := float(stats["damage"])
	var area_mult := float(stats["area_mult"])
	var rush_tier := GameState.get_archetype_tier("rush")
	var rush_dash := GameState.get_upgrade_rank("bd_rush_dash")

	# Rush Dash Afterimage Blast OR Rush 2pc / 4pc Cross-Slash!
	if rush_dash > 0 or rush_tier >= 2:
		var is_4pc := rush_tier >= 4
		var r_pos := pos + dir * 110.0
		var r_rad := (215.0 if is_4pc else 160.0) * area_mult
		var r_dmg := (58.0 if is_4pc else 36.0) * dmg_mult * (1.0 + float(rush_dash) * 0.16)
		AudioSynth.play("crit", -5.0, 1.15)
		arena.vfx.play_combo_fx("rush_slash", r_pos, dir, 1.35 if is_4pc else 1.0)
		if is_4pc:
			arena.vfx.schedule_fx(0.08, func():
				arena.vfx.play_combo_fx("rush_slash", r_pos + dir * 65.0, dir.rotated(0.4), 1.25)
			)
		var s_hits := _acquire_enemy_buf()
		arena.spatial_grid.query_radius(r_pos, r_rad, s_hits)
		for e in s_hits:
			if not e.dead:
				arena._damage_enemy(e, r_dmg, dir, 260.0, true, 0.35, 0.0, false, true)
		_release_enemy_buf()

	# DUO FUSION 💥🔥 (Blast + Rush): Leave 3 Delayed Trail Bombs!
	if GameState.has_fusion("blast_rush") and _ready_icd("fusion_br_skill", 2.4):
		arena.vfx.spawn_text(pos + Vector2(0, -82), I18n.t("💥🔥 融合技：疾风连环轰!!", "💥🔥 Fusion: Gale Bomb Trail!!"), Color("#FF7A6B"), 19, 1.2, true)
		for k in range(3):
			var bp := pos + dir * (45.0 + float(k) * 78.0)
			_spawn_delayed_bomb(bp, 0.42 + float(k) * 0.22, 48.0 * dmg_mult, 145.0 * area_mult, "fusion_blast_rush", Color("#FF7A6B"))

	# DUO FUSION 🌸🔥 (Zen + Rush): Blossoming Cross-Slash + Heal + Calm!
	if GameState.has_fusion("zen_rush") and _ready_icd("fusion_zr_skill", 2.8):
		var zpos := pos + dir * 95.0
		var zrad := 240.0 * area_mult
		var zdmg := 56.0 * dmg_mult
		AudioSynth.play("silence_bonus", -4.0, 1.15)
		arena.add_shake(8.0)
		arena.vfx.play_combo_fx("fusion_zen_rush", zpos, dir, 1.08)
		arena.vfx.spawn_text(pos + Vector2(0, -96), I18n.t("🌸🔥 融合技：花舞十字绝影!!", "🌸🔥 Fusion: Petal Cross Slash!!"), Color("#FF8FAB"), 20, 1.3, true)
		arena.player.heal(12.0, arena)
		arena.lower_city_db(14.0)
		var zr_hits := _acquire_enemy_buf()
		arena.spatial_grid.query_radius(zpos, zrad, zr_hits)
		for e in zr_hits:
			if not e.dead:
				e.apply_status("soothe", 1, 4.5)
				arena._damage_enemy(e, zdmg, (e.position - zpos).normalized(), 320.0, true, 0.65, 1.6, false, true)
		_release_enemy_buf()

	# DUO FUSION ⚡🔥 (Volt + Rush): High-Velocity Thunder Shadow Flash + CD Refund!
	if GameState.has_fusion("volt_rush") and _ready_icd("fusion_vr", 2.2):
		_trigger_fusion_volt_rush(arena, pos, dir, dmg_mult, area_mult)


func on_silence_triggered(arena: Node, pos: Vector2) -> void:
	var calm_rk := GameState.get_upgrade_rank("bd_zen_calm")
	if calm_rk > 0:
		var sh := 16.0 + float(calm_rk) * 8.0 # Exact 24 / 32 / 40 by rank!
		arena.player.shield = minf(60.0, arena.player.shield + sh)
		arena.vfx.spawn_text(pos + Vector2(0, -108), I18n.t("🎐 禅意护盾 +%d!", "🎐 Zen Shield +%d!") % int(sh), Color("#64C987"), 16, 1.1, true)


# ==============================================================================
# INTERNAL REACTION & DUO FUSION IMPLEMENTATIONS
# ==============================================================================

func _detonate_volt_shock(arena: Node, center_e: NoiseEnemy, dmg_mult: float, area_mult: float, chain_rk: int, volt_tier: int) -> bool:
	var pos := center_e.position
	_volt_detonations += 1

	# Bidirectional DUO FUSION ⚡💥 (Volt + Blast): works regardless of whether Mark or Shock applied first!
	if center_e.has_status("mark") and GameState.has_fusion("volt_blast") and _ready_icd("fusion_vb", 2.0):
		center_e.clear_status("mark")
		_trigger_fusion_volt_blast(arena, pos, dmg_mult, area_mult)
		return true

	# Check DUO FUSION ⚡🌸 (Volt + Zen): Thunder-Sakura Silence Dome!
	if center_e.has_status("soothe") and GameState.has_fusion("volt_zen") and _ready_icd("fusion_vz", 2.2):
		center_e.clear_status("soothe")
		_trigger_fusion_volt_zen(arena, pos, dmg_mult, area_mult)
		return true

	# Check DUO FUSION ⚡🔥 (Volt + Rush): High-Momentum Shock Detonation launches Thunder Shadow Flash!
	if GameState.has_fusion("volt_rush") and arena.player.momentum >= 0.70 and _ready_icd("fusion_vr", 2.2):
		var raw_fdir: Vector2 = pos - arena.player.position
		var fdir: Vector2 = raw_fdir.normalized() if raw_fdir.length_squared() > 0.01 else arena.player.last_move_dir
		_trigger_fusion_volt_rush(arena, pos, fdir, dmg_mult, area_mult)
		return true

	# Check Volt 4-Piece Keystone: Every 3rd shock detonation summons a 3D Sky Thunder Pillar!
	var arc_rk := GameState.get_upgrade_rank("bd_volt_arc")
	var is_pillar := (volt_tier >= 4 and (_volt_detonations % 3 == 0))
	var base_d := (50.0 if is_pillar else (24.0 + float(chain_rk) * 7.0)) * (1.35 if volt_tier >= 2 else 1.0) * dmg_mult
	var rad := (210.0 if is_pillar else 165.0) * area_mult * (1.0 + float(arc_rk) * 0.18)
	AudioSynth.play("boss_boom" if is_pillar else "crit", -6.0, 1.35 if is_pillar else 1.25)
	if is_pillar:
		arena.add_shake(8.5)
		arena.add_hitstop(0.025)
		arena.vfx.play_combo_fx("volt_pillar", pos, Vector2.RIGHT, 1.05)
		arena.vfx.spawn_text(pos + Vector2(0, -78), I18n.t("⚡ 雷暴觉醒：天降雷狱!!", "⚡ Volt Awaken: Sky Thunder!!"), Color("#5CAEFF"), 19, 1.15, true)
	else:
		arena.vfx.play_combo_fx("volt_detonate", pos, Vector2.RIGHT, 0.92)

	var rage_bonus := (3.0 if GameState.get_upgrade_rank("bd_volt_overload") > 0 else 0.0) + float(arc_rk) * 2.5
	if rage_bonus > 0.0:
		arena.player.add_rage(rage_bonus, 1.0, "combo")

	var vis: Dictionary = {}
	var pts: Array = [pos]
	var cur := pos
	var jumps := 6 if is_pillar else 4
	for _j in range(jumps):
		var nxt: NoiseEnemy = arena.find_nearest_enemy(cur, rad + 90.0, vis)
		if nxt == null:
			break
		vis[nxt.get_instance_id()] = true
		pts.append(nxt.position)
		arena._damage_enemy(nxt, base_d, (nxt.position - cur).normalized(), 160.0, is_pillar, 0.55 if is_pillar else 0.30, 0.8, false, true)
		cur = nxt.position
	if pts.size() >= 2:
		arena.vfx.spawn_lightning_chain(pts, Color("#5CAEFF") if not is_pillar else Color("#FFD166"))
	return false


func _detonate_blast_mark(arena: Node, center_e: NoiseEnemy, dmg_mult: float, area_mult: float, blast_tier: int) -> void:
	var pos := center_e.position

	# Check DUO FUSION ⚡💥 (Volt + Blast): Electromagnetic Plasma Pillar!
	if center_e.has_status("shock") and GameState.has_fusion("volt_blast") and _ready_icd("fusion_vb", 2.0):
		center_e.clear_status("shock")
		_trigger_fusion_volt_blast(arena, pos, dmg_mult, area_mult)
		return

	# Check DUO FUSION 💥🌸 (Blast + Zen): Lotus Shockwave Cannon!
	if center_e.has_status("soothe") and GameState.has_fusion("blast_zen") and _ready_icd("fusion_bz", 2.1):
		center_e.clear_status("soothe")
		_trigger_fusion_blast_zen(arena, pos, dmg_mult, area_mult)
		return

	var demo_rk := GameState.get_upgrade_rank("bd_blast_demo")
	var chain_rk := GameState.get_upgrade_rank("bd_blast_chain")
	var sticker_rk := GameState.get_upgrade_rank("bd_blast_sticker")
	var isolated_sticker := (blast_tier < 2 and chain_rk == 0 and demo_rk == 0)
	var rad := (135.0 if isolated_sticker else (160.0 + float(demo_rk) * 14.0)) * area_mult
	var bdmg := ((22.0 + float(sticker_rk) * 6.0) if isolated_sticker else (32.0 + float(chain_rk + demo_rk) * 7.0) * (1.0 + float(sticker_rk) * 0.12)) * dmg_mult
	AudioSynth.play("boss_boom", -6.0, 1.25)
	arena.add_shake(6.5)
	arena.vfx.play_combo_fx("blast_detonate", pos, Vector2.RIGHT, 1.0)

	var boss_mult := 1.0 + float(demo_rk) * 0.22
	var b_hits := _acquire_enemy_buf()
	arena.spatial_grid.query_radius(pos, rad, b_hits)
	for other in b_hits:
		if not other.dead:
			var d := bdmg * (boss_mult if (other.is_boss or other.is_elite) else 1.0)
			arena._damage_enemy(other, d, (other.position - pos).normalized(), 320.0, true, 0.45, 0.0, false, true)
	_release_enemy_buf()
	# Blast damage hits Noise Towers & breakable props too!
	var b_props := _acquire_prop_buf()
	arena.prop_grid.query_props_radius(pos, rad, b_props, true)
	for pr in b_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["box", "hydrant", "noise_tower"]:
			arena._hit_prop(pr, bdmg * boss_mult * (1.35 if blast_tier >= 4 else 1.0), (pr.position - pos).normalized())
	_release_prop_buf()

	# Blast 4-Piece Keystone: Ejects 2 mini homing cluster bombs!
	if blast_tier >= 4 and _ready_icd("blast_4pc", 1.35):
		for k in range(2):
			var off := Vector2(randf_range(-115, 115), randf_range(-95, 95))
			_spawn_delayed_bomb(pos + off, 0.48 + float(k) * 0.16, bdmg * 0.68, 125.0 * area_mult, "blast_detonate", Color("#FFB703"))


func _trigger_fusion_volt_blast(arena: Node, pos: Vector2, dmg_mult: float, area_mult: float) -> void:
	var rad := 265.0 * area_mult
	var fdmg := 78.0 * dmg_mult
	AudioSynth.play("fusion_boom", -3.0, 1.05)
	arena.add_shake(12.0)
	arena.add_hitstop(0.035)
	arena.vfx.play_combo_fx("fusion_volt_blast", pos, Vector2.RIGHT, 1.1)
	arena.vfx.spawn_text(pos + Vector2(0, -86), I18n.t("⚡💥 融合技：磁暴破城炮!!", "⚡💥 Fusion: Mag-Storm Cannon!!"), Color("#FFB703"), 21, 1.35, true)
	var pts: Array = [pos]
	var vb_hits := _acquire_enemy_buf()
	arena.spatial_grid.query_radius(pos, rad, vb_hits)
	for e in vb_hits:
		if not e.dead:
			var mult := 1.35 if (e.is_boss or e.is_elite) else 1.0
			arena._damage_enemy(e, fdmg * mult, (e.position - pos).normalized(), 420.0, true, 0.95, 0.0, false, true)
			if pts.size() < 7:
				pts.append(e.position)
	_release_enemy_buf()
	if pts.size() >= 2:
		arena.vfx.spawn_lightning_chain(pts, Color("#FFD166"))
	var vb_props := _acquire_prop_buf()
	arena.prop_grid.query_props_radius(pos, rad, vb_props, true)
	for pr in vb_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["box", "hydrant", "noise_tower"]:
			arena._hit_prop(pr, fdmg * 1.45, (pr.position - pos).normalized())
	_release_prop_buf()


func _trigger_fusion_volt_zen(arena: Node, pos: Vector2, dmg_mult: float, area_mult: float) -> void:
	var rad := 280.0 * area_mult
	var fdmg := 62.0 * dmg_mult
	AudioSynth.play("onsen", -3.0, 1.2)
	arena.add_shake(9.0)
	arena.vfx.play_combo_fx("fusion_volt_zen", pos, Vector2.RIGHT, 1.08)
	arena.vfx.spawn_text(pos + Vector2(0, -86), I18n.t("⚡🌸 融合技：雷樱静音穹顶!!", "⚡🌸 Fusion: Thunder-Sakura Dome!!"), Color("#7CC6FE"), 21, 1.35, true)
	arena.lower_city_db(20.0)
	arena.player.heal(10.0, arena)
	# Vaporize enemy projectiles inside the dome (deferred-safe via dead flag)!
	arena.clear_enemy_projectiles_in_radius(pos, rad, Color("#7CC6FE"), true, false)
	var vz_hits := _acquire_enemy_buf()
	arena.spatial_grid.query_radius(pos, rad, vz_hits)
	for e in vz_hits:
		if not e.dead:
			arena._damage_enemy(e, fdmg, (e.position - pos).normalized(), 340.0, true, 1.15, 2.0, false, true)
	_release_enemy_buf()


func _trigger_fusion_volt_rush(arena: Node, pos: Vector2, dir: Vector2, dmg_mult: float, area_mult: float) -> void:
	var rad := 220.0 * area_mult
	var fdmg := 58.0 * dmg_mult
	AudioSynth.play("fusion_boom", -4.0, 1.24)
	arena.add_shake(8.5)
	arena.vfx.play_combo_fx("fusion_volt_rush", pos, dir, 1.05)
	arena.vfx.spawn_text(pos + Vector2(0, -88), I18n.t("⚡🔥 融合技：极速雷影连闪!!", "⚡🔥 Fusion: Volt Phantom Blitz!!"), Color("#7CC6FE"), 20, 1.3, true)
	# Refund active skill cooldown to supercharge fast Rush tempo!
	if arena.player != null:
		arena.player.skill_cooldown = maxf(0.0, arena.player.skill_cooldown - 0.65)
	var vis: Dictionary = {}
	var pts: Array = [pos]
	var cur := pos
	for _i in range(3):
		var nxt: NoiseEnemy = arena.find_nearest_enemy(cur, rad + 120.0, vis)
		if nxt == null:
			break
		vis[nxt.get_instance_id()] = true
		pts.append(nxt.position)
		var sdir := (nxt.position - cur).normalized() if nxt.position.distance_squared_to(cur) > 1.0 else dir
		arena.vfx.play_combo_fx("rush_slash", nxt.position, sdir, 0.90)
		arena._damage_enemy(nxt, fdmg, sdir, 260.0, true, 0.55, 0.0, false, true)
		# Splash AoE around each shadow-strike target!
		var vr_hits := _acquire_enemy_buf()
		arena.spatial_grid.query_radius(nxt.position, 105.0 * area_mult, vr_hits)
		for other in vr_hits:
			if not other.dead and other != nxt:
				arena._damage_enemy(other, fdmg * 0.55, (other.position - nxt.position).normalized(), 180.0, true, 0.25, 0.0, false, true)
		_release_enemy_buf()
		cur = nxt.position
	if pts.size() >= 2:
		arena.vfx.spawn_lightning_chain(pts, Color("#7CC6FE"))


func _trigger_fusion_blast_zen(arena: Node, pos: Vector2, dmg_mult: float, area_mult: float) -> void:
	var rad := 265.0 * area_mult
	var fdmg := 70.0 * dmg_mult
	AudioSynth.play("fusion_boom", -3.0, 0.96)
	arena.add_shake(11.0)
	arena.add_hitstop(0.032)
	arena.vfx.play_combo_fx("fusion_blast_zen", pos, Vector2.RIGHT, 1.08)
	arena.vfx.spawn_text(pos + Vector2(0, -88), I18n.t("💥🌸 融合技：莲华震荡破城!!", "💥🌸 Fusion: Lotus Siege Quake!!"), Color("#FFA552"), 21, 1.35, true)
	arena.lower_city_db(18.0)
	arena.player.heal(10.0, arena)
	# Vaporize nearby enemy projectiles (deferred-safe via dead flag)!
	arena.clear_enemy_projectiles_in_radius(pos, rad, Color("#FFB5C8"), true, false)
	var bz_hits := _acquire_enemy_buf()
	arena.spatial_grid.query_radius(pos, rad, bz_hits)
	for e in bz_hits:
		if not e.dead:
			var mult := 1.35 if (e.is_boss or e.is_elite) else 1.0
			e.apply_status("soothe", 1, 4.0)
			arena._damage_enemy(e, fdmg * mult, (e.position - pos).normalized(), 420.0, true, 0.90, 1.8, false, true)
	_release_enemy_buf()
	var vb_props := _acquire_prop_buf()
	arena.prop_grid.query_props_radius(pos, rad, vb_props, true)
	for pr in vb_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["box", "hydrant", "noise_tower"]:
			arena._hit_prop(pr, fdmg * 1.45, (pr.position - pos).normalized())
	_release_prop_buf()


func _trigger_zen_4pc_domain(arena: Node, pos: Vector2) -> void:
	var stats := GameState.get_stats()
	var rad := 235.0 * float(stats["area_mult"])
	var dmg := 44.0 * float(stats["damage"])
	AudioSynth.play("silence_bonus", -5.0, 1.15)
	arena.vfx.play_combo_fx("zen_bloom", pos, Vector2.RIGHT, 1.0)
	arena.vfx.spawn_text(pos + Vector2(0, -78), I18n.t("🌸 静音觉醒：绝对静音域!", "🌸 Zen Awaken: Absolute Silence!"), Color("#64C987"), 19, 1.2, true)
	arena.lower_city_db(15.0)
	arena.player.heal(8.0, arena)
	arena.clear_enemy_projectiles_in_radius(pos, rad, Color("#7ED9B8"), false, false)
	var z4_hits := _acquire_enemy_buf()
	arena.spatial_grid.query_radius(pos, rad, z4_hits)
	for e in z4_hits:
		if not e.dead:
			e.apply_status("soothe", 1, 4.5)
			arena._damage_enemy(e, dmg, (e.position - pos).normalized(), 320.0, false, 0.55, 1.8, false, true)
	_release_enemy_buf()


func spawn_custom_bomb(pos: Vector2, delay: float, dmg: float, radius: float, recipe: String, col: Color, drop_fish: bool = false, status_tag: String = "", bucket: String = "fusions") -> void:
	if _delayed_bombs.size() >= 14:
		if bucket == "hero":
			var evict_idx := -1
			for i in range(_delayed_bombs.size()):
				if String((_delayed_bombs[i] as Dictionary).get("bucket", "fusions")) != "hero":
					evict_idx = i
					break
			if evict_idx >= 0:
				_delayed_bombs.remove_at(evict_idx)
			else:
				return
		else:
			return
	_delayed_bombs.append({
		"pos": pos,
		"timer": delay,
		"max_time": delay,
		"dmg": dmg,
		"radius": radius,
		"recipe": recipe,
		"color": col,
		"drop_fish": drop_fish,
		"status_tag": status_tag,
		"bucket": bucket,
	})


func _spawn_delayed_bomb(pos: Vector2, delay: float, dmg: float, radius: float, recipe: String, col: Color) -> void:
	spawn_custom_bomb(pos, delay, dmg, radius, recipe, col, false, "", "fusions")


func _detonate_delayed_bomb(arena: Node, bm: Dictionary) -> void:
	var pos: Vector2 = bm["pos"]
	var rad: float = float(bm["radius"])
	var dmg: float = float(bm["dmg"])
	var status_tag := String(bm.get("status_tag", ""))
	var is_hero_bomb := String(bm.get("bucket", "fusions")) == "hero"
	var hit_tag := status_tag if status_tag != "" else ("blast" if is_hero_bomb else "")
	AudioSynth.play("boss_boom", -6.0, 1.28)
	arena.add_shake(6.5)
	arena.vfx.play_combo_fx(String(bm["recipe"]), pos, Vector2.RIGHT, 0.95)
	var db_hits := _acquire_enemy_buf()
	arena.spatial_grid.query_radius(pos, rad, db_hits)
	for e in db_hits:
		if not e.dead:
			if status_tag != "":
				e.apply_status(status_tag, 1, 5.0)
			arena._damage_enemy(e, dmg, (e.position - pos).normalized(), 300.0, true, 0.45, 0.0, false, not is_hero_bomb, false, hit_tag)
	_release_enemy_buf()
	var db_props := _acquire_prop_buf()
	arena.prop_grid.query_props_radius(pos, rad, db_props, true)
	for pr in db_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["box", "hydrant", "noise_tower"]:
			arena._hit_prop(pr, dmg * 1.15, (pr.position - pos).normalized())
	_release_prop_buf()
	if bool(bm.get("drop_fish", false)) and arena.has_method("_spawn_pickup"):
		arena._spawn_pickup("fish", pos, 0, 8.0, 14.0)
