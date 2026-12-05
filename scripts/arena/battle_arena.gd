class_name BattleArena
extends Node2D

signal run_finished(victory: bool)
signal return_to_title_requested
signal change_animal_requested
signal retry_requested

const _EMPTY_EXCLUDE := {}
const MAX_PROJ_POOL := 180
const MAX_ENEMY_POOL := 140
const MAX_PICKUP_POOL := 70
const MAX_PROP_POOL := 32

var player: PlayerAnimal = null
var vfx: VFXLayer = null
var camera: Camera2D = null
var _cam_lookahead: Vector2 = Vector2.ZERO
var build_engine: BuildEngine = BuildEngine.new()
var spatial_grid: SpatialGrid = SpatialGrid.new()
var prop_grid: SpatialGrid = SpatialGrid.new()
var swarm_director: SwarmDirector = SwarmDirector.new()
var _query_buf: Array[NoiseEnemy] = []
var _prop_query_buf: Array[ArenaProp] = []
var _enemy_buf_stack: Array = []
var _enemy_buf_depth: int = 0
var _prop_buf_stack: Array = []
var _prop_buf_depth: int = 0
var _world_ground: WorldGround = null
var _batch_renderer: ArenaBatchRenderer = ArenaBatchRenderer.new()
var _batch_ground: Node2D = null
var _batch_world: Node2D = null
var _current_spatial_biome: int = 0

var _entities_root: Node2D = null
var _buddies: Array[StampedeBuddy] = []
var _enemies: Array[NoiseEnemy] = []
var _projectiles: Array[Projectile] = []
var _props: Array[ArenaProp] = []
var _pickups: Array[PickupItem] = []

var _active_towers: Array[ArenaProp] = []
var _special_props: Array[ArenaProp] = []
var _active_onsen_ref: ArenaProp = null
var _tower_cache_version: int = 0

var _proj_pool: Array[Projectile] = []
var _enemy_pool: Array[NoiseEnemy] = []
var _pickup_pool: Array[PickupItem] = []
var _prop_pool: Array[ArenaProp] = []

var _run_ended: bool = false
var _paused: bool = false
var _draft_open: bool = false
var _draft_is_chest: bool = false
var _draft_is_evo: bool = false
var _shrine_draft_active: bool = false
var _shop_open: bool = false
var _shrine_open: bool = false
var _draft_grace_timer: float = 0.0
var _boss_ref: NoiseEnemy = null
var _mid_boss_ref: NoiseEnemy = null
var _active_shop_van: ArenaProp = null
var _opened_shop_van_id: int = 0
var _active_shrine: ArenaProp = null
var _nearby_interact_prop: ArenaProp = null
var _boss_spawned: bool = false
var _pre_final_boss_pending: bool = false
var _pre_final_boss_van: ArenaProp = null
var _pre_final_boss_timer: float = 0.0
var _extraction_active: bool = false
var _extraction_gate_ref: ArenaProp = null
var _extraction_beacon_tick: float = 0.0
var _victory_celebrate_timer: float = 0.0

# World Populator & Hazards
var _prop_populate_timer: float = 0.5
var _tower_check_timer: float = 1.0
var _escape_heading: float = 0.0 # Outward direction toward the Sunny Meadow!
var _announced_synergies: Dictionary = {}
var _zen_sanctuary_timer: float = 7.5
var _afk_strike_cd: float = 0.0
var _afk_hazards: Array = [] # {pos, timer, max_time, radius}
var _enemy_hazards: Array = [] # Arena-owned enemy ground telegraphs {pos, timer, max_time, radius, dmg, label, color}
var _shield_hint_cd: float = 0.0
var _biome_hazard_timer: float = 16.0

# City Decibel System (30 dB .. 120 dB) & Fever!
var city_db: float = 55.0
var _cached_target_db: float = 55.0
var _db_scan_timer: float = 0.0
var _crit_vfx_cd: float = 0.0
var _silence_reward_cd: float = 9.0
var _hitstop_timer: float = 0.0
var _shake_amp: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _cam_kick: Vector2 = Vector2.ZERO
var _hit_spark_cd: float = 0.0
var _frame_kills: int = 0
var combo_count: int = 0
var _combo_timer: float = 0.0

# Ambient motes relative to player view
var _motes: Array = []

# Modular HUD & Modals
var _hud_layer: CanvasLayer = null
var hud: BattleHUD = null
var _pause_modal: PauseModal = null
var _settings_modal: SettingsModal = null
var _draft_modal: DraftModal = null
var _shop_modal: StreetShopModal = null
var _shrine_modal: StreetShrineModal = null


func _ready() -> void:
	_run_ended = false
	_paused = false
	AudioSynth.set_paused(false)
	_boss_spawned = false
	_boss_ref = null
	_mid_boss_ref = null
	_active_shop_van = null
	_opened_shop_van_id = 0
	_active_shrine = null
	_nearby_interact_prop = null
	_shrine_open = false
	_shrine_draft_active = false
	_pre_final_boss_pending = false
	_pre_final_boss_van = null
	_pre_final_boss_timer = 0.0
	_extraction_active = false
	_extraction_gate_ref = null
	_extraction_beacon_tick = 0.0
	city_db = 62.0
	_silence_reward_cd = 9.0
	combo_count = 0
	_combo_timer = 0.0

	for i in range(28):
		_motes.append({
			"offset": Vector2(randf_range(-740, 740), randf_range(-440, 440)),
			"vel": Vector2(randf_range(16.0, 34.0), randf_range(-14.0, 14.0)),
			"r": randf_range(3.0, 6.2),
			"phase": randf() * TAU,
		})

	GameAtlas.ensure_built()
	_entities_root = Node2D.new()
	_entities_root.z_index = 4
	add_child(_entities_root)

	_batch_ground = Node2D.new()
	_batch_ground.z_index = -10
	_batch_ground.draw.connect(_on_draw_batch_ground)
	add_child(_batch_ground)

	_batch_world = Node2D.new()
	_batch_world.z_index = 2
	_batch_world.draw.connect(_on_draw_batch_world)
	_apply_hit_flash_shader(_batch_world)
	add_child(_batch_world)

	player = PlayerAnimal.new()
	player.setup_for_run(Vector2(128.0, 128.0)) # Center of Downtown Residential Intersection (0,0)!
	_escape_heading = randf_range(-0.65, 0.65)
	_current_spatial_biome = 0
	_entities_root.add_child(player)

	# Camera with ZERO boundaries + Crisp Deterministic Wide-Angle Follow (no async position_smoothing rubber-banding!)
	camera = Camera2D.new()
	camera.position = player.position
	camera.zoom = Vector2(BalanceConfig.CAM_ZOOM_DEFAULT, BalanceConfig.CAM_ZOOM_DEFAULT)
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	_cam_lookahead = Vector2.ZERO
	build_engine.reset()
	swarm_director.reset()
	spatial_grid.clear()
	prop_grid.clear()
	_active_towers.clear()
	_special_props.clear()
	_active_onsen_ref = null
	_tower_cache_version = 0

	# Modular Seamless 256x256 Chunk Ground (viewport-culled, silky 60 FPS, natural spatial biome transitions!)
	_world_ground = WorldGround.new()
	_world_ground.camera_ref = camera
	add_child(_world_ground)

	vfx = VFXLayer.new()
	vfx.z_index = 40
	add_child(vfx)

	_build_hud()
	_sync_buddies_from_state()
	_populate_initial_city()

	# Immediate lively opening pack so combat excitement starts within 1 second!
	swarm_director.spawn_pack_around_player(self, 16, false)

	var adata := GameState.get_animal_data()
	var quips: Array = adata["battle_quips"]
	spawn_quip(player.position + Vector2(0, -58), I18n.tx(String(quips[randi() % quips.size()])))

	AudioSynth.settings_changed.connect(_sync_audio_buttons)
	if SaveManager != null:
		SaveManager.achievement_unlocked.connect(_on_achievement_unlocked)


func _exit_tree() -> void:
	AudioSynth.set_paused(false)
	if AudioSynth.settings_changed.is_connected(_sync_audio_buttons):
		AudioSynth.settings_changed.disconnect(_sync_audio_buttons)
	if SaveManager != null and SaveManager.achievement_unlocked.is_connected(_on_achievement_unlocked):
		SaveManager.achievement_unlocked.disconnect(_on_achievement_unlocked)
	for p in _proj_pool:
		if is_instance_valid(p) and not p.is_inside_tree():
			p.free()
	for e in _enemy_pool:
		if is_instance_valid(e) and not e.is_inside_tree():
			e.free()
	for pk in _pickup_pool:
		if is_instance_valid(pk) and not pk.is_inside_tree():
			pk.free()
	for pr in _prop_pool:
		if is_instance_valid(pr) and not pr.is_inside_tree():
			pr.free()
	_proj_pool.clear()
	_enemy_pool.clear()
	_pickup_pool.clear()
	_prop_pool.clear()
	_enemies.clear()
	_projectiles.clear()
	_props.clear()
	_pickups.clear()
	_active_towers.clear()
	_special_props.clear()
	_active_onsen_ref = null
	_query_buf.clear()
	_prop_query_buf.clear()
	_enemy_buf_stack.clear()
	_enemy_buf_depth = 0
	_prop_buf_stack.clear()
	_prop_buf_depth = 0
	spatial_grid.clear()
	prop_grid.clear()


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


func _on_achievement_unlocked(ach_data: Dictionary) -> void:
	if hud != null:
		hud.queue_toast(ach_data)
	AudioSynth.play("achievement", -4.0)


func _unhandled_input(event: InputEvent) -> void:
	if _run_ended or _victory_celebrate_timer > 0.0:
		return
	var is_back_joy: bool = (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B)
	if _shop_open:
		if _shop_modal != null and _shop_modal.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if _shrine_open:
		if _shrine_modal != null and _shrine_modal.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if _draft_open and not _paused and (_shrine_draft_active or (_draft_modal != null and not _draft_modal._pending_swap_choice.is_empty())):
		if _draft_modal != null and _draft_modal.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	var is_esc: bool = (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and GameState.get_event_key(event) == KEY_ESCAPE)
	if event.is_action_pressed("pause_game") or is_esc or (_paused and is_back_joy):
		if _settings_modal != null and _settings_modal.visible:
			_settings_modal.close_modal()
			get_viewport().set_input_as_handled()
			return
		_toggle_pause()
		get_viewport().set_input_as_handled()
		return
	if _paused:
		if _settings_modal != null and _settings_modal.visible:
			if _settings_modal.handle_input(event):
				get_viewport().set_input_as_handled()
		elif _pause_modal != null and _pause_modal.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if _draft_open:
		if _draft_modal != null and _draft_modal.handle_input(event):
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("interact") and _try_interact_nearby():
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_aim"):
		_toggle_aim_mode()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("active_skill"):
		player.trigger_active_skill(self)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ultimate_skill"):
		player.trigger_ultimate(self)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and GameState.get_event_key(event) == KEY_M:
		if SaveManager != null:
			var next_mm := not bool(SaveManager.get_setting("show_minimap", true))
			SaveManager.set_setting("show_minimap", next_mm)
			AudioSynth.play("ui_click", -7.0, 1.15 if next_mm else 0.9)
			vfx.spawn_text(player.position + Vector2(0, -64), I18n.t("🗺️ 战术小地图：开启", "🗺️ Minimap: On") if next_mm else I18n.t("🗺️ 战术小地图：隐藏", "🗺️ Minimap: Hidden"), Color("#7CC6FE"), 16, 0.9, true)
		get_viewport().set_input_as_handled()


func is_standing_in_onsen() -> bool:
	if player == null:
		return false
	if _active_onsen_ref != null and is_instance_valid(_active_onsen_ref) and not _active_onsen_ref.destroyed:
		return _active_onsen_ref.position.distance_squared_to(player.position) <= _active_onsen_ref.radius * _active_onsen_ref.radius
	return false


func is_fever_active() -> bool:
	return combo_count >= 25


func is_db_alarm_active() -> bool:
	return city_db >= BalanceConfig.DB_FEVER_THRESHOLD


func is_run_ended() -> bool:
	return _run_ended


func is_boss_encounter_active() -> bool:
	if _boss_spawned:
		return true
	return _mid_boss_ref != null and is_instance_valid(_mid_boss_ref) and not _mid_boss_ref.dead


func is_swarm_suppressed() -> bool:
	return is_boss_encounter_active() or _pre_final_boss_pending or _extraction_active


func _process(raw_delta: float) -> void:
	if _paused:
		return
	var delta := minf(raw_delta, 0.05) # Clamp frame spikes so hero/camera/lerps never teleport or overshoot!
	# Tick achievement toast banner & modal quick-key anti-misclick guards
	if hud != null:
		hud.step_toast(delta)
	if _draft_open and _draft_modal != null:
		_draft_modal.step_guard(delta)
	if _shop_open and _shop_modal != null:
		_shop_modal.step_guard(delta)
	if _shrine_open and _shrine_modal != null:
		_shrine_modal.step_guard(delta)

	if _draft_open or _shop_open or _shrine_open or _run_ended:
		return

	if _crit_vfx_cd > 0.0:
		_crit_vfx_cd = maxf(0.0, _crit_vfx_cd - delta)
	if _hit_spark_cd > 0.0:
		_hit_spark_cd = maxf(0.0, _hit_spark_cd - delta)
	_frame_kills = 0

	# Boss Victory Celebration (brief dramatic slow-ring starburst before ResultScreen!)
	if _victory_celebrate_timer > 0.0:
		_victory_celebrate_timer -= delta
		vfx.step_vfx(delta)
		if _victory_celebrate_timer <= 0.0:
			_finish_run(true)
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta
		# Keep camera rigidly locked to hero during hitstop (only micro-shake!)
		_update_camera(delta, true)
		return

	GameState.elapsed_time += delta

	# Natural spatial biome awareness with 150px inward hysteresis preventing border banner oscillation!
	var new_b := BalanceConfig.get_biome_with_hysteresis(player.position, _current_spatial_biome)
	if new_b != _current_spatial_biome:
		_current_spatial_biome = new_b
		vfx.spawn_breeze_leaves(player.position, 16)
		vfx.spawn_text(player.position + Vector2(0, -72), I18n.t("🗺️ 进入：%s", "🗺️ Entering: %s") % BalanceConfig.get_biome_name(new_b), Color("#4FB894"), 20, 1.5, true)

	# Combo decay
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			combo_count = 0

	# Celebratory Sunny Meadow Extraction Gate beacon while running to the exit!
	if _extraction_active and _extraction_gate_ref != null and is_instance_valid(_extraction_gate_ref) and not _extraction_gate_ref.destroyed:
		_extraction_beacon_tick -= delta
		if _extraction_beacon_tick <= 0.0:
			_extraction_beacon_tick = 0.28
			vfx.spawn_breeze_leaves(_extraction_gate_ref.position, 6)
			vfx.spawn_ring(_extraction_gate_ref.position, 28.0, 118.0, Color("#64C987"), 5.5, 0.42, true)

	# Check boss victory! (Endless Mode loops; Normal/Hard spawns Sunny Meadow Extraction Gate!)
	if _boss_spawned and not _extraction_active and (not is_instance_valid(_boss_ref) or _boss_ref.dead):
		_afk_hazards.clear()
		_enemy_hazards.clear()
		if GameState.game_mode == "endless":
			GameState.endless_loops += 1
			GameState.invalidate_cache()
			if SaveManager != null:
				SaveManager.try_unlock_achievement("endless_loop")
			_boss_spawned = false
			_boss_ref = null
			_mid_boss_ref = null
			_pre_final_boss_pending = false
			_pre_final_boss_van = null
			_pre_final_boss_timer = 0.0
			AudioSynth.set_bgm_track("battle")
			GameState.escape_progress = 0.0
			player.heal(45.0, self)
			AudioSynth.play("victory", -4.0, 1.08)
			vfx.spawn_ring(player.position, 24.0, 340.0, Color("#C5A3FF"), 10.0, 0.72, true, true)
			vfx.spawn_breeze_leaves(player.position, 24)
			vfx.spawn_text(player.position + Vector2(0, -86), I18n.t("♾️ 无尽暴走 第 %d 轮开启!! 全员强化 + 觉醒宝箱!", "♾️ Endless Loop %d Begins!! Squad Buffed + Chest!") % (GameState.endless_loops + 1), Color("#C5A3FF"), 22, 2.2, true)
			_spawn_pickup("chest", player.position + Vector2(45, 0), 0, 18.0, 0.0)
			_spawn_pickup("magnet", player.position + Vector2(-45, 0), 0, 0.0, 0.0)
			_spawn_noise_tower_ahead()
		else:
			_spawn_extraction_gate_finale()

	if _pre_final_boss_pending and not _boss_spawned:
		if _pre_final_boss_van == null or not is_instance_valid(_pre_final_boss_van) or _pre_final_boss_van.position.distance_squared_to(player.position) > 902500.0:
			_pre_final_boss_timer = minf(_pre_final_boss_timer, 1.5)
		_pre_final_boss_timer -= delta
		if _pre_final_boss_timer <= 0.0:
			_pre_final_boss_pending = false
			if _pre_final_boss_van != null and is_instance_valid(_pre_final_boss_van):
				_pre_final_boss_van.uses_left = 0
			_pre_final_boss_van = null
			_spawn_final_boss()

	if _draft_grace_timer > 0.0:
		_draft_grace_timer = maxf(0.0, _draft_grace_timer - delta)

	# Check pending seamless mid-run drafts (Priority: Hero Evolution -> Chest -> Normal Level-Up!)
	if not player.is_raging_visual():
		if GameState.pending_evo_drafts > 0 and _draft_grace_timer <= 1.5:
			var evo_choices := GameState.roll_evolution_choices()
			GameState.pending_evo_drafts -= 1
			if evo_choices.size() > 0:
				_open_evo_draft_overlay(evo_choices)
				return
			GameState.pending_drafts += 1
		if GameState.pending_chest_drafts > 0 and _draft_grace_timer <= 1.5:
			GameState.pending_chest_drafts -= 1
			_open_draft_overlay(true)
			return
		if GameState.pending_drafts > 0 and _draft_grace_timer <= 0.0:
			GameState.pending_drafts -= 1
			_open_draft_overlay(false)
			return

	# Rebuild 128px Spatial Hash Grid ONCE per frame for O(1) neighbor, projectile & targeting lookups!
	spatial_grid.rebuild(_enemies)

	var fever_mult := 1.25 if is_fever_active() else 1.0
	player.step_player(delta, fever_mult, self)

	# Step Stampede Buddy Squad (responsive to active Kinetic Momentum: 0.35 AFK -> 1.0 active kiting!)
	var stats := GameState.get_stats()
	var mom_mult := lerpf(0.35, 1.0, player.momentum)
	for i in range(_buddies.size()):
		_buddies[i].slot_index = i
		_buddies[i].step_buddy(delta, player.position, player.last_move_dir, _buddies.size(), stats, fever_mult, mom_mult, self)

	# Active Synergy: Zen Lotus Sanctuary (Duck + Panda -> visible 3D Mandala deleting soundwaves & healing every 9s!)
	if GameState.has_synergy("zen_spa"):
		_zen_sanctuary_timer -= delta
		if _zen_sanctuary_timer <= 0.0:
			_zen_sanctuary_timer = 9.0
			_trigger_zen_sanctuary_synergy(player.position)

	# Anti-AFK City Warning Strikes: standing still >2.2s summons a dodgeable red-light blast right under your paws!
	if _afk_strike_cd > 0.0:
		_afk_strike_cd -= delta
	if _shield_hint_cd > 0.0:
		_shield_hint_cd -= delta
	if player.stationary_time >= BalanceConfig.AFK_WARN_SECONDS and _afk_strike_cd <= 0.0 and not _boss_spawned:
		_afk_strike_cd = 2.1
		_afk_hazards.append({"pos": player.position, "timer": 1.05, "max_time": 1.05, "radius": 84.0})
		vfx.spawn_text(player.position + Vector2(0, -68), I18n.t("🚨 禁停警告！快跑起来！", "🚨 No Parking! Keep Moving!"), Color("#FF5964"), 18, 1.0, true)
	var hi := _afk_hazards.size() - 1
	while hi >= 0:
		var hz: Dictionary = _afk_hazards[hi]
		hz["timer"] = float(hz["timer"]) - delta
		if float(hz["timer"]) <= 0.0:
			_afk_hazards.remove_at(hi)
			trigger_floor_hazard_boom(hz["pos"], float(hz["radius"]), 18.0 + _get_difficulty() * 4.0, I18n.t("🚫 违停重击!", "🚫 Tow Slam!"), Color("#FF5964"))
			if _run_ended:
				return
		hi -= 1

	# Arena-owned Enemy Floor Hazards (Traffic light / Boss sub-bass — never vanish or drift when enemy dies/recycles!)
	var ehi := _enemy_hazards.size() - 1
	while ehi >= 0:
		var ehz: Dictionary = _enemy_hazards[ehi]
		ehz["timer"] = float(ehz["timer"]) - delta
		if float(ehz["timer"]) <= 0.0:
			_enemy_hazards.remove_at(ehi)
			trigger_floor_hazard_boom(ehz["pos"], float(ehz["radius"]), float(ehz["dmg"]), String(ehz["label"]), ehz["color"])
			if _run_ended:
				return
		ehi -= 1

	# Update floating sunlight motes around wider viewport
	for m in _motes:
		var off: Vector2 = m["offset"] + m["vel"] * delta
		if off.x > 960.0: off.x = -960.0
		if off.y < -580.0: off.y = 580.0
		if off.y > 580.0: off.y = -580.0
		m["offset"] = off

	build_engine.step(delta, self)
	vfx.step_vfx(delta)
	_step_city_db(delta)
	swarm_director.step(delta, self)
	_step_open_city_populator(delta)
	_step_props(delta)
	if _run_ended: return
	if _shop_open or _shrine_open or _draft_open:
		_refresh_frame_visuals()
		return
	_step_enemies(delta)
	if _run_ended: return
	if _shop_open or _shrine_open or _draft_open:
		_refresh_frame_visuals()
		return
	_enforce_planter_enemy_separation()
	_step_projectiles(delta)
	if _run_ended: return
	if _shop_open or _shrine_open or _draft_open:
		_refresh_frame_visuals()
		return
	_step_pickups(delta)
	# Update camera AFTER all movement & planter collisions finalize player.position!
	_update_camera(delta, false)
	_refresh_frame_visuals()


func _refresh_frame_visuals() -> void:
	if hud != null:
		hud.update_hud()
	if _batch_ground != null:
		_batch_ground.queue_redraw()
	if _batch_world != null:
		_batch_world.queue_redraw()


func _update_camera(delta: float, hitstop_only: bool) -> void:
	if camera == null or player == null:
		return
	if not hitstop_only:
		var target_zoom_f := BalanceConfig.CAM_ZOOM_BOSS if _boss_spawned else (BalanceConfig.CAM_ZOOM_ULT if (player.is_raging_visual() or player.shiba_roll_timer > 0.0 or player.hamster_ball_timer > 0.0 or player.spring_air_timer > 0.0) else BalanceConfig.CAM_ZOOM_DEFAULT)
		var cur_z := lerpf(camera.zoom.x, target_zoom_f, 1.0 - exp(-5.5 * delta))
		camera.zoom = Vector2(cur_z, cur_z)
		var target_la := player.move_dir * BalanceConfig.CAM_LOOKAHEAD_PX
		_cam_lookahead = _cam_lookahead.lerp(target_la, 1.0 - exp(-9.5 * delta))
	if _shake_amp > 0.05:
		_shake_amp = lerpf(_shake_amp, 0.0, 1.0 - exp(-14.0 * delta))
		_shake_offset = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
	else:
		_shake_amp = 0.0
		_shake_offset = Vector2.ZERO
	if _cam_kick.length_squared() > 0.05:
		_cam_kick = _cam_kick.lerp(Vector2.ZERO, 1.0 - exp(-24.0 * delta))
	else:
		_cam_kick = Vector2.ZERO
	camera.position = player.position + _cam_kick + _cam_lookahead + _shake_offset


func _apply_hit_flash_shader(target: CanvasItem) -> void:
	# Pure blazing-white silhouette flash when QuadBatcher vertex COLOR.rgb > 1.0 (cached on GameAtlas for 0 leaks!)
	target.material = GameAtlas.get_hit_flash_material()


func add_cam_kick(kick_vec: Vector2) -> void:
	var scale := float(SaveManager.get_setting("shake_scale", 1.0)) if SaveManager != null else 1.0
	if scale <= 0.01:
		return
	_cam_kick = (_cam_kick + kick_vec * scale).limit_length(16.0 * scale)


func _sync_audio_buttons() -> void:
	if hud != null:
		hud.sync_audio_buttons()
	if _pause_modal != null:
		_pause_modal.sync_audio_buttons()


func _check_and_announce_synergies() -> void:
	var active := GameState.get_active_synergies()
	for sid in active:
		if not _announced_synergies.has(sid):
			_announced_synergies[sid] = true
			for syn in DataCatalog.SYNERGIES:
				if String(syn["id"]) == sid:
					AudioSynth.play("merge", -4.0)
					vfx.spawn_ring(player.position, 24.0, 210.0, syn["color"], 9.0, 0.52, true, true)
					vfx.spawn_text(player.position + Vector2(0, -78), I18n.t("✨ 羁绊激活：%s %s！", "✨ Synergy Active: %s %s!") % [syn["icon"], I18n.tx(syn["name"])], syn["color"], 21, 1.8, true)
					break
	if active.size() > 0 and SaveManager != null:
		SaveManager.try_unlock_achievement("synergy_on")


func _add_escape_progress(amount: float) -> void:
	if _boss_spawned:
		return
	GameState.escape_progress = minf(100.0, GameState.escape_progress + amount)
	if GameState.escape_progress >= 100.0 and not _boss_spawned and not _pre_final_boss_pending:
		_spawn_final_boss()


func _spawn_extraction_gate_finale() -> void:
	_extraction_active = true
	_extraction_beacon_tick = 0.0
	player.invuln_timer = 999.0
	AudioSynth.set_bgm_track("victory")
	clear_enemy_projectiles_in_radius(player.position, 9999.0, Color("#7ED9B8"), true, true)
	for e in _enemies:
		if is_instance_valid(e) and not e.dead:
			e.stun_timer = maxf(e.stun_timer, 10.0)
			e.confused = false
	var gate_dir := player.last_move_dir.normalized()
	if gate_dir.length_squared() < 0.01:
		gate_dir = Vector2.RIGHT
	var gate_pos := player.position + gate_dir * 350.0
	prop_grid.query_props_radius(gate_pos, 100.0, _prop_query_buf, false)
	for pr in _prop_query_buf:
		if not pr.destroyed and pr.prop_type == "planter" and pr.position.distance_squared_to(gate_pos) < 10000.0:
			pr.destroyed = true
	_extraction_gate_ref = _spawn_prop("extraction_gate", gate_pos)
	for ci in range(1, 6):
		var cp := player.position.lerp(gate_pos, float(ci) / 6.0)
		_spawn_pickup("coin", cp, 5, 0.0, 0.0)
	AudioSynth.play("victory", -4.0, 1.0)
	vfx.spawn_ring(player.position, 24.0, 320.0, Color("#FFD166"), 10.0, 0.75, true, true)
	vfx.spawn_ring(gate_pos, 24.0, 220.0, Color("#64C987"), 9.0, 0.65, true, true)
	vfx.spawn_breeze_leaves(player.position, 28)
	vfx.spawn_text(player.position + Vector2(0, -86), I18n.t("🌻 终极噪音消灭！冲入前方【阳光大草地传送门】迎接胜利!!", "🌻 Final Boss Silenced! Dash into the Sunny Meadow Portal to Win!!"), Color("#4FB894"), 22, 2.6, true)


func _sync_buddies_from_state() -> void:
	# Remove & free any buddies swapped out of GameState.buddies!
	var bi := _buddies.size() - 1
	while bi >= 0:
		var ob: StampedeBuddy = _buddies[bi]
		if not is_instance_valid(ob) or not GameState.buddies.has(ob.buddy_id):
			if is_instance_valid(ob):
				ob.queue_free()
			_buddies.remove_at(bi)
		bi -= 1
	# Prune stale synergies so swapping back re-triggers celebration cleanly
	var cur_syns := GameState.get_active_synergies()
	for sk in _announced_synergies.keys():
		if not (String(sk) in cur_syns):
			_announced_synergies.erase(sk)
	# Update existing buddies or spawn newly recruited ones!
	var existing: Dictionary = {}
	for b in _buddies:
		existing[b.buddy_id] = b
	for bid in GameState.buddies.keys():
		var lv := int(GameState.buddies[bid])
		if existing.has(bid):
			var b: StampedeBuddy = existing[bid]
			if lv > b.level:
				b.level = lv
				vfx.spawn_starburst(b.position, 54.0, Color("#FFD166"), 10, 0.35)
				vfx.spawn_text(b.position + Vector2(0, -34), I18n.t("★ 觉醒!!", "★ AWAKENED!!") if lv >= GameState.MAX_BUDDY_LEVEL else "Lv.%d!" % lv, Color("#FFB703"), 18, 1.0, true)
		else:
			var nb := StampedeBuddy.new()
			nb.setup(bid, lv, _buddies.size(), player.position + Vector2(randf_range(-50, 50), randf_range(-50, 50)))
			_entities_root.add_child(nb)
			_buddies.append(nb)
			vfx.spawn_pop_cloud(nb.position, Color("#FFD166"), 12)
	_rebuild_squad_dock()
	_check_and_announce_synergies()
	if SaveManager != null:
		if GameState.buddies.size() >= BalanceConfig.MAX_SQUAD_BUDDIES:
			SaveManager.try_unlock_achievement("full_squad")
		for bid in GameState.buddies.keys():
			if int(GameState.buddies[bid]) >= GameState.MAX_BUDDY_LEVEL:
				SaveManager.try_unlock_achievement("buddy_awaken")
				break


func add_hitstop(sec: float) -> void:
	_hitstop_timer = maxf(_hitstop_timer, clampf(sec, 0.0, 0.06))


func register_combo(pos: Vector2) -> void:
	combo_count += 1
	GameState.max_combo = maxi(GameState.max_combo, combo_count)
	_combo_timer = 3.4
	if hud != null and (combo_count == 3 or combo_count % 10 == 0):
		hud.punch_combo()
	if SaveManager != null:
		if combo_count == 50: SaveManager.try_unlock_achievement("combo_50")
		elif combo_count == 120: SaveManager.try_unlock_achievement("combo_120")
	if combo_count > 0 and combo_count % 20 == 0:
		AudioSynth.play("silence_bonus", -6.0, 1.15)
		vfx.spawn_starburst(pos, 52.0, Color("#FFD166"), 10, 0.3)
		vfx.spawn_text(player.position + Vector2(0, -68), I18n.t("🔥 %d 连击狂热!", "🔥 %d COMBO FEVER!") % combo_count, Color("#FFB703"), 20, 1.1, true)
		player.add_rage(6.0, 1.0, "combo")


func _step_city_db(delta: float) -> void:
	_db_scan_timer -= delta
	if _db_scan_timer <= 0.0:
		_db_scan_timer = 0.14
		var active_noise := 0.0
		var ppos := player.position
		for e in _enemies:
			if is_instance_valid(e) and not e.dead and e.position.distance_squared_to(ppos) < 577600.0:
				active_noise += e.noise_rate * (0.5 if e.has_status("soothe") else 1.0)
		for pr in _active_towers:
			if is_instance_valid(pr) and not pr.destroyed and pr.position.distance_squared_to(ppos) < 518400.0:
				active_noise += 6.5
		_cached_target_db = BalanceConfig.compute_target_db(active_noise)

	var target_db := _cached_target_db
	var resist := clampf(float(GameState.get_stats().get("db_resist", 0.0)), -0.5, 0.5)
	var rise_mult := 1.0 - resist
	var asc_drift := float(GameState.get_ascension_data().get("db_drift", 0.0))
	if asc_drift > 0.0:
		city_db = minf(BalanceConfig.DB_MAX, city_db + asc_drift * rise_mult * delta)
	if target_db > city_db:
		city_db = minf(BalanceConfig.DB_MAX, city_db + (target_db - city_db) * delta * 0.6 * rise_mult)
	else:
		city_db = maxf(BalanceConfig.DB_MIN, city_db - (city_db - target_db) * delta * 0.7)

	if _silence_reward_cd > 0.0:
		_silence_reward_cd -= delta

	if city_db >= BalanceConfig.DB_FEVER_THRESHOLD:
		player.add_rage(delta * BalanceConfig.RAGE_PER_SEC_HIGH_DB, 1.0, "db")
	elif city_db <= BalanceConfig.DB_QUIET_THRESHOLD:
		# Quiet Breakthrough: Low City dB <= 50 immediately overloads & shatters nearby Noise Tower Sonic Shields!
		var tower_count := _active_towers.size()
		for pi in range(tower_count):
			var pr := _active_towers[pi]
			if is_instance_valid(pr) and not pr.destroyed and pr.shield_active:
				if pr.position.distance_squared_to(player.position) <= BalanceConfig.TOWER_QUIET_BREAK_RANGE * BalanceConfig.TOWER_QUIET_BREAK_RANGE:
					break_tower_shield(pr, I18n.t("🍃 静音破防！基站护盾过载崩解!!", "🍃 Quiet Break! Tower Shield Overloaded!!"), false)
		if _silence_reward_cd <= 0.0 and GameState.elapsed_time >= 8.0:
			_silence_reward_cd = BalanceConfig.SILENCE_REWARD_COOLDOWN
			GameState.silence_bonuses += 1
			if GameState.silence_bonuses >= 3 and SaveManager != null:
				SaveManager.try_unlock_achievement("silence_3")
			var stats := GameState.get_stats()
			player.heal(14.0 * float(stats["silence_bonus"]), self)
			if GameState.has_synergy("zen_spa"):
				player.boba_buff_timer = maxf(player.boba_buff_timer, 5.0)
				vfx.spawn_text(player.position + Vector2(0, -96), I18n.t("🍃 禅意养身羁绊！5秒全速超频!", "🍃 Zen Synergy! 5s Full Overdrive!"), Color("#64C987"), 18, 1.35, true)
			AudioSynth.play("silence_bonus", -5.0)
			vfx.spawn_breeze_leaves(player.position, 16)
			vfx.spawn_ring(player.position, 22.0, 200.0, Color("#7ED9B8"), 6.0, 0.50)
			vfx.spawn_text(player.position + Vector2(0, -72), I18n.t("🍃 静音破防！清风回血 + 经验大泡泡!", "🍃 Quiet Break! Breeze Heal + Giant XP!"), Color("#4FB894"), 19, 1.35, true)
			_spawn_pickup("big_bubble", player.position + Vector2(randf_range(-60, 60), randf_range(-60, 60)), 0, 14.0, 0.0)
			build_engine.on_silence_triggered(self, player.position)


func break_tower_shield(tower: ArenaProp, banner_text: String, is_vehicle_smash: bool) -> void:
	if tower == null or not is_instance_valid(tower) or tower.destroyed or not tower.shield_active:
		return
	var bonus_dmg := (tower.max_hp * BalanceConfig.TOWER_VEHICLE_BREAK_HP_PCT) if is_vehicle_smash else (tower.max_hp * 0.14)
	var broken_now := tower.break_shield(bonus_dmg)
	_tower_cache_version += 1
	AudioSynth.play("shield_shatter", -3.0, 1.05)
	add_shake(12.0)
	add_hitstop(0.04)
	vfx.play_combo_fx("tower_shield_break", tower.position, Vector2.RIGHT, 1.05)
	vfx.spawn_text(tower.position + Vector2(0, -76), banner_text, Color("#FFB703"), 21, 1.5, true)
	player.add_rage(BalanceConfig.RAGE_PER_SHIELD_BREAK, 1.0, "prop")
	lower_city_db(12.0)
	_advance_tutorial(2)
	if broken_now:
		_on_noise_tower_destroyed(tower)


func _on_noise_tower_destroyed(pr: ArenaProp) -> void:
	_tower_cache_version += 1
	GameState.towers_smashed += 1
	if SaveManager != null:
		SaveManager.try_unlock_achievement("first_tower")
	AudioSynth.play("heavy_hit", -2.5, 0.92)
	add_shake(16.0)
	add_hitstop(0.055)
	vfx.spawn_ground_decal("ground_crack", pr.position, 340.0, 1.35, randf() * TAU, Color.WHITE)
	vfx.spawn_vfx_sprite("fire_burst", pr.position, 360.0, 0.56, randf() * TAU, 1.6, Color.WHITE, 0.42, 1.28, true)
	vfx.spawn_vfx_sprite("impact", pr.position + Vector2(0, -24.0), 360.0, 0.58, 0.0, 0.0, Color("#FFE082"), 0.4, 1.28, true)
	vfx.spawn_hit_sparks(pr.position, Vector2.UP, Color("#FFD166"), 14, true)
	vfx.spawn_ring(pr.position, 24.0, 360.0, Color("#FF7AA2"), 12.0, 0.58, true, true)
	vfx.spawn_pop_cloud(pr.position, Color("#FFD166"), 22)
	var loop_cnt := ((GameState.towers_smashed - 1) % GameState.TARGET_TOWERS) + 1
	var t_tag := (I18n.t("(本轮 %d/%d)", "(Loop %d/%d)") % [loop_cnt, GameState.TARGET_TOWERS]) if GameState.game_mode == "endless" else ("(%d/%d)" % [GameState.towers_smashed, GameState.TARGET_TOWERS])
	vfx.spawn_text(pr.position + Vector2(0, -64), I18n.t("💥 噪音基站炸毁!! %s", "💥 Noise Tower Smashed!! %s") % t_tag, Color("#FFB703"), 23, 1.6, true)
	lower_city_db(30.0)
	player.heal(22.0, self)
	var stats := GameState.get_stats()
	var tdmg := 125.0 * float(stats["damage"]) * float(stats["prop_damage"])
	var t_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pr.position, 360.0, t_hits)
	for e in t_hits:
		if not e.dead:
			_damage_enemy(e, tdmg, (e.position - pr.position).normalized(), 520.0, true, 1.6, 0.0, false, false, false, "prop:blast")
	_release_enemy_buf()
	_spawn_pickup("chest", pr.position, 0, 14.0, 0.0)
	_spawn_pickup("magnet", pr.position + Vector2(36, 12), 0, 0.0, 0.0)
	for ci in range(4):
		_spawn_pickup("coin", pr.position + Vector2(randf_range(-42, 42), randf_range(-42, 42)), 5, 0.0, 0.0)
	# 3-Act Structure: Act 1 completion deploys Supply Van; Act 2 deploys Mid-Boss; Act 3 (Tower 6) deploys Pre-Boss Supply Van before Final Boss!
	if loop_cnt == BalanceConfig.TOWERS_PER_ACT:
		var van_pos := pr.position + Vector2(110.0, -40.0)
		_spawn_prop("supply_van", van_pos)
		vfx.spawn_ring(van_pos, 20.0, 150.0, Color("#64C987"), 7.0, 0.50, true)
		vfx.spawn_text(van_pos + Vector2(0, -82), I18n.t("🚚 第 1 幕街头补给车抵达！靠近按 [%s/Y] 消耗 🪙静音币大采购！", "🚚 Act 1 Supply Van Arrived! Press [%s/Y] nearby to spend 🪙 Coins!") % GameState.get_action_key_label("interact"), Color("#4FB894"), 20, 2.2, true)
	elif loop_cnt == BalanceConfig.TOWERS_PER_ACT * 2:
		_spawn_mid_boss(pr.position)
	elif loop_cnt == BalanceConfig.TARGET_TOWERS:
		var van_pos := pr.position + Vector2(120.0, -35.0)
		if van_pos.distance_to(player.position) < 95.0:
			var push_dir := (pr.position - player.position).normalized()
			if push_dir.length_squared() < 0.01:
				push_dir = player.last_move_dir.normalized()
			if push_dir.length_squared() < 0.01:
				push_dir = Vector2.RIGHT
			van_pos = player.position + push_dir * 165.0
		_pre_final_boss_van = _spawn_prop("supply_van", van_pos)
		_pre_final_boss_pending = true
		_pre_final_boss_timer = 18.0
		vfx.spawn_ring(van_pos, 20.0, 160.0, Color("#64C987"), 7.5, 0.55, true)
		vfx.spawn_text(van_pos + Vector2(0, -82), I18n.t("🚚 第 3 幕决战补给车抵达！整备完毕即将迎战终极 Boss！", "🚚 Act 3 Final Supply Van Arrived! Gear up for the Final Boss!"), Color("#4FB894"), 20, 2.4, true)
	if GameState.towers_smashed == BalanceConfig.EVO_DRAFT_TOWER_MILESTONE and GameState.get_unowned_evolutions().size() > 0:
		GameState.pending_evo_drafts += 1
	_advance_tutorial(2)
	_add_escape_progress(100.0 / float(GameState.TARGET_TOWERS))


func lower_city_db(amount: float) -> void:
	city_db = maxf(30.0, city_db - amount)


func raise_city_db(amount: float) -> void:
	if amount <= 0.0:
		return
	var resist := clampf(float(GameState.get_stats().get("db_resist", 0.0)), -0.5, 0.5)
	city_db = minf(BalanceConfig.DB_MAX, city_db + amount * (1.0 - resist))


func trigger_sakura_hairpin_pulse(pos: Vector2) -> void:
	AudioSynth.play("silence_bonus", -8.0, 1.25)
	vfx.spawn_vfx_sprite("sakura", pos, 260.0, 0.56, randf() * TAU, 2.2, Color.WHITE, 0.4, 1.18)
	vfx.spawn_ring(pos, 18.0, 185.0, Color("#FFB5C8"), 6.5, 0.42, true)
	vfx.spawn_hearts(pos, 5)
	lower_city_db(10.0)
	var dmg := 26.0 * float(GameState.get_stats()["damage"])
	var sk_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, 185.0, sk_hits)
	for e in sk_hits:
		if not e.dead:
			_damage_enemy(e, dmg, (e.position - pos).normalized(), 320.0, false, 0.5, 1.4)
	_release_enemy_buf()


func _trigger_zen_sanctuary_synergy(pos: Vector2) -> void:
	# VISIBLE 3D VOLUMETRIC SYNERGY: Duck + Panda Lotus Sanctuary deletes all enemy projectiles, heals & pushes foes!
	AudioSynth.play("onsen", -4.0, 1.1)
	vfx.spawn_vfx_sprite("mandala", pos, 320.0, 0.85, 0.0, 0.9, Color.WHITE, 0.35, 1.25)
	vfx.spawn_ring(pos, 24.0, 260.0, Color("#64C987"), 8.0, 0.58, true, true)
	vfx.spawn_text(pos + Vector2(0, -76), I18n.t("🌸 羁绊发动：莲华静音结界!!", "🌸 Synergy: Lotus Silence Barrier!!"), Color("#4FB894"), 20, 1.35, true)
	lower_city_db(16.0)
	player.heal(10.0, self)
	clear_enemy_projectiles_in_radius(pos, 320.0, Color("#7ED9B8"), true, false)
	var dmg := 42.0 * float(GameState.get_stats()["damage"])
	var zs_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, 260.0, zs_hits)
	for e in zs_hits:
		if not e.dead:
			_damage_enemy(e, dmg, (e.position - pos).normalized(), 380.0, false, 0.7, 1.6, false, true)
	_release_enemy_buf()


func on_player_active_skill_used(pos: Vector2, dir: Vector2) -> void:
	_advance_tutorial(1)
	build_engine.on_player_active_skill(self, pos, dir)


func on_player_ult_used() -> void:
	if hud != null and hud.tutorial_step >= 0 and hud.tutorial_step <= 2:
		_advance_tutorial(3)


func trigger_full_parade_charge(pos: Vector2, dir: Vector2) -> void:
	# VISIBLE ACTIVE SYNERGY: Full 3-Buddy Squad surges forward with squad-specific tactical payoffs!
	if not GameState.has_synergy("full_parade") or _buddies.size() < BalanceConfig.MAX_SQUAD_BUDDIES:
		return
	var slam_pos := pos + dir * 135.0
	for i in range(_buddies.size()):
		var side := (float(i) - 1.0) * 46.0
		var perp := Vector2(-dir.y, dir.x) * side
		_buddies[i].trigger_team_dash(slam_pos + perp)
	var has_hog := GameState.buddies.has("hedgehog")
	var has_frog := GameState.buddies.has("frog")
	var has_bunny := GameState.buddies.has("bunny")
	var has_duck := GameState.buddies.has("duck")
	var has_panda := GameState.buddies.has("panda")
	var has_fox := GameState.buddies.has("fox")
	var icons := ""
	if has_hog: icons += "🦔"
	if has_frog: icons += "🐸"
	if has_bunny: icons += "🐰"
	if has_duck: icons += "🦆"
	if has_panda: icons += "🐼"
	if has_fox: icons += "🦊"
	AudioSynth.play("boss_boom", -6.0, 1.28)
	add_shake(7.0)
	vfx.spawn_vfx_sprite("impact", slam_pos, 250.0, 0.45, dir.angle(), 0.0, Color("#FFE082"), 0.4, 1.2)
	vfx.spawn_slash(pos, dir.angle(), 165.0, Color("#FFD166"), 1.8, 18.0, player)
	vfx.spawn_text(pos + Vector2(0, -78), I18n.t("🔥 满编合体冲锋!! %s", "🔥 Full-Squad Stampede!! %s") % icons, Color("#FFB703"), 20, 1.2, true)
	var dmg := 56.0 * float(GameState.get_stats()["damage"]) * (1.25 if has_hog else 1.0)
	var r := 190.0 * float(GameState.get_stats()["area_mult"])
	var stun_d := 1.25 if has_hog else 0.85
	var slow_d := 2.2 if has_frog else 0.0
	var kb_f := 580.0 if has_duck else 420.0
	if has_duck:
		lower_city_db(8.0)
	if has_panda:
		if player.hp >= player.max_hp - 0.5:
			player.shield = minf(42.0, player.shield + 8.0)
		else:
			player.heal(7.0, self)
	if has_bunny:
		var cproj := _acquire_projectile()
		cproj.setup_sky_drop("carrot_bomb", slam_pos, dmg * 0.65, 96.0 * float(GameState.get_stats()["area_mult"]))
	var parade_tag := "blast" if has_bunny else ("volt" if (has_fox or has_frog) else ("zen" if (has_duck or has_panda) else ""))
	var fp_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(slam_pos, r, fp_hits)
	for e in fp_hits:
		if not e.dead:
			if has_frog or has_fox:
				e.apply_status("shock", 1, 4.2)
			if has_bunny:
				e.apply_status("mark", 1, 5.0)
			if has_duck or has_panda:
				e.apply_status("soothe", 1, 4.2)
			_damage_enemy(e, dmg, (e.position - pos).normalized(), kb_f, true, stun_d, slow_d, false, true, false, parade_tag)
	_release_enemy_buf()
	if has_fox:
		var vis: Dictionary = {}
		var pts: Array = [slam_pos]
		var cur_p := slam_pos
		for _fj in range(4):
			var nxt := find_nearest_enemy(cur_p, 290.0, vis)
			if nxt == null:
				break
			vis[nxt.get_instance_id()] = true
			pts.append(nxt.position)
			nxt.apply_status("shock", 1, 4.0)
			_damage_enemy(nxt, dmg * 0.45, (nxt.position - cur_p).normalized(), 120.0, true, 0.25, 0.0, false, true, false, "volt")
			cur_p = nxt.position
		if pts.size() >= 2:
			vfx.spawn_lightning_chain(pts, Color("#C5A3FF"))


# ==============================================================================
# HIGH-DENSITY ESCALATING SWARM DIRECTOR & BOUNDLESS OPEN-CITY POPULATOR
# ==============================================================================

func _get_difficulty() -> float:
	return swarm_director.get_difficulty()


func _get_available_enemy_types() -> Array:
	return swarm_director.get_available_enemy_types(_current_spatial_biome)


func _is_prop_spot_clear(pos: Vector2, min_dist: float = 96.0) -> bool:
	var md2 := min_dist * min_dist
	prop_grid.query_props_radius(pos, min_dist, _prop_query_buf, false)
	for pr in _prop_query_buf:
		if is_instance_valid(pr) and not pr.destroyed and pr.position.distance_squared_to(pos) < md2:
			return false
	return true


func _populate_initial_city() -> void:
	var initial_props := ["bike", "bike", "taxi", "hydrant", "box", "box", "spring", "boba", "cherry_tree", "cherry_tree", "planter", "planter"]
	for i in range(initial_props.size()):
		var a := float(i) / float(initial_props.size()) * TAU + randf_range(-0.2, 0.2)
		var dist := randf_range(210.0, 560.0)
		var cand := player.position + Vector2(cos(a), sin(a)) * dist
		if initial_props[i] == "planter" and not _is_prop_spot_clear(cand, 110.0):
			cand = player.position + Vector2(cos(a + 0.35), sin(a + 0.35)) * (dist + 80.0)
		_spawn_prop(initial_props[i], cand)
	# Spawn first Noise Tower objective ahead!
	_spawn_noise_tower_ahead()


func _step_open_city_populator(delta: float) -> void:
	# Biome-Specific Live Street Mechanics (Commercial Crosswalk Rush / Greenway Cherry Tailwind!)
	if _current_spatial_biome >= 1 and not is_swarm_suppressed():
		_biome_hazard_timer -= delta
		if _biome_hazard_timer <= 0.0:
			_biome_hazard_timer = 15.0 if _current_spatial_biome == 1 else 13.0
			if _current_spatial_biome == 1:
				var side := 1.0 if randf() < 0.5 else -1.0
				var lane_y := player.position.y + randf_range(-120.0, 120.0)
				var start_p := Vector2(player.position.x - side * 760.0, lane_y)
				var rush_taxi := _spawn_prop("taxi", start_p)
				rush_taxi.launch_slide(Vector2(side, 0.0), 820.0, 1.35)
				rush_taxi.slide_life = 2.45
				AudioSynth.play("bike_bell", -5.0, 0.72)
				vfx.spawn_text(player.position + Vector2(0, -76), I18n.t("🚕 商业街快车道：小黄车疾驰清场!", "🚕 Boulevard Express: Runaway Taxi!"), Color("#FFB703"), 18, 1.3, true)
			else:
				player.cherry_tailwind_timer = maxf(player.cherry_tailwind_timer, 4.0)
				lower_city_db(12.0)
				vfx.spawn_breeze_leaves(player.position, 18)
				vfx.spawn_ring(player.position, 20.0, 180.0, Color("#FFB5C8"), 6.0, 0.45)
				vfx.spawn_text(player.position + Vector2(0, -76), I18n.t("🌸 樱花绿道顺风加速！移速↑ 噪音↓", "🌸 Sakura Tailwind! Speed↑ Noise↓"), Color("#FF7AA2"), 18, 1.3, true)

	_prop_populate_timer -= delta
	var need_prop_rebuild := false
	if _prop_populate_timer <= 0.0:
		_prop_populate_timer = 1.6
		var nearby_props := 0
		var i := 0
		while i < _props.size():
			var pr := _props[i]
			if not is_instance_valid(pr):
				while not _props.is_empty() and not is_instance_valid(_props.back()):
					_props.pop_back()
				if i < _props.size():
					var last_inv := _props.size() - 1
					if i < last_inv:
						_props[i] = _props[last_inv]
					_props.pop_back()
				need_prop_rebuild = true
				continue
			var keep_special := pr.prop_type in ["noise_tower", "supply_van", "extraction_gate"] or (pr.prop_type == "street_shrine" and pr.uses_left > 0)
			if not pr.destroyed and not keep_special:
				var d2 := pr.position.distance_squared_to(player.position)
				if d2 > 3062500.0: # 1750^2
					_release_prop(pr)
					while not _props.is_empty() and not is_instance_valid(_props.back()):
						_props.pop_back()
					if i < _props.size():
						var last := _props.size() - 1
						if i < last:
							_props[i] = _props[last]
						_props.pop_back()
					need_prop_rebuild = true
					continue
				elif d2 < 902500.0: # 950^2
					nearby_props += 1
			i += 1

		# Keep the open streets bustling with smashable city toys + navigable street planter covers!
		var pool := ["bike", "bike", "taxi", "hydrant", "box", "box", "spring", "boba", "cherry_tree", "planter"]
		var to_spawn := maxi(0, 14 - nearby_props)
		for _s in range(mini(to_spawn, 3)):
			var forward := player.last_move_dir.angle() + randf_range(-1.35, 1.35)
			var dist := randf_range(540.0, 960.0)
			var cand := player.position + Vector2(cos(forward), sin(forward)) * dist
			var pick_p: String = pool[randi() % pool.size()]
			if pick_p == "planter" and not _is_prop_spot_clear(cand, 115.0):
				continue
			_spawn_prop(pick_p, cand)

	# Maintain active Noise Tower objectives (pause while Boss / Pre-Boss Van / Extraction is active!)
	_tower_check_timer -= delta
	var mid_boss_alive := (_mid_boss_ref != null and is_instance_valid(_mid_boss_ref) and not _mid_boss_ref.dead)
	var need_towers := (GameState.game_mode == "endless") or (GameState.towers_smashed < GameState.TARGET_TOWERS)
	if _tower_check_timer <= 0.0 and not _boss_spawned and not mid_boss_alive and not _pre_final_boss_pending and not _extraction_active and need_towers:
		_tower_check_timer = 2.0
		var active_towers := 0
		var tower_count := _active_towers.size()
		for pi in range(tower_count):
			var pr := _active_towers[pi]
			if is_instance_valid(pr) and not pr.destroyed:
				active_towers += 1
				# If player explored far in another direction (>2400px), relocate tower AND its Guardian + tactical props!
				if pr.position.distance_squared_to(player.position) > 5760000.0:
					var idx := GameState.towers_smashed % BalanceConfig.TOWER_DISTANCES.size()
					var target_r: float = float(BalanceConfig.TOWER_DISTANCES[idx])
					var radial := player.position.normalized() if player.position.length_squared() > 100.0 else Vector2(cos(_escape_heading), sin(_escape_heading))
					var candidate := radial * maxf(target_r, player.position.length() + 750.0)
					if candidate.distance_squared_to(player.position) < 360000.0:
						candidate = player.position + radial * 780.0
					pr.position = candidate
					need_prop_rebuild = true
					_tower_cache_version += 1
					for e in _enemies:
						if not e.dead and is_instance_valid(e.guarded_tower) and e.guarded_tower == pr:
							e.position = candidate + Vector2(88.0, 0.0)
					var to_p := (player.position - candidate).normalized()
					if to_p.length() < 0.1:
						to_p = Vector2.LEFT
					var side_p := Vector2(-to_p.y, to_p.x)
					_spawn_prop("taxi" if (idx % 2 == 1) else "bike", candidate + to_p * 210.0)
					_spawn_prop("cherry_tree" if (idx >= 2) else "hydrant", candidate + side_p * 195.0 + to_p * 65.0)
		if active_towers < 1:
			_spawn_noise_tower_ahead()
	if need_prop_rebuild:
		_rebuild_prop_spatial_and_caches()


func _spawn_noise_tower_ahead() -> void:
	# Place each successive Noise Tower further outward (and cycle profiles seamlessly in Endless Mode!)
	var idx := GameState.towers_smashed % BalanceConfig.TOWER_DISTANCES.size()
	var a := _escape_heading + randf_range(-0.45, 0.45)
	var pos: Vector2
	if GameState.endless_loops > 0:
		var fwd := player.last_move_dir.angle() + randf_range(-0.65, 0.65)
		pos = player.position + Vector2(cos(fwd), sin(fwd)) * randf_range(880.0, 1120.0)
	else:
		var target_r: float = float(BalanceConfig.TOWER_DISTANCES[idx])
		pos = Vector2(cos(a), sin(a)) * target_r
		if pos.distance_to(player.position) < 520.0:
			pos = player.position + Vector2(cos(a), sin(a)) * 680.0
	var combined := GameState.get_combined_difficulty_mults()
	var hp_scale := (1.0 + float(GameState.towers_smashed) * 0.42) * float(combined["tower_hp_mult"])
	var prof: Dictionary = DataCatalog.TOWER_PROFILES[idx]
	var tower := _spawn_prop("noise_tower", pos, hp_scale)
	tower.tower_label = String(prof["name"])
	var types := _get_available_enemy_types()
	var diff := _get_difficulty()
	# Spawn district-themed Elite Guardian linked to Tower Sonic Shield + escort squad!
	var guardian := _spawn_enemy(String(prof["guardian"]), pos + Vector2(88, 0), diff, true)
	guardian.guarded_tower = tower
	for i in range(4):
		var ga := float(i + 1) / 5.0 * TAU
		_spawn_enemy(String(types[i % types.size()]), pos + Vector2(cos(ga), sin(ga)) * 98.0, diff, false)
	# Curated Tactical Props around EVERY Noise Tower so player can ALWAYS play smart (kick vehicle or pop hydrant/tree to shatter shield!)
	var to_player := (player.position - pos).normalized()
	if to_player.length() < 0.1:
		to_player = Vector2.LEFT
	var side_v := Vector2(-to_player.y, to_player.x)
	_spawn_prop("taxi" if (idx % 2 == 1) else "bike", pos + to_player * 210.0 + side_v * randf_range(-40.0, 40.0))
	_spawn_prop("cherry_tree" if (idx >= 2) else "hydrant", pos + side_v * 195.0 + to_player * 65.0)


func _spawn_mid_boss(origin_pos: Vector2, force_type: String = "") -> void:
	if _mid_boss_ref != null and is_instance_valid(_mid_boss_ref) and not _mid_boss_ref.dead:
		return
	var a := player.last_move_dir.angle()
	var bpos := origin_pos + Vector2(cos(a), sin(a)) * 340.0
	var run_idx: int = int(SaveManager.records.get("runs_played", 0)) if SaveManager != null else 0
	var mid_type := force_type if force_type != "" else ("boss_crane" if ((run_idx + GameState.endless_loops) % 2 == 1) else "boss_roller")
	var mid_title := I18n.t("🏗️ 中段Boss·疯狂塔吊工长", "🏗️ Mid-Boss · Mad Crane Foreman") if mid_type == "boss_crane" else I18n.t("🚜 中段Boss·暴躁压路机工头", "🚜 Mid-Boss · Steamroller Foreman")
	var mid_banner := I18n.t("🏗️ 第2幕守门人【疯狂塔吊工长】旋转吊臂拦路！击败夺取补给车与史诗宝箱！", "🏗️ Act 2 Boss [Mad Crane Foreman] blocks the way! Defeat for Chest & Supply Van!") if mid_type == "boss_crane" else I18n.t("🚜 第2幕守门人【暴躁压路机工头】轰鸣拦路！击败夺取补给车与史诗宝箱！", "🚜 Act 2 Boss [Steamroller Foreman] blocks the way! Defeat for Chest & Supply Van!")
	_mid_boss_ref = _spawn_enemy(mid_type, bpos, _get_difficulty() * 0.92, false, mid_title)
	_mid_boss_ref.is_mid_boss = true
	vfx.spawn_ring(bpos, 24.0, 200.0, Color("#FFB703"), 10.0, 0.60, true)
	vfx.spawn_starburst(bpos, 84.0, Color("#FFD166"), 12, 0.42)
	vfx.spawn_text(player.position + Vector2(0, -86), mid_banner, Color("#FFB703"), 21, 2.5, true)
	AudioSynth.play("boss_boom", -3.0, 0.85)
	add_shake(13.0)


func _spawn_final_boss() -> void:
	_boss_spawned = true
	_pre_final_boss_pending = false
	for pr in _special_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == "supply_van":
			pr.uses_left = 0
	AudioSynth.set_bgm_track("boss")
	var a := player.last_move_dir.angle()
	var bpos := player.position + Vector2(cos(a), sin(a)) * 460.0
	for _rot_try in range(4):
		var near_van := false
		for pr in _special_props:
			if is_instance_valid(pr) and not pr.destroyed and pr.prop_type == "supply_van" and pr.position.distance_squared_to(bpos) < 25600.0:
				near_van = true
				break
		if not near_van:
			break
		a += PI * 0.5
		bpos = player.position + Vector2(cos(a), sin(a)) * 460.0
	var boss_type := "boss_boombox"
	var boss_name := I18n.t("📻 终极广场舞低音炮之王", "📻 King Boombox")
	var banner := I18n.t("📻 终极广场舞低音炮之王拦路！击败它冲出城市!!", "📻 King Boombox blocks the exit! Defeat it to escape!!")
	if GameState.game_mode == "endless":
		var rot := ["boss_boombox", "boss_roller", "boss_subway", "boss_crane"]
		boss_type = String(rot[GameState.endless_loops % rot.size()])
	else:
		var run_idx: int = int(SaveManager.records.get("runs_played", 0)) if SaveManager != null else 0
		boss_type = "boss_subway" if (run_idx % 2 == 1) else "boss_boombox"
	match boss_type:
		"boss_roller":
			boss_name = I18n.t("🚜 暴走重装压路机之王", "🚜 Heavy Steamroller King")
			banner = I18n.t("🚜 暴走重装压路机之王拦路！躲开压路冲锋反击!!", "🚜 Heavy Steamroller King arrives! Dodge its charge & counter!!")
		"boss_crane":
			boss_name = I18n.t("🏗️ 终极超频塔吊工长", "🏗️ Overclocked Crane Overlord")
			banner = I18n.t("🏗️ 终极超频塔吊工长登场！躲开旋转吊臂铆钉与重锤!!", "🏗️ Overclocked Crane Overlord! Dodge spinning rivets & hooks!!")
		"boss_subway":
			boss_name = I18n.t("🚇 早高峰地铁狂飙号", "🚇 Rush-Hour Express Subway")
			banner = I18n.t("🚇 早高峰地铁狂飙号极速进站！看清轨道红线侧闪反击!!", "🚇 Rush-Hour Express incoming! Sidestep red rails & strike back!!")
		_:
			boss_name = I18n.t("📻 终极广场舞低音炮之王", "📻 King Boombox")
			banner = I18n.t("📻 终极广场舞低音炮之王拦路！击败它冲出城市!!", "📻 King Boombox blocks the exit! Defeat it to escape!!")
	_boss_ref = _spawn_enemy(boss_type, bpos, _get_difficulty(), false, boss_name)
	vfx.spawn_ring(bpos, 24.0, 220.0, Color("#FF7AA2"), 10.0, 0.65, true)
	vfx.spawn_starburst(bpos, 92.0, Color("#FFD166"), 14, 0.45)
	vfx.spawn_text(player.position + Vector2(0, -84), banner, Color("#FF5964"), 22, 2.4, true)
	AudioSynth.play("boss_boom", -3.0)
	add_shake(14.0)


func on_boss_enter_phase2(boss: NoiseEnemy) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var msg := I18n.t("🔥 Boss 进入【超频暴走】二阶段!! 弹幕升级!", "🔥 Boss Enters Phase 2 Overclock!! Patterns Upgraded!")
	match boss.enemy_type:
		"boss_roller":
			boss.boss_title = I18n.t("🔥 狂暴双冲压路机 · 二阶段!!", "🔥 Enraged Steamroller · Phase 2!!")
			msg = I18n.t("🔥 压路机工头开启【狂暴双连压路】二阶段!! 小心连冲!", "🔥 Steamroller Phase 2: Double Charge! Watch out!")
		"boss_crane":
			boss.boss_title = I18n.t("🔥 狂暴双臂塔吊 · 二阶段!!", "🔥 Twin-Arm Crane · Phase 2!!")
			msg = I18n.t("🔥 塔吊工长进入【双臂超频旋转】二阶段!! 躲开重锤与弹幕!", "🔥 Crane Foreman Phase 2: Overclocked Spin!")
		"boss_subway":
			boss.boss_title = I18n.t("🔥 晚点超速地铁狂飙号 · 二阶段!!", "🔥 Overdrive Express · Phase 2!!")
			msg = I18n.t("🔥 地铁狂飙号进入【早高峰超速暴走】二阶段!! 双轨极速穿刺!", "🔥 Express Subway Phase 2: Twin-Rail Blitz!")
		_:
			boss.boss_title = I18n.t("🔥 超频低音炮之王 · 二阶段!!", "🔥 Overclocked King Boombox · Phase 2!!")
			msg = I18n.t("🔥 低音炮之王进入【超频重低音】二阶段!! 双螺旋弹幕升级!", "🔥 King Boombox Phase 2: Twin-Spiral Bass Barrage!")
	AudioSynth.play("boss_phase2", -2.0)
	add_hitstop(0.06)
	add_shake(15.0)
	vfx.play_combo_fx("fusion_volt_blast", boss.position, Vector2.RIGHT, 1.15)
	vfx.spawn_text(boss.position + Vector2(0, -88), msg, Color("#FF5964"), 22, 2.2, true)


func update_dancer_tethers(dancer: NoiseEnemy) -> void:
	dancer.tether_targets.clear()
	dancer.tether_gens.clear()
	var near := _acquire_enemy_buf()
	spatial_grid.query_radius(dancer.position, 230.0, near)
	for ally in near:
		if ally == dancer or ally.dead or ally.enemy_type == "dancer_speaker":
			continue
		ally.speed_buff_timer = maxf(ally.speed_buff_timer, 1.05)
		dancer.tether_targets.append(ally)
		dancer.tether_gens.append(ally.spawn_gen)
		if dancer.tether_targets.size() >= 3:
			break
	_release_enemy_buf()


func _acquire_projectile() -> Projectile:
	var proj: Projectile = null
	while not _proj_pool.is_empty():
		var cand: Variant = _proj_pool.pop_front()
		if is_instance_valid(cand):
			proj = cand as Projectile
			break
	if proj == null:
		proj = Projectile.new()
		_entities_root.add_child(proj)
	_projectiles.append(proj)
	return proj


func _release_projectile(p: Projectile) -> void:
	if not is_instance_valid(p):
		return
	p.release_to_pool()
	if _proj_pool.size() < MAX_PROJ_POOL:
		_proj_pool.append(p)
	else:
		p.queue_free()


func _release_enemy(e: NoiseEnemy) -> void:
	if not is_instance_valid(e):
		return
	var can_pool := (not e.is_boss) and _enemy_pool.size() < MAX_ENEMY_POOL
	e.release_to_pool()
	if can_pool:
		_enemy_pool.append(e)
	else:
		e.queue_free()


func _release_pickup(pk: PickupItem) -> void:
	if not is_instance_valid(pk):
		return
	pk.release_to_pool()
	if _pickup_pool.size() < MAX_PICKUP_POOL:
		_pickup_pool.append(pk)
	else:
		pk.queue_free()


func _release_prop(pr: ArenaProp) -> void:
	if not is_instance_valid(pr):
		return
	if pr == _active_onsen_ref:
		_active_onsen_ref = null
	var is_special := pr.prop_type in ["noise_tower", "supply_van", "extraction_gate", "street_shrine"]
	pr.release_to_pool()
	if (not is_special) and _prop_pool.size() < MAX_PROP_POOL:
		_prop_pool.append(pr)
	else:
		pr.queue_free()


func _rebuild_prop_spatial_and_caches() -> void:
	prop_grid.rebuild_props(_props)
	_active_towers.clear()
	_special_props.clear()
	_active_onsen_ref = null
	for pr in _props:
		if not is_instance_valid(pr) or pr.destroyed:
			continue
		match pr.prop_type:
			"noise_tower":
				_active_towers.append(pr)
				_special_props.append(pr)
			"supply_van", "extraction_gate", "street_shrine":
				_special_props.append(pr)
			"onsen":
				_active_onsen_ref = pr


func _spawn_prop(ptype: String, pos: Vector2, tower_hp_scale: float = 1.0) -> ArenaProp:
	var is_special := ptype in ["noise_tower", "supply_van", "extraction_gate", "street_shrine"]
	var prop: ArenaProp = null
	if not is_special:
		while not _prop_pool.is_empty():
			var cand: Variant = _prop_pool.pop_front()
			if is_instance_valid(cand):
				prop = cand as ArenaProp
				break
	if prop == null:
		prop = ArenaProp.new()
		_entities_root.add_child(prop)
	prop.setup(ptype, pos, tower_hp_scale)
	_props.append(prop)
	prop_grid.insert_prop(prop)
	if ptype == "noise_tower":
		_active_towers.append(prop)
		_special_props.append(prop)
		_tower_cache_version += 1
	elif is_special:
		_special_props.append(prop)
	elif ptype == "onsen":
		_active_onsen_ref = prop
	return prop


func spawn_onsen(pos: Vector2) -> void:
	if _active_onsen_ref != null and is_instance_valid(_active_onsen_ref) and not _active_onsen_ref.destroyed and _active_onsen_ref.prop_type == "onsen":
		_active_onsen_ref.destroyed = true
	var prop := _spawn_prop("onsen", pos)
	prop.onsen_life = 5.8 if GameState.has_evolution("evo_capy_mobile_onsen") else 4.4
	if player != null:
		player.onsen_active_timer = prop.onsen_life
		player.in_onsen = true
	vfx.spawn_ring(pos, 22.0, prop.radius + 18.0, Color("#9AE5F5"), 7.0, 0.45, true)
	vfx.spawn_starburst(pos, 58.0, Color("#FFA822"), 10, 0.30)


func _spawn_enemy(etype: String, pos: Vector2, diff: float, is_elite: bool = false, boss_title: String = "", is_fodder: bool = false) -> NoiseEnemy:
	var is_boss_type := etype.begins_with("boss_")
	var e: NoiseEnemy = null
	if not is_boss_type:
		while not _enemy_pool.is_empty():
			var cand: Variant = _enemy_pool.pop_front()
			if is_instance_valid(cand):
				e = cand as NoiseEnemy
				break
	if e == null:
		e = NoiseEnemy.new()
		_entities_root.add_child(e)
	e.setup(etype, pos, diff, is_elite, boss_title, is_fodder)
	var combined := GameState.get_combined_difficulty_mults()
	e.move_speed *= float(combined["enemy_spd_mult"])
	_enemies.append(e)
	spatial_grid.insert(e)
	return e


func summon_boss_minions(boss_pos: Vector2, count: int) -> void:
	var diff := _get_difficulty()
	for i in range(count):
		var a := float(i) / float(count) * TAU + randf()
		var p := boss_pos + Vector2(cos(a), sin(a)) * 90.0
		_spawn_enemy("scooter" if i % 2 == 0 else "alarm", p, diff)
		vfx.spawn_pop_cloud(p, Color("#FF858D"), 7)


# ==============================================================================
# HERO NATIVE SIGNATURE PRIMARY ATTACKS (ZERO ORBITING WEAPONS!)
# ==============================================================================

func get_mouse_world_pos() -> Vector2:
	return get_global_mouse_position()


func find_nearest_enemy(from_pos: Vector2, max_range: float, exclude_ids: Dictionary = _EMPTY_EXCLUDE) -> NoiseEnemy:
	return spatial_grid.find_nearest(from_pos, max_range, exclude_ids)


func find_nearest_breakable_prop(from_pos: Vector2, max_range: float) -> ArenaProp:
	return prop_grid.find_nearest_breakable_prop(from_pos, max_range)


func _compute_damage(base_dmg: float, crit_mult: float, stats: Dictionary) -> Dictionary:
	var raw_crit := float(stats["crit_chance"]) + (0.15 if city_db >= BalanceConfig.DB_FEVER_THRESHOLD else 0.0)
	if GameState.animal_id == "cat":
		raw_crit += minf(0.25, float(combo_count) * 0.008)
		if player != null and player.cat_shadow_buff_timer > 0.0:
			raw_crit += 0.25
	var rush_tempo := GameState.get_upgrade_rank("bd_rush_tempo")
	if rush_tempo > 0:
		raw_crit += minf(0.30, float(combo_count / 15) * 0.05 * float(rush_tempo))
	var extra_crit_dmg := float(stats.get("crit_dmg_bonus", 0.0))
	if raw_crit > 1.0:
		extra_crit_dmg += (raw_crit - 1.0) * BalanceConfig.CRIT_OVERFLOW_TO_DMG_RATIO
	var eff_crit := clampf(raw_crit, 0.0, 1.0)
	var is_crit := randf() < eff_crit
	var dmg := base_dmg * float(stats["damage"]) * ((crit_mult + extra_crit_dmg) if is_crit else 1.0)
	return {"dmg": dmg, "crit": is_crit}


func execute_shiba_primary(pos: Vector2, dir: Vector2, is_finisher: bool, stats: Dictionary) -> void:
	var area := float(stats["area_mult"])
	if is_finisher:
		# 3rd-Hit Finisher: 360° 旺财裂地拍 with Ground Crater + Fire Burst + Heavy Impact!
		var has_quake := GameState.has_evolution("evo_shiba_quake")
		var r := (275.0 if has_quake else 225.0) * area
		var res := _compute_damage(62.0, 2.0, stats)
		AudioSynth.play("heavy_hit", -4.5, 1.08)
		add_shake(8.5 if has_quake else 7.0)
		add_cam_kick(dir * 9.0)
		add_hitstop(0.028)
		vfx.spawn_ground_decal("ground_crack", pos, r * 1.15, 0.92, randf() * TAU, Color.WHITE)
		vfx.spawn_vfx_sprite("fire_burst", pos, r * 1.18, 0.38, randf() * TAU, 1.8, Color.WHITE, 0.45, 1.22, true)
		vfx.spawn_vfx_sprite("impact", pos + Vector2(0, -14.0), r * 1.45, 0.40, 0.0, 0.0, Color.WHITE, 0.42, 1.18, true)
		vfx.spawn_hit_sparks(pos, dir, Color("#FFD166"), 10, true)
		vfx.spawn_ring(pos, 24.0, r, Color("#FFD166"), 9.0, 0.36, true)
		var sh_hits := _acquire_enemy_buf()
		spatial_grid.query_radius(pos, r, sh_hits)
		var hit_any := false
		for e in sh_hits:
			if not e.dead:
				hit_any = true
				_damage_enemy(e, float(res["dmg"]), (e.position - pos).normalized(), 420.0, bool(res["crit"]), 0.55, 0.0, false, false, true, "blast")
		_release_enemy_buf()
		if hit_any and player != null:
			player.shield = minf(24.0, player.shield + 6.0)
		var sh_props := _acquire_prop_buf()
		prop_grid.query_props_radius(pos, r, sh_props, true)
		for pr in sh_props:
			if is_instance_valid(pr) and not pr.destroyed:
				_hit_prop(pr, float(res["dmg"]) * 1.4, (pr.position - pos).normalized())
		_release_prop_buf()
		if has_quake:
			build_engine.spawn_custom_bomb(pos, 0.26, float(res["dmg"]) * 0.72, r * 0.92, "blast_detonate", Color("#FFB703"), false, "mark", "hero")
		if GameState.is_alt_loadout():
			var b_tgt := find_nearest_enemy(pos, 320.0)
			var b_pos := b_tgt.position if b_tgt != null else (pos + dir * 130.0)
			build_engine.spawn_custom_bomb(b_pos, 0.42, float(res["dmg"]) * 0.95, 138.0 * area, "blast_detonate", Color("#FF7A6B"), false, "mark", "hero")
	else:
		# Wide Bone Smash Shockwave Arc!
		var r := 185.0 * area
		var res := _compute_damage(39.0, 1.85, stats)
		AudioSynth.play("melee", -7.0, randf_range(0.92, 1.06))
		vfx.spawn_slash(pos, dir.angle(), r * 0.85, Color("#FFE4A3"), 2.1, 22.0, player)
		var sw_hits := _acquire_enemy_buf()
		spatial_grid.query_radius(pos, r, sw_hits)
		for e in sw_hits:
			if e.dead: continue
			var to_e := e.position - pos
			if to_e.length_squared() < 1936.0 or dir.dot(to_e.normalized()) > -0.10:
				_damage_enemy(e, float(res["dmg"]), to_e.normalized(), 290.0, bool(res["crit"]), 0.12, 0.0)
		_release_enemy_buf()
		var sw_props := _acquire_prop_buf()
		prop_grid.query_props_radius(pos, r, sw_props, true)
		for pr in sw_props:
			if is_instance_valid(pr) and not pr.destroyed and dir.dot((pr.position - pos).normalized()) > 0.0:
				_hit_prop(pr, float(res["dmg"]), dir)
		_release_prop_buf()


func execute_cat_primary(pos: Vector2, dir: Vector2, is_finisher: bool, stats: Dictionary) -> void:
	var area := float(stats["area_mult"])
	if is_finisher:
		# 4th-Hit Finisher: Giant Golden Fish Boomerang (Twin criss-cross fishes with evo_cat_twin_fish!)
		var has_twin := GameState.has_evolution("evo_cat_twin_fish")
		var res := _compute_damage(32.0, 2.0, stats)
		if has_twin and not bool(res["crit"]) and randf() < 0.18:
			res["crit"] = true
			res["dmg"] = float(res["dmg"]) * (2.2 + float(stats.get("crit_dmg_bonus", 0.0)))
		AudioSynth.play("crit", -6.0, 1.15)
		var angles: Array = [-0.24, 0.24] if has_twin else [0.0]
		for ang in angles:
			var proj := _acquire_projectile()
			proj.setup_player_proj("fish_boomerang", pos, dir.rotated(float(ang)), 640.0, float(res["dmg"]), 180.0, bool(res["crit"]), 440.0 * area, 12, 0.0, player)
			if has_twin and (GameState.is_alt_loadout() or GameState.get_archetype_tier("volt") >= 2):
				proj.source_tag = "volt"
		if GameState.is_alt_loadout():
			var bolt_tgt := find_nearest_enemy(pos, 380.0)
			if bolt_tgt != null:
				vfx.spawn_vfx_sprite("bolt_pillar", bolt_tgt.position + Vector2(0, -48.0), 145.0, 0.30, 0.0, 0.0, Color("#7CC6FE"), 0.5, 1.1)
				vfx.spawn_ring(bolt_tgt.position, 14.0, 95.0 * area, Color("#7CC6FE"), 5.5, 0.28, true)
				_damage_enemy(bolt_tgt, float(res["dmg"]) * 0.9, dir, 140.0, true, 0.35, 0.0, false, false, true, "volt")
				var sp_hits := _acquire_enemy_buf()
				spatial_grid.query_radius(bolt_tgt.position, 95.0 * area, sp_hits)
				for se in sp_hits:
					if not se.dead and se != bolt_tgt:
						_damage_enemy(se, float(res["dmg"]) * 0.50, (se.position - bolt_tgt.position).normalized(), 110.0, false, 0.18, 0.0, false, false, false, "volt")
				_release_enemy_buf()
	else:
		var r := 176.0 * area
		var res := _compute_damage(25.0, 2.1, stats)
		AudioSynth.play("melee", -7.5, randf_range(1.06, 1.18))
		vfx.spawn_slash(pos, dir.angle(), r * 0.90, Color("#7CC6FE") if GameState.is_alt_loadout() else Color("#FF8FAB"), 1.95, 18.0, player, "claw_arc")
		if GameState.is_alt_loadout() and player != null and (player.primary_combo_step % 2 == 1):
			var dart := _acquire_projectile()
			dart.setup_player_proj("volt_dart", pos, dir, 760.0, float(res["dmg"]) * 0.75, 100.0, bool(res["crit"]), 390.0 * area, 3, 0.0, player, 1)
		var cat_hits := _acquire_enemy_buf()
		spatial_grid.query_radius(pos, r, cat_hits)
		for e in cat_hits:
			if e.dead: continue
			var to_e := e.position - pos
			if to_e.length_squared() < 1764.0 or dir.dot(to_e.normalized()) > -0.10:
				_damage_enemy(e, float(res["dmg"]), to_e.normalized(), 190.0, bool(res["crit"]), 0.0, 0.0)
		_release_enemy_buf()
		var sw_props := _acquire_prop_buf()
		prop_grid.query_props_radius(pos, r, sw_props, true)
		for pr in sw_props:
			if is_instance_valid(pr) and not pr.destroyed and dir.dot((pr.position - pos).normalized()) > 0.0:
				_hit_prop(pr, float(res["dmg"]), dir)
		_release_prop_buf()


func execute_hamster_primary(pos: Vector2, dir: Vector2, is_finisher: bool, puff: int, stats: Dictionary) -> void:
	var area := float(stats["area_mult"])
	if is_finisher:
		# 5th-Burst Finisher: Giant Explosive Golden Nut (Alt Loadout fires 3-shell mortar spread!)
		var res := _compute_damage(48.0, 2.0, stats)
		AudioSynth.play("shoot", -6.0, 0.8)
		var nut_offs: Array = [-0.26, 0.0, 0.26] if GameState.is_alt_loadout() else [0.0]
		var nut_dmg := float(res["dmg"]) * (0.72 if GameState.is_alt_loadout() else 1.0)
		for noff in nut_offs:
			var proj := _acquire_projectile()
			proj.setup_player_proj("golden_nut", pos, dir.rotated(float(noff)), 610.0, nut_dmg, 240.0, bool(res["crit"]), 480.0 * area, 1, 0.0, player, 0, 130.0 * area, 0.45)
	else:
		# Balanced 3..5 seed fan barrage (Hero parity: ~95-115 DPS instead of 560 DPS!)
		var count := 3 + (puff / 2)
		var spread := 0.50 + float(count - 3) * 0.14
		AudioSynth.play("shoot", -10.0, randf_range(1.05, 1.30))
		var ricochets := 1 if GameState.has_evolution("evo_hamster_ricochet") else 0
		for i in range(count):
			var frac := 0.0 if count == 1 else (float(i) / float(count - 1) - 0.5)
			var a := dir.angle() + frac * spread
			var res := _compute_damage(14.5, 1.75, stats)
			var proj := _acquire_projectile()
			proj.setup_player_proj("seed", pos, Vector2(cos(a), sin(a)), 690.0, float(res["dmg"]), 95.0, bool(res["crit"]), 430.0 * area, 2, 0.0, player, ricochets)


func execute_capybara_primary(pos: Vector2, dir: Vector2, is_finisher: bool, stats: Dictionary) -> void:
	var area := float(stats["area_mult"])
	var has_triple := GameState.has_evolution("evo_capy_triple_yuzu")
	# Launch 2 (or 3 with Evolution) ricocheting Yuzu Tangerines!
	AudioSynth.play("shoot", -9.0, 0.92)
	var offs: Array = [-0.30, 0.0, 0.30] if has_triple else [-0.22, 0.22]
	var bounces := 5 if has_triple else 3
	for off in offs:
		var res := _compute_damage(19.0, 1.8, stats)
		var proj := _acquire_projectile()
		proj.setup_player_proj("yuzu_bounce", pos, dir.rotated(float(off)), 590.0, float(res["dmg"]), 140.0, bool(res["crit"]), 460.0 * area, 1, 0.0, player, bounces)

	if is_finisher:
		# 3rd-Hit Finisher: Zen Silence Lotus Ripple Wave!
		var r := 205.0 * area
		var res := _compute_damage(40.0, 1.8, stats)
		AudioSynth.play("onsen", -6.0, 1.12)
		add_cam_kick(dir * 5.0)
		vfx.spawn_ground_decal("zen_wave", pos, r * 1.35, 0.78, randf() * TAU, Color.WHITE)
		vfx.spawn_ring(pos, 24.0, r, Color("#7ED9B8"), 7.5, 0.40, true)
		lower_city_db(8.5 if GameState.is_alt_loadout() else 5.5)
		if GameState.is_alt_loadout():
			player.heal(5.0, self)
		if GameState.has_evolution("evo_capy_zen_mirror"):
			var clr_f := _clear_enemy_projectiles_in_radius(pos, r + 40.0)
			if clr_f > 0:
				lower_city_db(minf(12.0, float(clr_f) * 1.5))
			player.heal(6.0, self)
		var cap_hits := _acquire_enemy_buf()
		spatial_grid.query_radius(pos, r, cap_hits)
		for e in cap_hits:
			if not e.dead:
				_damage_enemy(e, float(res["dmg"]), (e.position - pos).normalized(), 260.0, bool(res["crit"]), 0.25, 1.0, false, false, true, "zen")
		_release_enemy_buf()
		var cap_props := _acquire_prop_buf()
		prop_grid.query_props_radius(pos, r, cap_props, true)
		for pr in cap_props:
			if is_instance_valid(pr) and not pr.destroyed:
				_hit_prop(pr, float(res["dmg"]), (pr.position - pos).normalized())
		_release_prop_buf()


# ==============================================================================
# STAMPEDE BUDDY SQUAD SIGNATURE AOE SKILLS!
# ==============================================================================

func execute_buddy_skill(buddy_id: String, origin: Vector2, target_pos: Vector2, dmg: float, level: int, awakened: bool, stats: Dictionary) -> void:
	var area := float(stats["area_mult"])
	var dir := (target_pos - origin).normalized()
	if dir.length() < 0.1:
		dir = Vector2.RIGHT

	match buddy_id:
		"hedgehog":
			# Launches spinning spiky pinball(s) ricocheting cleanly (Hero stays #1 DPS!)
			AudioSynth.play("skill", -8.0, 1.3)
			var balls := 2 if awakened else 1
			for i in range(balls):
				var off := (float(i) - float(balls - 1) * 0.5) * 0.35
				var proj := _acquire_projectile()
				proj.setup_player_proj("hedgehog_ball", origin, dir.rotated(off), 720.0, dmg, 240.0, awakened, 720.0, 1, 0.0, player, 3 + level / 2, 0.0, 0.35)
		"frog":
			# Fires iridescent exploding bubble cluster!
			AudioSynth.play("shoot", -8.0, 0.85)
			var cnt := 4 if awakened else (2 + level / 3)
			for i in range(cnt):
				var a := dir.angle() + randf_range(-0.55, 0.55)
				var proj := _acquire_projectile()
				proj.setup_player_proj("frog_bubble", origin, Vector2(cos(a), sin(a)), randf_range(380.0, 480.0), dmg, 160.0, false, 440.0, 1, 2.2, player, 0, (105.0 if awakened else 82.0) * area, 0.35)
		"bunny":
			# Drops explosive giant carrots onto monster packs!
			AudioSynth.play("spring", -8.0, 1.25)
			var bombs := 4 if awakened else (1 + level / 2)
			for i in range(bombs):
				var tp := target_pos + (Vector2.ZERO if i == 0 else Vector2(randf_range(-130, 130), randf_range(-110, 110)))
				var proj := _acquire_projectile()
				proj.setup_sky_drop("carrot_bomb", tp, dmg, (110.0 if awakened else 90.0) * area)
		"duck":
			# Sweeps wide mint silence tornado wave(s) pushing hordes & slashing dB!
			AudioSynth.play("melee", -7.0, 1.25)
			lower_city_db(5.0 + float(level) * 1.5)
			var gusts := 2 if awakened else 1
			for i in range(gusts):
				var off := (float(i) - float(gusts - 1) * 0.5) * 0.42
				var proj := _acquire_projectile()
				proj.setup_player_proj("duck_gust", origin, dir.rotated(off), 540.0, dmg, 380.0, false, 520.0 * area, 18, 1.2, player)
		"panda":
			# Seismic Taiji Slam around nearest crowd + drops heal snacks! (Awakened: triple concentric Taiji waves!)
			var r := (185.0 if awakened else 135.0) * area
			AudioSynth.play("heavy_hit", -5.5, 0.96)
			add_shake(8.0 if awakened else 6.0)
			vfx.spawn_ground_decal("ground_crack", target_pos, r * 1.25, 0.85, randf() * TAU, Color("#A9F0BE"))
			vfx.spawn_ground_decal("zen_wave", target_pos, r * 1.45, 0.72, randf() * TAU, Color.WHITE)
			vfx.spawn_ring(target_pos, 20.0, r, Color("#7ED9B8"), 8.0, 0.44, true, awakened)
			if awakened:
				vfx.spawn_ring(target_pos, 14.0, r * 0.72, Color("#FFD166"), 6.5, 0.34, false, false)
				vfx.spawn_ring(target_pos, 10.0, r * 1.18, Color("#7CC6FE"), 5.5, 0.52, false, false)
			vfx.spawn_starburst(target_pos, 66.0 if awakened else 58.0, Color("#FFD166"), 10, 0.3)
			var slam_dmg := dmg * (1.20 if awakened else 1.0)
			var p_hits := _acquire_enemy_buf()
			spatial_grid.query_radius(target_pos, r, p_hits)
			for e in p_hits:
				if not e.dead:
					_damage_enemy(e, slam_dmg, (e.position - target_pos).normalized(), 360.0, awakened, 1.0 if awakened else 0.9, 0.0, false, false, false, "buddy:panda")
			_release_enemy_buf()
			var pd_props := _acquire_prop_buf()
			prop_grid.query_props_radius(target_pos, r, pd_props, true)
			for pr in pd_props:
				if is_instance_valid(pr) and not pr.destroyed:
					_hit_prop(pr, slam_dmg, (pr.position - target_pos).normalized())
			_release_prop_buf()
			if awakened or randf() < 0.45:
				_spawn_pickup("snack", target_pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), 0, 0.0, 14.0)
		"fox":
			# Jumping Boba Chain Lightning arcing across 4..8 enemies! (Controlled synergy boost!)
			AudioSynth.play("crit", -8.0, 1.35)
			var fox_dmg := dmg * (1.18 if GameState.has_synergy("bubble_zap") else 1.0)
			var max_jumps := (8 if awakened else (3 + level))
			var visited: Dictionary = {}
			var pts: Array = [origin]
			var cur_p := origin
			for _j in range(max_jumps):
				var nxt := find_nearest_enemy(cur_p, 350.0 * area, visited)
				if nxt == null:
					break
				visited[nxt.get_instance_id()] = true
				pts.append(nxt.position)
				_damage_enemy(nxt, fox_dmg, (nxt.position - cur_p).normalized(), 110.0, awakened, 0.25 if awakened else 0.0, 1.6, false, false, false, "buddy:fox")
				cur_p = nxt.position
			if pts.size() >= 2:
				vfx.spawn_lightning_chain(pts, Color("#C5A3FF") if not awakened else Color("#FFD166"))
				vfx.spawn_vfx_sprite("volt_arc", pts[1], 140.0 if awakened else 108.0, 0.30, randf() * TAU, 2.2, Color.WHITE, 0.48, 1.20, true)


# ==============================================================================
# HERO ACTIVE SKILLS & ULTS CALLBACKS
# ==============================================================================

func handle_shiba_roll_collisions(pos: Vector2, roll_dir: Vector2, hit_map: Dictionary) -> void:
	var stats := GameState.get_stats()
	var dmg := 48.0 * float(stats["damage"]) * (3.0 if player.shiba_tornado_timer > 0.0 else 1.0)
	var r_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, player.radius + 22.0, r_hits)
	for e in r_hits:
		if e.dead or hit_map.has(e.get_instance_id()):
			continue
		hit_map[e.get_instance_id()] = true
		vfx.spawn_starburst(e.position, 44.0, Color("#FF9E5E"), 8, 0.24)
		_damage_enemy(e, dmg, (e.position - pos).normalized(), 480.0, true, 0.95, 0.0, false, false, true, "skill")
		add_shake(5.0)
		add_hitstop(0.022)
	_release_enemy_buf()
	var roll_props := _acquire_prop_buf()
	prop_grid.query_props_radius(pos, player.radius + 24.0, roll_props, true)
	for pr in roll_props:
		if not is_instance_valid(pr) or pr.destroyed or pr.prop_type in ["spring", "onsen", "planter"] or hit_map.has(pr.get_instance_id()):
			continue
		hit_map[pr.get_instance_id()] = true
		if pr.prop_type in ["bike", "taxi"]:
			vfx.spawn_starburst(pr.position, 60.0, Color("#7ED9B8"), 10, 0.28)
			_launch_vehicle_prop(pr, roll_dir, 2.5)
		elif pr.prop_type == "cherry_tree":
			_trigger_cherry_tree(pr)
		else:
			_hit_prop(pr, 160.0, roll_dir)
	_release_prop_buf()


func trigger_shiba_tornado_pulse(pos: Vector2) -> void:
	var stats := GameState.get_stats()
	var has_vortex := GameState.has_evolution("evo_shiba_vortex_pull")
	var r := (250.0 if has_vortex else 210.0) * float(stats["area_mult"])
	var dmg := (10.0 if has_vortex else 7.0) * float(stats["damage"])
	vfx.spawn_ring(pos, 32.0, r, Color("#FFD166"), 6.0, 0.24)
	vfx.spawn_vortex_debris(pos)
	var t_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, r, t_hits)
	for e in t_hits:
		if not e.dead:
			var pull_dir := (pos - e.position).normalized() if has_vortex else (e.position - pos).normalized().rotated(PI * 0.56)
			var kb := 240.0 if has_vortex else 150.0
			var v_crit := randf() < 0.28 if has_vortex else false
			var v_tag := "blast" if has_vortex else ""
			_damage_enemy(e, dmg, pull_dir, kb, v_crit, 0.24, 0.0, true, false, false, v_tag)
	_release_enemy_buf()
	var tor_props := _acquire_prop_buf()
	prop_grid.query_props_radius(pos, r + (55.0 if has_vortex else 0.0), tor_props, false)
	for pr in tor_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["bike", "taxi"] and not pr.slide_active:
			_launch_vehicle_prop(pr, (pr.position - pos).normalized(), 3.0 if has_vortex else 2.4)
	_release_prop_buf()


func trigger_cat_box_exit_claws(pos: Vector2, dir: Vector2) -> void:
	var stats := GameState.get_stats()
	var r := 195.0 * float(stats["area_mult"])
	var dmg := 68.0 * float(stats["damage"])
	if player != null:
		player.invuln_timer = maxf(player.invuln_timer, 0.40)
	AudioSynth.play("heavy_hit", -4.5, 1.15)
	AudioSynth.play("crit", -4.5, 1.05)
	add_shake(8.5)
	add_cam_kick(dir * 10.0)
	add_hitstop(0.034)
	vfx.spawn_vfx_sprite("hit_flash", pos + dir * 68.0, 165.0, 0.22, dir.angle(), 0.0, Color("#FF8FAB"), 0.50, 1.22, true)
	vfx.spawn_hit_sparks(pos + dir * 55.0, dir, Color("#FF7AA2"), 10, true)
	for offset: float in [-0.38, 0.0, 0.38]:
		var a: float = dir.angle() + offset
		vfx.spawn_slash(pos, a, r * 0.96, Color("#FF7AA2"), 1.35, 22.0, player, "claw_arc")
	var hit_cnt := 0
	var has_shadow_reset := GameState.has_evolution("evo_cat_shadow_reset")
	var c_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, r, c_hits)
	for e in c_hits:
		if not e.dead and dir.dot((e.position - pos).normalized()) > -0.1:
			hit_cnt += 1
			if has_shadow_reset:
				e.apply_status("shock", 1, 4.5)
			_damage_enemy(e, dmg, (e.position - pos).normalized(), 340.0, true, 0.55, 0.0, false, false, true, "skill")
	_release_enemy_buf()
	if hit_cnt >= 1 and player != null:
		player.heal(4.0, self)
		player.shield = minf(20.0, player.shield + 6.0)
	if has_shadow_reset and hit_cnt >= 3:
		player.skill_cooldown *= 0.60
		player.cat_shadow_buff_timer = 3.0
		player.momentum = 1.0
		vfx.spawn_text(pos + Vector2(0, -68), I18n.t("⚡ 疾影刷新！冷却-40% 暴击↑!", "⚡ Shadow Reset! CD -40% Crit↑!"), Color("#C5A3FF"), 17, 1.0, true)


func spawn_cat_fish_meteor(center: Vector2) -> void:
	var stats := GameState.get_stats()
	var target := center + Vector2(randf_range(-380, 380), randf_range(-270, 270))
	if _enemies.size() > 0 and randf() < 0.90:
		var pick: NoiseEnemy = _enemies[randi() % _enemies.size()]
		if is_instance_valid(pick) and not pick.dead and pick.position.distance_to(center) < 620.0:
			target = pick.position + Vector2(randf_range(-18, 18), randf_range(-18, 18))
	var proj := _acquire_projectile()
	proj.setup_sky_drop("fish_meteor", target, 40.0 * float(stats["damage"]), 96.0 * float(stats["area_mult"]))


func handle_hamster_ball_collisions(pos: Vector2, vel: Vector2, hit_map: Dictionary) -> void:
	var stats := GameState.get_stats()
	var has_mega := GameState.has_evolution("evo_hamster_mega_ball")
	var dmg := (55.0 if has_mega else 38.0) * float(stats["damage"])
	var h_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, player.radius + 20.0, h_hits)
	for e in h_hits:
		if e.dead or hit_map.has(e.get_instance_id()):
			continue
		hit_map[e.get_instance_id()] = true
		vfx.spawn_starburst(e.position, 38.0, Color("#7CC6FE"), 7, 0.22)
		_damage_enemy(e, dmg, vel.normalized(), 320.0, has_mega, 0.4, 0.0, false, false, false, "volt" if has_mega else "skill")
		if has_mega and player.hamster_ball_bonus_used < 0.80:
			var add_t := minf(0.12, 0.80 - player.hamster_ball_bonus_used)
			player.hamster_ball_bonus_used += add_t
			player.hamster_ball_timer += add_t
	_release_enemy_buf()
	var hb_props := _acquire_prop_buf()
	prop_grid.query_props_radius(pos, 52.0, hb_props, false)
	for pr in hb_props:
		if is_instance_valid(pr) and not pr.destroyed and pr.prop_type in ["bike", "taxi"] and not pr.slide_active:
			_launch_vehicle_prop(pr, vel.normalized(), 1.5)
	_release_prop_buf()


func spawn_hamster_bounce_seeds(pos: Vector2, count: int) -> void:
	var stats := GameState.get_stats()
	var dmg := 22.0 * float(stats["damage"])
	var ring_tag := "blast" if GameState.has_evolution("evo_hamster_auto_ring") else ""
	vfx.spawn_ring(pos, 16.0, 82.0, Color("#FFE082"), 5.0, 0.28)
	for i in range(count):
		var a := float(i) / float(count) * TAU
		var proj := _acquire_projectile()
		proj.setup_player_proj("seed", pos, Vector2(cos(a), sin(a)), 650.0, dmg, 110.0, false, 400.0, 2)
		proj.source_tag = ring_tag


func fire_hamster_gatling_volley(pos: Vector2, base_angle: float) -> void:
	var stats := GameState.get_stats()
	var dmg := (14.5 + player.hamster_cheek_puff * 1.8) * float(stats["damage"])
	AudioSynth.play("shoot", -13.0, randf_range(1.15, 1.48))
	for i in range(4):
		var a := base_angle + float(i) * (TAU / 4.0)
		var proj := _acquire_projectile()
		proj.setup_player_proj("water" if i % 2 == 1 else "seed", pos, Vector2(cos(a), sin(a)), 710.0, dmg, 65.0, randf() < 0.22, 460.0, 2)
		proj.from_ult = true


func clear_enemy_projectiles_in_radius(pos: Vector2, r: float, fx_col: Color = Color("#7ED9B8"), spawn_fx: bool = true, full_screen: bool = false) -> int:
	# Re-entrancy safe: mark projectiles dead here and let _step_projectiles compact/free them in one pass!
	var cleared := 0
	var r2 := r * r
	for proj in _projectiles:
		if not is_instance_valid(proj) or proj.dead:
			continue
		if proj.is_enemy and (full_screen or proj.position.distance_squared_to(pos) <= r2):
			if spawn_fx:
				vfx.spawn_pop_cloud(proj.position, fx_col, 4)
			proj.dead = true
			cleared += 1
	return cleared


func _clear_enemy_projectiles_in_radius(pos: Vector2, r: float) -> int:
	return clear_enemy_projectiles_in_radius(pos, r, Color("#7ED9B8"), true, false)


func trigger_capybara_yuzu_ping(pos: Vector2) -> void:
	AudioSynth.play("bike_bell", -5.0, 0.85)
	vfx.spawn_ring(pos, 18.0, 200.0, Color("#FFA822"), 6.5, 0.38, true, true)
	vfx.spawn_text(pos + Vector2(0, -54), I18n.t("🍊 叮！保持安静", "🍊 Ding! Quiet please"), Color("#FFA822"), 18, 0.95, true)
	lower_city_db(14.0)
	if GameState.has_evolution("evo_capy_zen_mirror"):
		var clr_p := _clear_enemy_projectiles_in_radius(pos, 260.0)
		if clr_p > 0:
			lower_city_db(minf(12.0, float(clr_p) * 1.5))
		player.heal(6.0, self)
	var yp_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, 200.0, yp_hits)
	for e in yp_hits:
		if not e.dead:
			_damage_enemy(e, 28.0 * float(GameState.get_stats()["damage"]), (e.position - pos).normalized(), 400.0, false, 0.6, 0.0, false, false, false, "zen")
	_release_enemy_buf()


func trigger_capybara_mega_yuzu_slam(pos: Vector2) -> void:
	var stats := GameState.get_stats()
	var r := 520.0 * float(stats["area_mult"])
	AudioSynth.play("ult", -2.0, 0.85)
	add_shake(16.0)
	add_hitstop(0.055)
	vfx.spawn_starburst(pos, 110.0, Color("#FFA822"), 14, 0.45)
	vfx.spawn_ring(pos, 26.0, r, Color("#FFA822"), 12.0, 0.68, true, true)
	vfx.spawn_ring(pos, 20.0, r * 0.82, Color("#7ED9B8"), 8.0, 0.56, false, true)
	vfx.spawn_breeze_leaves(pos, 30)
	vfx.spawn_text(pos + Vector2(0, -70), I18n.t("🍊 绝对静音曼陀罗波!!", "🍊 Giant Yuzu Mandala!!"), Color("#FFA822"), 23, 1.4, true)
	lower_city_db(45.0)

	clear_enemy_projectiles_in_radius(pos, r, Color("#7ED9B8"), true, true)

	var dmg := 170.0 * float(stats["damage"])
	vfx.spawn_ground_decal("zen_wave", pos, r * 1.25, 1.10, randf() * TAU, Color.WHITE)
	vfx.spawn_ground_decal("ground_crack", pos, r * 0.75, 1.00, randf() * TAU, Color("#FFD166"))
	vfx.spawn_vfx_sprite("mandala", pos, r * 1.25, 0.85, 0.0, 0.7, Color.WHITE, 0.35, 1.18, true)
	var m_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, r, m_hits)
	for e in m_hits:
		if not e.dead:
			_damage_enemy(e, dmg, (e.position - pos).normalized(), 520.0, true, 2.4, 2.0, true)
	_release_enemy_buf()


func trigger_spring_slam(pos: Vector2) -> void:
	AudioSynth.play("heavy_hit", -4.0, 0.90)
	add_shake(9.5)
	add_hitstop(0.034)
	var r := 190.0 * float(GameState.get_stats()["area_mult"])
	vfx.spawn_ground_decal("ground_crack", pos, r * 1.15, 0.90, randf() * TAU, Color("#C5A3FF"))
	vfx.spawn_vfx_sprite("hit_flash", pos, 180.0, 0.22, randf() * TAU, 0.0, Color("#C5A3FF"), 0.5, 1.25, true)
	vfx.spawn_hit_sparks(pos, Vector2.UP, Color("#C5A3FF"), 10, true)
	vfx.spawn_ring(pos, 18.0, r, Color("#C5A3FF"), 8.0, 0.40, true)
	vfx.spawn_text(pos + Vector2(0, -48), I18n.t("咚！落地震飞怪潮！", "SLAM! Shockwave Stun!"), Color("#C5A3FF"), 18, 0.9)
	var dmg := 44.0 * float(GameState.get_stats()["damage"])
	var sp_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, r, sp_hits)
	for e in sp_hits:
		if not e.dead:
			_damage_enemy(e, dmg, (e.position - pos).normalized(), 380.0, true, 1.4, 0.0, false, false, false, "prop:blast")
	_release_enemy_buf()


func trigger_scooter_honk(pos: Vector2) -> void:
	vfx.spawn_ring(pos, 10.0, 58.0, Color("#FFD166"), 3.5, 0.28)
	vfx.spawn_text(pos + Vector2(0, -34), I18n.t("哔哔!", "BEEP!"), Color("#FFD166"), 14, 0.55)
	raise_city_db(2.2)


func trigger_speaker_buff_pulse(pos: Vector2, r: float) -> void:
	vfx.spawn_ring(pos, 16.0, r, Color("#B983FF"), 4.0, 0.35)
	raise_city_db(1.8)
	var sb_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pos, r, sb_hits)
	for e in sb_hits:
		if not e.dead and e.enemy_type != "speaker":
			e.speed_buff_timer = 1.5
	_release_enemy_buf()


func spawn_enemy_soundwave(pos: Vector2, dir: Vector2, speed: float, dmg: float, r: float) -> void:
	var proj := _acquire_projectile()
	proj.setup_enemy_soundwave(pos, dir, speed, dmg, r)
	raise_city_db(1.6)


func spawn_enemy_floor_hazard(pos: Vector2, r: float, dur: float, dmg: float, label: String, col: Color) -> void:
	if _enemy_hazards.size() >= 14:
		_enemy_hazards.pop_front()
	_enemy_hazards.append({
		"pos": pos,
		"radius": r,
		"timer": dur,
		"max_time": dur,
		"dmg": dmg,
		"label": label,
		"color": col,
	})


func trigger_floor_hazard_boom(pos: Vector2, r: float, dmg: float, label: String, col: Color) -> void:
	AudioSynth.play("boss_boom", -5.0, 1.05)
	add_shake(8.0)
	vfx.spawn_ring(pos, 15.0, r, col, 7.5, 0.40, true)
	vfx.spawn_starburst(pos, r * 0.55, col, 8, 0.25)
	vfx.spawn_text(pos + Vector2(0, -22), label, col, 18, 0.72)
	raise_city_db(3.5)
	if player.position.distance_to(pos) <= r + player.radius * 0.7:
		if player.take_damage(dmg, (player.position - pos).normalized(), self):
			_on_player_died()


func spawn_enemy_note(pos: Vector2) -> void:
	vfx.spawn_noise_note(pos)


func spawn_quip(pos: Vector2, text: String) -> void:
	vfx.spawn_text(pos, text, UITheme.TEXT_MAIN, 14, 1.45, true)


func spawn_heal_text(pos: Vector2, text: String) -> void:
	vfx.spawn_text(pos, text, Color("#4FB894"), 18, 0.75)


func spawn_damage_taken_text(pos: Vector2, text: String) -> void:
	vfx.spawn_text(pos, text, Color("#FF5964"), 20, 0.85)


func add_shake(amount: float) -> void:
	var scale := float(SaveManager.get_setting("shake_scale", 1.0)) if SaveManager != null else 1.0
	if scale <= 0.01:
		return
	_shake_amp = maxf(_shake_amp, amount * scale)


# ==============================================================================
# ENTITY UPDATES & COLLISIONS
# ==============================================================================

func _damage_enemy(e: NoiseEnemy, dmg: float, kb_dir: Vector2, kb_force: float, is_crit: bool, stun_sec: float, slow_sec: float, from_ult: bool = false, is_proc: bool = false, is_finisher: bool = false, source_tag: String = "") -> void:
	if e.dead:
		return
	var final_dmg := dmg
	if e.is_boss or e.is_elite:
		final_dmg *= float(GameState.get_stats().get("boss_dmg_mult", 1.0))
	# Milestone C1: Construction Barrier Enemy blocks 65% frontal damage unless flanked, stunned, or smashed by vehicles/props!
	if e.enemy_type == "barrier" and e.stun_timer <= 0.0 and not (source_tag == "vehicle" or source_tag == "prop" or source_tag.begins_with("prop:")):
		if kb_dir.length_squared() > 0.01 and kb_dir.normalized().dot(e.shield_front_dir) < -0.35:
			final_dmg *= 0.35
			if _shield_hint_cd <= 0.0:
				_shield_hint_cd = 1.6
				vfx.spawn_ring(e.position + e.shield_front_dir * e.radius, 10.0, 42.0, Color("#7CC6FE"), 4.0, 0.22)
				vfx.spawn_text(e.position + Vector2(0, -34), I18n.t("🛡️ 正面盾挡! 绕背/打晕/撞车破防!", "🛡️ Shielded! Flank / Stun / Kick Bike!"), Color("#4FA3E8"), 13, 0.95, true)
	if e.has_status("shock"):
		var ov_rk := GameState.get_upgrade_rank("bd_volt_overload")
		if ov_rk > 0:
			final_dmg *= (1.04 + float(ov_rk) * 0.10) # +14% / +24% / +34% by rank!
	var died := e.take_damage(final_dmg, kb_dir, kb_force, stun_sec, slow_sec)
	# Track real damage attribution for Post-Run ResultScreen Breakdown!
	if is_proc:
		GameState.record_damage("fusions", final_dmg)
	elif source_tag == "vehicle" or source_tag == "prop" or source_tag.begins_with("prop:"):
		GameState.record_damage("props", final_dmg)
	elif source_tag.begins_with("buddy:"):
		GameState.record_damage("buddy", final_dmg, source_tag.substr(6))
	else:
		GameState.record_damage("hero", final_dmg)
	var show_nums := bool(SaveManager.get_setting("show_damage_numbers", true)) if SaveManager != null else true
	var spark_dir := kb_dir if kb_dir.length_squared() > 0.01 else (e.position - player.position).normalized()
	if is_crit:
		AudioSynth.play("crit", -7.5, randf_range(0.96, 1.08))
		if _crit_vfx_cd <= 0.0:
			_crit_vfx_cd = 0.045
			vfx.spawn_vfx_sprite("hit_flash", e.position, 108.0 if is_finisher else 84.0, 0.16, randf() * TAU, 0.0, Color.WHITE, 0.55, 1.18, true)
			vfx.spawn_hit_sparks(e.position, spark_dir, Color("#FFD166"), 7 if is_finisher else 5, is_finisher)
			add_cam_kick(spark_dir * (4.5 if is_finisher else 2.5))
		if show_nums:
			if randf() < 0.32:
				var word: String = I18n.tx(DataCatalog.COMIC_CRIT_WORDS[randi() % DataCatalog.COMIC_CRIT_WORDS.size()])
				vfx.spawn_text(e.position + Vector2(0, -30), "%s %d" % [word, int(round(final_dmg))], Color("#FFD166"), 21, 0.64)
			else:
				vfx.spawn_text(e.position + Vector2(0, -28), "%d!" % int(round(final_dmg)), Color("#FFB703"), 20, 0.54)
	else:
		if is_finisher:
			AudioSynth.play("heavy_hit", -6.5, randf_range(0.95, 1.06))
			add_cam_kick(spark_dir * 4.0)
		else:
			AudioSynth.play("hit", -9.5, randf_range(0.94, 1.08))
		if _hit_spark_cd <= 0.0:
			_hit_spark_cd = 0.028
			vfx.spawn_hit_sparks(e.position, spark_dir, Color("#FFF3CC") if not is_finisher else Color("#FF9E5E"), 4 if not is_finisher else 6, is_finisher)
		if show_nums:
			if randf() < 0.14:
				var word: String = I18n.tx(DataCatalog.COMIC_HIT_WORDS[randi() % DataCatalog.COMIC_HIT_WORDS.size()])
				vfx.spawn_text(e.position + Vector2(0, -24), word, Color("#FFFDF8"), 16, 0.44)
			elif randf() < 0.55:
				vfx.spawn_text(e.position + Vector2(0, -22), "%d" % int(round(final_dmg)), Color("#FFFDF8"), 15, 0.38)

	if not is_proc:
		var clean_tag := source_tag.substr(5) if source_tag.begins_with("prop:") else ("zen" if source_tag in ["buddy:panda", "buddy:duck"] else ("volt" if source_tag in ["buddy:fox", "buddy:frog"] else ("blast" if source_tag in ["buddy:bunny", "buddy:hedgehog"] else source_tag)))
		build_engine.on_enemy_hit(self, e, final_dmg, is_crit, is_finisher, false, clean_tag)

	if died:
		_on_enemy_killed(e, from_ult, is_proc)


func _on_enemy_killed(e: NoiseEnemy, from_ult: bool = false, is_proc: bool = false) -> void:
	GameState.total_kills += 1
	if SaveManager != null:
		SaveManager.record_enemy_kill(e.enemy_type)
	register_combo(e.position)
	if not from_ult:
		var db_mult := 1.40 if city_db >= BalanceConfig.DB_FEVER_THRESHOLD else 1.0
		player.add_rage(BalanceConfig.RAGE_PER_NORMAL_KILL, db_mult, "kill")
	lower_city_db(1.4 if not e.is_boss else 35.0)
	if e.guarded_tower != null and is_instance_valid(e.guarded_tower):
		var gt := e.guarded_tower as ArenaProp
		if gt != null and not gt.destroyed and gt.prop_type == "noise_tower":
			break_tower_shield(gt, I18n.t("👑 击杀护卫！基站声波护盾瓦解!!", "👑 Guard Defeated! Tower Shield Broken!!"), false)
	build_engine.on_enemy_killed(self, e, is_proc)
	AudioSynth.play("enemy_pop", -7.5, randf_range(0.92, 1.15))
	vfx.spawn_pop_cloud(e.position, Color("#FF9EB5") if (e.is_boss or e.is_elite) else Color("#FFFDF8"), 12 if e.is_boss else (9 if e.is_elite else 6))
	_frame_kills += 1
	if _frame_kills == 3 and not e.is_boss:
		# Juicy multi-kill micro-hitstop + subtle punch when cleaving 3+ foes in one blow!
		add_hitstop(0.024)
		add_shake(4.5)

	if e.is_boss:
		add_hitstop(0.06)
		add_shake(16.0)
		vfx.spawn_starburst(e.position, 110.0, Color("#FFD166"), 14, 0.5)
		if e.is_mid_boss:
			_mid_boss_ref = null
			swarm_director.on_boss_ended()
			var mid_defeat := I18n.t("🏗️ 中段Boss 疯狂塔吊工长击溃!! 史诗宝箱 + 第2幕补给车抵达!!", "🏗️ Mad Crane Defeated!! Epic Chest + Act 2 Supply Van!!") if e.enemy_type == "boss_crane" else I18n.t("🚜 中段Boss 压路机工头击溃!! 史诗宝箱 + 第2幕补给车抵达!!", "🚜 Steamroller Defeated!! Epic Chest + Act 2 Supply Van!!")
			vfx.spawn_text(e.position + Vector2(0, -56), mid_defeat, Color("#FFB703"), 22, 2.2, true)
			_spawn_pickup("chest", e.position, 0, 20.0, 0.0)
			_spawn_pickup("magnet", e.position + Vector2(42, 0), 0, 0.0, 0.0)
			for ci in range(6):
				_spawn_pickup("coin", e.position + Vector2(randf_range(-52, 52), randf_range(-52, 52)), 6, 0.0, 0.0)
			var van_pos := e.position + Vector2(115.0, -30.0)
			_spawn_prop("supply_van", van_pos)
			vfx.spawn_ring(van_pos, 20.0, 155.0, Color("#64C987"), 7.0, 0.50, true)
			return
		var defeat_msg := I18n.t("📻 低音炮之王彻底哑火!!", "📻 King Boombox Silenced!!")
		if e.enemy_type == "boss_roller":
			defeat_msg = I18n.t("🚜 暴走压路机彻底熄火!!", "🚜 Steamroller Shut Down!!")
		elif e.enemy_type == "boss_crane":
			defeat_msg = I18n.t("🏗️ 疯狂塔吊彻底停机!!", "🏗️ Mad Crane Dismantled!!")
		elif e.enemy_type == "boss_subway":
			defeat_msg = I18n.t("🚇 早高峰地铁紧急停运!!", "🚇 Express Subway Halted!!")
		if e == _boss_ref:
			_boss_ref = null
		vfx.spawn_text(e.position + Vector2(0, -48), defeat_msg, Color("#FFB703"), 24, 1.5, true)
		return

	if e.enemy_type == "dancer_speaker" and e.tether_targets.size() > 0:
		# Killing the lead dancer speaker stuns all tethered allies!
		for ti in range(e.tether_targets.size()):
			var ally := e.tether_targets[ti]
			var expected_gen := e.tether_gens[ti] if ti < e.tether_gens.size() else -1
			if ally != null and is_instance_valid(ally) and not ally.dead and (expected_gen < 0 or ally.spawn_gen == expected_gen):
				ally.stun_timer = maxf(ally.stun_timer, 1.5)
				ally.speed_buff_timer = 0.0
		e.tether_targets.clear()
		e.tether_gens.clear()
		vfx.spawn_ring(e.position, 16.0, 175.0, Color("#FF8FAB"), 6.0, 0.35)
		vfx.spawn_text(e.position + Vector2(0, -34), I18n.t("🪩 领舞中断! 连线怪群晕眩!", "🪩 Lead Disrupted! Tethered Foes Stunned!"), Color("#FF8FAB"), 15, 0.95, true)

	if e.enemy_type == "sprinkler":
		# Destroying Morning Sprinkler bursts a cooling water splash lowering dB & chilling nearby enemies!
		lower_city_db(8.0)
		AudioSynth.play("splash", -5.0, 1.05)
		vfx.spawn_ring(e.position, 20.0, 210.0, Color("#7CC6FE"), 8.0, 0.45, true)
		vfx.spawn_text(e.position + Vector2(0, -36), I18n.t("💦 洒水车爆裂！冰凉水浪 -8 dB!!", "💦 Sprinkler Burst! Cool Wave -8 dB!!"), Color("#4FA3E8"), 16, 1.0, true)
		var splash_targets := _acquire_enemy_buf()
		spatial_grid.query_radius(e.position, 210.0, splash_targets)
		for se in splash_targets:
			if se != e and not se.dead:
				_damage_enemy(se, 24.0 * float(GameState.get_stats()["damage"]), (se.position - e.position).normalized(), 240.0, false, 0.0, 2.5, false, true)
		_release_enemy_buf()

	if e.enemy_type == "coffee" and _enemies.size() < BalanceConfig.CAP_MAX_ENEMIES:
		var diff := _get_difficulty()
		for offset in [Vector2(-22, 0), Vector2(22, 0)]:
			var mini := _spawn_enemy("alarm", e.position + offset, diff * 0.65)
			mini.xp_drop = 1.5

	if e.is_elite:
		GameState.elites_killed += 1
		add_hitstop(0.03)
		vfx.spawn_starburst(e.position, 64.0, Color("#B983FF"), 10, 0.35)
		vfx.spawn_text(e.position + Vector2(0, -40), I18n.t("👑 精英击破！掉落大宝藏！", "👑 Elite Down! Big Loot Drop!"), Color("#FFD166"), 19, 1.1, true)
		_spawn_pickup("magnet" if randf() < 0.55 else "chest", e.position, 0, 12.0, 0.0)
		_spawn_pickup("big_bubble", e.position + Vector2(18, 0), 0, 12.0, 0.0)
		_spawn_pickup("coin", e.position + Vector2(-18, 6), 8, 0.0, 0.0)
	else:
		_spawn_pickup("bubble", e.position, 0, e.xp_drop, 0.0)
		if randf() < (0.09 if e.is_fodder else 0.16):
			_spawn_pickup("coin", e.position + Vector2(-10, -4), 2, 0.0, 0.0)
		if randf() < 0.055:
			_spawn_pickup("snack", e.position + Vector2(10, 0), 0, 0.0, 14.0)


func _spawn_pickup(kind: String, pos: Vector2, c_val: int, x_val: float, h_val: float) -> void:
	# Cap active ground pickups at MAX_GROUND_PICKUPS without dropping important chest/magnet drops!
	if (kind == "bubble" or kind == "big_bubble") and _pickups.size() >= BalanceConfig.MAX_GROUND_PICKUPS:
		var fallback_bubble: PickupItem = null
		for existing in _pickups:
			if not is_instance_valid(existing):
				continue
			if existing.kind == "bubble" or existing.kind == "big_bubble":
				if fallback_bubble == null:
					fallback_bubble = existing
				if existing.position.distance_squared_to(pos) < 90000.0:
					existing.xp_value += x_val
					existing.kind = "big_bubble"
					return
		# Fallback: merge into oldest valid bubble
		if fallback_bubble != null:
			fallback_bubble.xp_value += x_val
			fallback_bubble.kind = "big_bubble"
			return
	if kind == "coin" and _pickups.size() >= BalanceConfig.MAX_GROUND_PICKUPS:
		var fallback_coin: PickupItem = null
		for existing in _pickups:
			if not is_instance_valid(existing):
				continue
			if existing.kind == "coin":
				if fallback_coin == null:
					fallback_coin = existing
				if existing.position.distance_squared_to(pos) < 90000.0:
					existing.coin_value += c_val
					return
		if fallback_coin != null:
			fallback_coin.coin_value += c_val
			return
	while _pickups.size() >= BalanceConfig.MAX_GROUND_PICKUPS:
		var evict_idx := -1
		for i in range(_pickups.size()):
			if not is_instance_valid(_pickups[i]):
				evict_idx = i
				break
		if evict_idx < 0:
			for i in range(_pickups.size()):
				var ex := _pickups[i]
				if is_instance_valid(ex) and (ex.kind == "coin" or ex.kind == "snack" or ex.kind == "fish"):
					evict_idx = i
					break
		if evict_idx < 0 and (kind == "chest" or kind == "magnet"):
			for i in range(_pickups.size()):
				var ex := _pickups[i]
				if is_instance_valid(ex) and ex.kind != "chest" and ex.kind != "magnet":
					evict_idx = i
					break
		if evict_idx < 0:
			if kind == "chest" or kind == "magnet":
				break
			return
		var ev_pk := _pickups[evict_idx]
		if is_instance_valid(ev_pk):
			_release_pickup(ev_pk)
		var last := _pickups.size() - 1
		if evict_idx < last:
			_pickups[evict_idx] = _pickups[last]
		_pickups.pop_back()
	var pk: PickupItem = null
	while not _pickup_pool.is_empty():
		var cand: Variant = _pickup_pool.pop_front()
		if is_instance_valid(cand):
			pk = cand as PickupItem
			break
	if pk == null:
		pk = PickupItem.new()
		_entities_root.add_child(pk)
	pk.setup(kind, pos, c_val, x_val, h_val)
	_pickups.append(pk)


func _hit_prop(pr: ArenaProp, dmg: float, hit_dir: Vector2) -> void:
	if pr.destroyed:
		return
	if pr.prop_type in ["bike", "taxi"]:
		_launch_vehicle_prop(pr, hit_dir, 1.0)
		return
	if pr.prop_type == "cherry_tree":
		_trigger_cherry_tree(pr)
		return
	var was_shielded := (pr.prop_type == "noise_tower" and pr.shield_active)
	var eff_dmg := dmg * (float(GameState.get_stats().get("boss_dmg_mult", 1.0)) if pr.prop_type == "noise_tower" else 1.0)
	var broken := pr.take_damage(eff_dmg)
	if was_shielded and not broken and _shield_hint_cd <= 0.0:
		_shield_hint_cd = 1.6
		vfx.spawn_ring(pr.position, 44.0, 88.0, Color("#7CC6FE"), 4.5, 0.28)
		vfx.spawn_text(pr.position + Vector2(0, -68), I18n.t("🛡️ 护盾减伤70%! 撞车 / 降噪≤50dB / 杀护卫破盾!", "🛡️ 70% Shield! Kick Vehicle / ≤50dB / Kill Guard!"), Color("#4FA3E8"), 14, 1.15, true)
	if broken:
		GameState.props_triggered += 1
		if GameState.props_triggered >= 15 and SaveManager != null:
			SaveManager.try_unlock_achievement("props_15")
		register_combo(pr.position)
		player.add_rage(BalanceConfig.RAGE_PER_PROP_BREAK, 1.0, "prop")
		player.on_prop_broken(self)
		match pr.prop_type:
			"box":
				AudioSynth.play("enemy_pop", -6.0, 0.85)
				vfx.spawn_pop_cloud(pr.position, Color("#E8B982"), 12)
				vfx.spawn_starburst(pr.position, 40.0, Color("#FFD166"), 8, 0.25)
				vfx.spawn_text(pr.position + Vector2(0, -32), I18n.t("📦 拆箱爆补给!", "📦 Box Loot!"), Color("#FFD166"), 17, 0.85)
				_spawn_pickup("big_bubble", pr.position, 0, 10.0, 0.0)
				_spawn_pickup("snack", pr.position + Vector2(14, -6), 0, 0.0, 18.0)
				_spawn_pickup("coin", pr.position + Vector2(0, 14), 4, 0.0, 0.0)
				if randf() < 0.22:
					_spawn_pickup("magnet", pr.position + Vector2(-14, 8), 0, 0.0, 0.0)
				if GameState.animal_id == "cat":
					_spawn_pickup("fish", pr.position + Vector2(-14, 6), 0, 8.0, 14.0)
					_spawn_pickup("fish", pr.position + Vector2(14, 10), 0, 8.0, 14.0)
			"hydrant":
				AudioSynth.play("splash", -4.0)
				add_shake(8.0)
				add_hitstop(0.025)
				vfx.spawn_ring(pr.position, 18.0, 230.0, Color("#7CC6FE"), 10.0, 0.50, true)
				vfx.spawn_puddle(pr.position, 155.0, 5.5)
				vfx.spawn_text(pr.position + Vector2(0, -38), I18n.t("💦 高压水柱清场降噪!", "💦 Hydro Jet! Noise Down!"), Color("#4FA3E8"), 19, 1.1, true)
				lower_city_db(18.0)
				player.hydrant_buff_timer = 5.0
				var stats := GameState.get_stats()
				var hdmg := 42.0 * float(stats["damage"]) * float(stats["prop_damage"])
				var hy_hits := _acquire_enemy_buf()
				spatial_grid.query_radius(pr.position, 230.0, hy_hits)
				for e in hy_hits:
					if not e.dead:
						_damage_enemy(e, hdmg, (e.position - pr.position).normalized(), 480.0, false, 0.55, 3.2, false, false, false, "prop:zen")
				_release_enemy_buf()
			"noise_tower":
				_on_noise_tower_destroyed(pr)


func _compute_vehicle_kick_dir(pr: ArenaProp) -> Dictionary:
	var frame := Engine.get_process_frames()
	if pr._kick_cache_frame == frame and pr._kick_cache_tver == _tower_cache_version and pr._kick_cache_ppos == player.position:
		var st: Variant = pr._kick_cache_res.get("snapped_tower")
		if st == null or (is_instance_valid(st) and not (st as ArenaProp).destroyed):
			return pr._kick_cache_res

	var raw_dir := pr.position - player.position
	if raw_dir.length_squared() < 0.01:
		raw_dir = player.last_move_dir
	else:
		raw_dir = raw_dir.normalized()

	var best_tower: ArenaProp = null
	var best_score := -1.0
	for tpr in _active_towers:
		if not is_instance_valid(tpr) or tpr.destroyed:
			continue
		var to_t := tpr.position - pr.position
		var d2 := to_t.length_squared()
		if d2 < 100.0 or d2 > 520.0 * 520.0:
			continue
		var tdir := to_t / sqrt(d2)
		var align := raw_dir.dot(tdir)
		# ±38 deg smart magnetic aim-assist toward active Noise Tower!
		if align >= 0.788:
			var score := align + (0.25 if tpr.shield_active else 0.0)
			if score > best_score:
				best_score = score
				best_tower = tpr

	pr._kick_cache_frame = frame
	pr._kick_cache_tver = _tower_cache_version
	pr._kick_cache_ppos = player.position
	if best_tower != null:
		pr._kick_cache_res["dir"] = (best_tower.position - pr.position).normalized()
		pr._kick_cache_res["snapped_tower"] = best_tower
	else:
		pr._kick_cache_res["dir"] = raw_dir
		pr._kick_cache_res["snapped_tower"] = null
	return pr._kick_cache_res


func _launch_vehicle_prop(pr: ArenaProp, dir: Vector2, force_mult: float) -> void:
	if pr.slide_active:
		return
	GameState.props_triggered += 1
	register_combo(pr.position)
	var stats := GameState.get_stats()
	var shiba_bonus := 2.2 if GameState.animal_id == "shiba" else 1.0
	var spd := 680.0 if pr.prop_type == "taxi" else 620.0
	pr.launch_slide(dir, spd * minf(1.35, force_mult), force_mult * shiba_bonus * float(stats["prop_damage"]))
	AudioSynth.play("bike_bell", -4.0, 0.78 if pr.prop_type == "taxi" else 1.0)
	vfx.spawn_starburst(pr.position, 50.0, Color("#FFD166") if pr.prop_type == "taxi" else Color("#7ED9B8"), 8, 0.25)
	var label := I18n.t("🚕 小黄车横扫街道!!", "🚕 Taxi Bowling Strike!!") if pr.prop_type == "taxi" else I18n.t("🚲 共享单车保龄球!!", "🚲 Bike Bowling Strike!!")
	vfx.spawn_text(pr.position + Vector2(0, -38), label, Color("#FFB703") if pr.prop_type == "taxi" else Color("#4FB894"), 19, 1.0)
	add_shake(6.0)
	# Demo-Crew Synergy: Kicking a Bike or Taxi calls a bonus Carrot Airstrike right along its path!
	if GameState.has_synergy("demo_crew"):
		var c_dmg := 52.0 * float(stats["damage"])
		var drop_p := pr.position + dir.normalized() * 165.0
		var cproj := _acquire_projectile()
		cproj.setup_sky_drop("carrot_bomb", drop_p, c_dmg, 108.0 * float(stats["area_mult"]))
		vfx.spawn_text(pr.position + Vector2(0, -64), I18n.t("💥 拆迁羁绊：胡萝卜连锁空袭!", "💥 Synergy: Carrot Airstrike!"), Color("#FF8C42"), 16, 0.9, true)


func _trigger_cherry_tree(pr: ArenaProp) -> void:
	if pr.action_cooldown > 0.0:
		return
	pr.action_cooldown = 7.0
	GameState.props_triggered += 1
	AudioSynth.play("silence_bonus", -5.0, 1.1)
	vfx.spawn_vfx_sprite("sakura", pr.position, 320.0, 0.70, randf() * TAU, 1.8, Color.WHITE, 0.4, 1.2)
	vfx.spawn_ring(pr.position, 24.0, 280.0, Color("#FFB5C8"), 8.0, 0.55, true)
	vfx.spawn_hearts(pr.position, 10)
	vfx.spawn_breeze_leaves(pr.position, 22)
	vfx.spawn_text(pr.position + Vector2(0, -54), I18n.t("🌸 樱花花瓣雨！魅惑降噪!", "🌸 Sakura Petals! Charm & Quiet!"), Color("#FF7AA2"), 19, 1.2, true)
	lower_city_db(24.0)
	var dmg := 36.0 * float(GameState.get_stats()["damage"])
	var ch_hits := _acquire_enemy_buf()
	spatial_grid.query_radius(pr.position, 280.0, ch_hits)
	for e in ch_hits:
		if not e.dead:
			_damage_enemy(e, dmg, (e.position - pr.position).normalized(), 240.0, false, 1.6, 2.5, false, false, false, "prop:zen")
			vfx.spawn_hearts(e.position, 2)
	_release_enemy_buf()


func _is_player_interact_blocked() -> bool:
	if player == null or not is_instance_valid(player):
		return true
	if player.hp <= 0.0 or player.is_raging_visual():
		return true
	if player.shiba_roll_timer > 0.0 or player.cat_box_timer > 0.0 or player.hamster_ball_timer > 0.0 or player.spring_air_timer > 0.0:
		return true
	return false


func get_nearby_interact_prop() -> ArenaProp:
	if _is_player_interact_blocked():
		return null
	if _nearby_interact_prop != null and is_instance_valid(_nearby_interact_prop) and not _nearby_interact_prop.destroyed and _nearby_interact_prop.uses_left > 0 and _nearby_interact_prop.action_cooldown <= 0.0:
		return _nearby_interact_prop
	return null


func _find_nearby_interact_prop() -> ArenaProp:
	if player == null:
		return null
	var best: ArenaProp = null
	var best_d2 := INF
	for pr in _special_props:
		if not is_instance_valid(pr) or pr.destroyed or pr.uses_left <= 0 or pr.action_cooldown > 0.0:
			continue
		if pr.prop_type != "supply_van" and pr.prop_type != "street_shrine":
			continue
		var req_r := player.radius + pr.radius + (32.0 if pr.prop_type == "supply_van" else 26.0)
		var d2 := pr.position.distance_squared_to(player.position)
		if d2 <= req_r * req_r and d2 < best_d2:
			best_d2 = d2
			best = pr
	return best


func _try_interact_nearby() -> bool:
	if _draft_open or _shop_open or _shrine_open or _paused or _run_ended or _boss_spawned or _extraction_active or _victory_celebrate_timer > 0.0:
		return false
	if _is_player_interact_blocked():
		return false
	var pr := _find_nearby_interact_prop()
	if pr == null:
		return false
	_nearby_interact_prop = pr
	if pr.prop_type == "supply_van":
		# Humane UX: Auto-collect all nearby ground coins (450px) BEFORE opening shop so player never loses fresh drops!
		var auto_coins := _collect_nearby_coins_for_shop(pr.position, 450.0)
		if auto_coins > 0:
			vfx.spawn_text(player.position + Vector2(0, -56), I18n.t("🧲 自动收拢附近 +%d 🪙 静音币!", "🧲 Auto-collected +%d 🪙 Coins!") % auto_coins, Color("#FFD166"), 16, 1.0, true)
		_active_shop_van = pr
		var preserve_inv := (_opened_shop_van_id == pr.get_instance_id())
		_opened_shop_van_id = pr.get_instance_id()
		var act_idx := clampi((GameState.towers_smashed / BalanceConfig.TOWERS_PER_ACT), 1, 3)
		_open_street_shop(act_idx, preserve_inv)
		return true
	elif pr.prop_type == "street_shrine":
		_open_street_shrine(pr)
		return true
	return false


func _step_props(delta: float) -> void:
	var stats := GameState.get_stats()
	var max_onsen_life := 0.0
	var standing_in_onsen := false
	_nearby_interact_prop = null
	var best_interact_d2 := INF
	var can_interact_now := not _draft_open and not _shop_open and not _shrine_open and not _boss_spawned and not _extraction_active and not _run_ended and _victory_celebrate_timer <= 0.0 and not _is_player_interact_blocked()
	var any_slid := false
	# Pass 1: Step & resolve prop interactions with index-bounded iteration (safe against _spawn_prop appends!)
	var step_count := _props.size()
	for i in range(step_count):
		var pr := _props[i]
		if not is_instance_valid(pr):
			continue
		pr.step_prop(delta)

		if not pr.destroyed:
			var dist_p := pr.position.distance_to(player.position)
			match pr.prop_type:
				"boba":
					if dist_p <= player.radius + pr.radius + 10.0:
						pr.destroyed = true
						GameState.props_triggered += 1
						player.heal(22.0, self)
						player.boba_buff_timer = 6.0
						AudioSynth.play("heal", -4.0)
						vfx.spawn_pop_cloud(pr.position, Color("#FF8FAB"), 14)
						vfx.spawn_ring(player.position, 18.0, 110.0, Color("#FF8FAB"), 5.5, 0.36)
						vfx.spawn_text(pr.position + Vector2(0, -40), I18n.t("🧋 全糖超频 + 回血!", "🧋 Boba Overclock + Heal!"), Color("#FF8FAB"), 19, 1.0, true)
				"spring":
					if pr.action_cooldown <= 0.0 and player.spring_air_timer <= 0.0 and dist_p <= player.radius + pr.radius:
						pr.action_cooldown = 1.6
						pr.uses_left -= 1
						GameState.props_triggered += 1
						player.launch_spring(player.move_dir, self)
						vfx.spawn_ring(pr.position, 14.0, 68.0, Color("#C5A3FF"), 5.5, 0.28)
						if pr.uses_left <= 0:
							pr.destroyed = true
				"cherry_tree":
					if pr.action_cooldown <= 0.0 and dist_p <= player.radius + pr.radius + 8.0:
						_trigger_cherry_tree(pr)
				"noise_tower":
					if pr.tower_pulse_timer <= 0.0:
						pr.tower_pulse_timer = 2.4
						if dist_p < 680.0:
							raise_city_db(3.5)
							vfx.spawn_ring(pr.position, 30.0, 210.0, Color("#FF5964"), 4.5, 0.45)
				"bike", "taxi":
					if not pr.slide_active and dist_p <= player.radius + pr.radius + 8.0:
						var aim_info := _compute_vehicle_kick_dir(pr)
						_launch_vehicle_prop(pr, aim_info["dir"], 1.0)
					elif pr.slide_active:
						any_slid = true
						vfx.spawn_trail_dot(pr.position, Color("#FFD166") if pr.prop_type == "taxi" else Color("#7ED9B8"), 12.0, "circle")
						var base_v := 78.0 if pr.prop_type == "taxi" else 56.0
						var bdmg := base_v * float(stats["damage"]) * pr.slide_damage_mult
						var v_hits := _acquire_enemy_buf()
						spatial_grid.query_radius(pr.position, pr.radius + 16.0, v_hits)
						for e in v_hits:
							if e.dead or pr.slide_hit_ids.has(e.get_instance_id()):
								continue
							pr.slide_hit_ids[e.get_instance_id()] = true
							_damage_enemy(e, bdmg, pr.slide_velocity.normalized(), 520.0, true, 0.9, 0.0, false, false, true, "vehicle")
							vfx.spawn_pop_cloud(e.position, Color("#FFD166") if pr.prop_type == "taxi" else Color("#7ED9B8"), 6)
						_release_enemy_buf()
						# VEHICLE-TO-PROP CHAIN REACTIONS & TACTICAL TOWER SHIELD SMASH!
						var v_props := _acquire_prop_buf()
						prop_grid.query_props_radius(pr.position, pr.radius + 12.0, v_props, true)
						for other_pr in v_props:
							if not is_instance_valid(other_pr) or other_pr == pr or other_pr.destroyed or pr.slide_hit_ids.has(other_pr.get_instance_id()):
								continue
							pr.slide_hit_ids[other_pr.get_instance_id()] = true
							if other_pr.prop_type == "noise_tower":
								if other_pr.shield_active:
									var vtag := I18n.t("🚕 小黄车轰炸破盾!!", "🚕 Taxi Shield Shatter!!") if pr.prop_type == "taxi" else I18n.t("🚲 单车保龄球撞碎护盾!!", "🚲 Bike Shield Shatter!!")
									break_tower_shield(other_pr, vtag, true)
								else:
									_hit_prop(other_pr, 165.0 * float(stats["prop_damage"]), pr.slide_velocity.normalized())
								if pr.prop_type == "taxi":
									pr.taxi_exploded = true
								pr.slide_active = false
								pr.destroyed = true
								break
							elif other_pr.prop_type in ["hydrant", "box"]:
								_hit_prop(other_pr, 999.0, pr.slide_velocity.normalized())
							elif other_pr.prop_type == "cherry_tree":
								_trigger_cherry_tree(other_pr)
						_release_prop_buf()
				"onsen":
					var has_mobile := GameState.has_evolution("evo_capy_mobile_onsen")
					if has_mobile:
						pr.position = pr.position.lerp(player.position, minf(1.0, delta * 9.0))
						dist_p = pr.position.distance_to(player.position)
					max_onsen_life = maxf(max_onsen_life, pr.onsen_life)
					if dist_p <= pr.radius:
						standing_in_onsen = true
					if pr.onsen_tick <= 0.0:
						pr.onsen_tick = 0.38
						if dist_p <= pr.radius:
							player.shield = minf(26.0, player.shield + 4.5)
							player.heal(2.2, self)
							vfx.spawn_hearts(player.position, 1)
						var odmg := 14.0 * float(stats["damage"])
						var onsen_hits := _acquire_enemy_buf()
						spatial_grid.query_radius(pr.position, pr.radius, onsen_hits)
						for e in onsen_hits:
							if not e.dead:
								if has_mobile:
									e.apply_status("soothe", 1, 3.5)
								_damage_enemy(e, odmg, Vector2.ZERO, 0.0, false, 0.0, 1.5, false, false, false, "zen")
								vfx.spawn_hearts(e.position, 1)
								lower_city_db(1.4)
						_release_enemy_buf()
				"supply_van":
					if can_interact_now and pr.uses_left > 0 and pr.action_cooldown <= 0.0:
						var van_r := player.radius + pr.radius + 32.0
						if dist_p <= van_r and dist_p * dist_p < best_interact_d2:
							best_interact_d2 = dist_p * dist_p
							_nearby_interact_prop = pr
				"street_shrine":
					if can_interact_now and pr.uses_left > 0 and pr.action_cooldown <= 0.0:
						var shr_r := player.radius + pr.radius + 26.0
						if dist_p <= shr_r and dist_p * dist_p < best_interact_d2:
							best_interact_d2 = dist_p * dist_p
							_nearby_interact_prop = pr
				"extraction_gate":
					if dist_p <= player.radius + pr.radius + 16.0 and not _draft_open and not _shop_open and not _shrine_open and not _run_ended:
						pr.destroyed = true
						_extraction_active = false
						_extraction_gate_ref = null
						player.invuln_timer = 3.0
						player.clear_input_buffers()
						_victory_celebrate_timer = 0.78
						AudioSynth.play("victory", -3.0, 1.05)
						vfx.spawn_vfx_sprite("sakura", pr.position, 340.0, 0.78, randf() * TAU, 1.8, Color.WHITE, 0.45, 1.30, true)
						vfx.spawn_starburst(pr.position, 110.0, Color("#FFD166"), 14, 0.55)
						vfx.spawn_ring(player.position, 24.0, 340.0, Color("#64C987"), 10.0, 0.75, true, true)
						vfx.spawn_breeze_leaves(player.position, 28)
						vfx.spawn_text(pr.position + Vector2(0, -76), I18n.t("🌻 冲出喧嚣！欢迎来到阳光大草地!!", "🌻 Escaped the Noise! Welcome to the Sunny Meadow!!"), Color("#4FB894"), 24, 1.6, true)
						break
				"planter":
					# Navigable street cover: push player here; enemy separation runs after _step_enemies()!
					var min_p := player.radius + pr.radius - 2.0
					if dist_p < min_p and player.spring_air_timer <= 0.0:
						if dist_p <= 0.01:
							var fb_dir := player.last_move_dir.normalized() if player.last_move_dir.length_squared() > 0.0001 else Vector2.RIGHT
							player.position = pr.position + fb_dir * min_p
						else:
							player.position = pr.position + (player.position - pr.position).normalized() * min_p
		if _shop_open or _shrine_open or _draft_open or _run_ended:
			break

	player.onsen_active_timer = max_onsen_life
	player.in_onsen = standing_in_onsen

	# Pass 1.5: Taxi explosions on destroyed props (deferred cleanly if a modal opened this frame!)
	var exp_count := _props.size()
	for ei in range(exp_count):
		var pr := _props[ei]
		if is_instance_valid(pr) and pr.destroyed and pr.taxi_exploded:
			if _run_ended:
				pr.taxi_exploded = false
				continue
			if _shop_open or _shrine_open or _draft_open:
				continue
			pr.taxi_exploded = false
			AudioSynth.play("boss_boom", -4.0, 1.12)
			add_shake(12.0)
			vfx.spawn_ground_decal("ground_crack", pr.position, 260.0, 1.05, randf() * TAU, Color.WHITE)
			vfx.spawn_vfx_sprite("fire_burst", pr.position, 290.0, 0.46, randf() * TAU, 1.8, Color.WHITE, 0.45, 1.26, true)
			vfx.spawn_vfx_sprite("impact", pr.position + Vector2(0, -14.0), 290.0, 0.50, 0.0, 0.0, Color.WHITE, 0.42, 1.24, true)
			vfx.spawn_hit_sparks(pr.position, Vector2.UP, Color("#FFD166"), 12, true)
			vfx.spawn_ring(pr.position, 20.0, 210.0, Color("#FFD166"), 10.0, 0.45, true)
			vfx.spawn_pop_cloud(pr.position, Color("#FFD166"), 18)
			var edmg := 95.0 * float(stats["damage"]) * float(stats["prop_damage"])
			var ex_hits := _acquire_enemy_buf()
			spatial_grid.query_radius(pr.position, 210.0, ex_hits)
			for e in ex_hits:
				if not e.dead:
					_damage_enemy(e, edmg, (e.position - pr.position).normalized(), 500.0, true, 1.1, 0.0, false, false, true, "prop:blast")
					if _shop_open or _shrine_open or _draft_open or _run_ended:
						break
			_release_enemy_buf()

	# Pass 2: Single deterministic compaction & pool-release sweep (preserve deferred taxi_exploded props until detonated!)
	var any_removed := false
	var ci := 0
	while ci < _props.size():
		var pr := _props[ci]
		if not is_instance_valid(pr) or (pr.destroyed and (not pr.taxi_exploded or _run_ended)):
			if is_instance_valid(pr):
				_release_prop(pr)
			while not _props.is_empty() and not is_instance_valid(_props.back()):
				_props.pop_back()
			if ci < _props.size():
				var last := _props.size() - 1
				if ci < last:
					_props[ci] = _props[last]
				_props.pop_back()
			any_removed = true
		else:
			ci += 1
	if any_removed or any_slid or _props.size() != step_count:
		_rebuild_prop_spatial_and_caches()


func _step_enemies(delta: float) -> void:
	var hidden := player.is_hidden_from_enemies()
	var puddles := vfx.get_active_puddles()
	if not puddles.is_empty():
		for pd in puddles:
			var pd_pos: Vector2 = pd["pos"]
			var pr_r := float(pd["radius"])
			var pr_r2 := pr_r * pr_r
			spatial_grid.query_radius(pd_pos, pr_r, _query_buf)
			for pe in _query_buf:
				if not pe.dead and pe.position.distance_squared_to(pd_pos) <= pr_r2:
					pe.slow_timer = maxf(pe.slow_timer, 0.45)

	var db_alarm_mult := 1.15 if is_db_alarm_active() else 1.0
	var ppos := player.position
	var p_invuln := player.is_invulnerable()
	var p_rad := player.radius
	var i := _enemies.size() - 1
	while i >= 0:
		if i >= _enemies.size():
			i = _enemies.size() - 1
			continue
		var e := _enemies[i]
		if not is_instance_valid(e) or e.dead:
			if is_instance_valid(e):
				_release_enemy(e)
			while not _enemies.is_empty() and not is_instance_valid(_enemies.back()):
				_enemies.pop_back()
			if i < _enemies.size():
				var last := _enemies.size() - 1
				if i < last:
					_enemies[i] = _enemies[last]
				_enemies.pop_back()
			i = mini(i - 1, _enemies.size() - 1)
			continue

		var d2_player := e.position.distance_squared_to(ppos)
		# Recycle far-behind regular enemies ahead of the roaming player (calibrated for 0.78x wide view!)
		if not e.is_boss and (not is_instance_valid(e.guarded_tower) or (e.guarded_tower as ArenaProp).destroyed) and d2_player > 2722500.0: # 1650^2
			var a := player.last_move_dir.angle() + randf_range(-1.1, 1.1)
			e.position = ppos + Vector2(cos(a), sin(a)) * randf_range(840.0, 1020.0)
			d2_player = e.position.distance_squared_to(ppos)
		elif e.is_boss and d2_player > 3240000.0: # 1800^2: Mid-Boss / Boss perimeter intercept (prevents kiting softlock!)
			var a := player.last_move_dir.angle() + randf_range(-0.65, 0.65)
			e.position = ppos + Vector2(cos(a), sin(a)) * 780.0
			e.boss_charge_state = 0
			e.boss_charge_repeats = 0
			e._action_timer = maxf(e._action_timer, 0.85)
			d2_player = e.position.distance_squared_to(ppos)
			vfx.spawn_ring(e.position, 24.0, 145.0, Color("#FFB703"), 7.0, 0.40, true)
			vfx.spawn_text(ppos + Vector2(0, -78), I18n.t("🚜 Boss 加速包抄拦截!!", "🚜 Boss Flanking Charge!!"), Color("#FFB703"), 18, 1.3, true)

		e.step_enemy(delta, ppos, hidden, self, db_alarm_mult)
		if _run_ended:
			return

		# O(1) SpatialGrid soft separation (single sqrt, skip far off-screen enemies >950px!)
		if d2_player < 902500.0:
			spatial_grid.get_neighbors(e, 5, _query_buf)
			for other in _query_buf:
				var diff := e.position - other.position
				var min_d := (e.radius + other.radius) * 0.80
				var d2 := diff.length_squared()
				if d2 > 0.01 and d2 < min_d * min_d:
					var dist := sqrt(d2)
					var push := diff * ((min_d - dist) * 0.35 / dist)
					e.position += push
					other.position -= push

		if not p_invuln and e.stun_timer <= 0.0:
			var hit_r := e.radius + p_rad - 4.0
			if e.position.distance_squared_to(ppos) <= hit_r * hit_r:
				if player.take_damage(e.contact_damage, (ppos - e.position).normalized(), self):
					_on_player_died()
					return
				p_invuln = player.is_invulnerable()
		i -= 1


func _enforce_planter_enemy_separation() -> void:
	var grid_fresh := false
	for pr in _props:
		if not is_instance_valid(pr) or pr.destroyed or pr.prop_type != "planter":
			continue
		if not grid_fresh:
			spatial_grid.rebuild(_enemies)
			grid_fresh = true
		var pl_hits := _acquire_enemy_buf()
		spatial_grid.query_radius(pr.position, pr.radius + 32.0, pl_hits)
		for e in pl_hits:
			if e.dead or e.is_boss:
				continue
			var min_e := e.radius + pr.radius - 2.0
			var d2e := e.position.distance_squared_to(pr.position)
			if d2e <= 0.01:
				e.position = pr.position + Vector2.RIGHT * min_e
			elif d2e < min_e * min_e:
				e.position = pr.position + (e.position - pr.position) * (min_e / sqrt(d2e))
		_release_enemy_buf()


func _step_projectiles(delta: float) -> void:
	# Pass 1: Step & resolve hits on current projectiles (new spawns append to end; removals ONLY set pr.dead = true so re-entrant clears inside _damage_enemy / take_damage can NEVER shift indices or leave freed refs!)
	var step_count := _projectiles.size()
	for i in range(step_count):
		var pr := _projectiles[i]
		if not is_instance_valid(pr) or pr.dead:
			continue
		pr.step_move(delta)
		var remove := pr.life <= 0.0

		if pr.style in ["fish_meteor", "carrot_bomb"]:
			if pr.meteor_impacted:
				AudioSynth.play("hit", -5.0, 1.1 if pr.style == "fish_meteor" else 0.88)
				var col := Color("#FFD166") if pr.style == "fish_meteor" else Color("#FF8C42")
				vfx.spawn_vfx_sprite("impact", pr.meteor_target + Vector2(0, -10.0), pr.radius * 2.1, 0.40, 0.0, 0.0, Color.WHITE, 0.45, 1.18)
				vfx.spawn_ring(pr.meteor_target, 16.0, pr.radius + 12.0, col, 8.0, 0.38, true)
				vfx.spawn_pop_cloud(pr.meteor_target, col, 10)
				var sky_hits := _acquire_enemy_buf()
				spatial_grid.query_radius(pr.meteor_target, pr.radius, sky_hits)
				for e in sky_hits:
					if not e.dead:
						var sk_tag := "buddy:bunny" if pr.style == "carrot_bomb" else ""
						_damage_enemy(e, pr.damage, (e.position - pr.meteor_target).normalized(), 290.0, true, 0.9, 0.0, pr.style == "fish_meteor", false, false, sk_tag)
				_release_enemy_buf()
				var sky_props := _acquire_prop_buf()
				prop_grid.query_props_radius(pr.meteor_target, pr.radius, sky_props, true)
				for prop in sky_props:
					if is_instance_valid(prop) and not prop.destroyed and prop.prop_type in ["box", "hydrant", "noise_tower"]:
						_hit_prop(prop, pr.damage, (prop.position - pr.meteor_target).normalized())
				_release_prop_buf()
				if pr.style == "fish_meteor":
					_spawn_pickup("fish", pr.meteor_target, 0, 5.0, 8.0)
				remove = true
		elif pr.is_enemy:
			# Street planter flowerbeds act as real tactical cover blocking enemy soundwaves!
			if not remove:
				var cov_props := _acquire_prop_buf()
				prop_grid.query_props_radius(pr.position, maxf(0.0, pr.radius - 2.0), cov_props, true)
				for cover_pr in cov_props:
					if is_instance_valid(cover_pr) and not cover_pr.destroyed and cover_pr.prop_type == "planter":
						var cr := pr.radius + cover_pr.radius - 2.0
						if cr > 0.0 and pr.position.distance_squared_to(cover_pr.position) <= cr * cr:
							remove = true
							vfx.spawn_pop_cloud(pr.position, Color("#A9F0BE"), 3)
							break
				_release_prop_buf()
			if not remove:
				var hit_p := pr.radius + player.radius - 3.0
				if not player.is_invulnerable() and pr.position.distance_squared_to(player.position) <= hit_p * hit_p:
					remove = true
					pr.dead = true
					if player.take_damage(pr.damage, pr.velocity.normalized(), self):
						_on_player_died()
						break
		else:
			if not remove and is_instance_valid(pr) and not pr.dead:
				var p_hits := _acquire_enemy_buf()
				spatial_grid.query_radius(pr.position, pr.radius + 4.0, p_hits)
				for e in p_hits:
					if not is_instance_valid(pr) or pr.dead:
						remove = true
						break
					if e.dead or pr.hit_ids.has(e.get_instance_id()):
						continue
					if e.position.distance_squared_to(pr.position) <= (pr.radius + e.radius) * (pr.radius + e.radius):
						pr.hit_ids[e.get_instance_id()] = true
						var p_tag := pr.source_tag if pr.source_tag != "" else ("buddy:frog" if pr.style == "frog_bubble" else ("buddy:hedgehog" if pr.style == "hedgehog_ball" else ("buddy:duck" if pr.style == "duck_gust" else ("blast" if pr.style == "golden_nut" else ("zen" if pr.style == "yuzu_bounce" else ("volt" if pr.style == "volt_dart" else ""))))))
						if pr.style == "seed" and p_tag == "" and GameState.has_evolution("evo_hamster_ricochet") and pr.hit_ids.size() >= 2:
							p_tag = "volt"
						var p_fin := pr.style in ["fish_boomerang", "golden_nut"]
						if pr.style == "yuzu_bounce" and GameState.has_evolution("evo_capy_triple_yuzu"):
							if randf() < 0.55:
								e.apply_status("soothe", 1, 4.0)
							if randf() < 0.35:
								e.apply_status("shock", 1, 4.0)
						if pr.style == "volt_dart":
							vfx.spawn_hit_sparks(e.position, pr.velocity.normalized(), Color("#7CC6FE"), 6, false)
						var hit_dmg := pr.damage
						if pr.from_ult and GameState.animal_id == "hamster":
							if e._gatling_cd > 0.0:
								hit_dmg = 0.0
							else:
								var mult := maxf(0.55, 1.0 - float(e._gatling_streak) * 0.15)
								hit_dmg *= mult
								e._gatling_cd = 0.06
								e._gatling_streak = mini(4, e._gatling_streak + 1)
								e._gatling_decay_timer = 0.25
						if hit_dmg > 0.0:
							_damage_enemy(e, hit_dmg, pr.velocity.normalized(), pr.knockback, pr.is_crit, pr.stun_duration, pr.slow_duration, pr.from_ult, false, p_fin, p_tag)
						# Explosive projectile AoE (Hamster Golden Nut / Frog Bubble!)
						if pr.explode_radius > 0.0:
							var ecol := Color("#7CC6FE") if pr.style == "frog_bubble" else Color("#FFB703")
							vfx.spawn_ring(pr.position, 14.0, pr.explode_radius, ecol, 6.5, 0.32, true)
							vfx.spawn_starburst(pr.position, pr.explode_radius * 0.45, ecol, 8, 0.22)
							var ex_e := _acquire_enemy_buf()
							spatial_grid.query_radius(pr.position, pr.explode_radius, ex_e)
							for e2 in ex_e:
								if not e2.dead and e2 != e:
									_damage_enemy(e2, pr.damage * 0.8, (e2.position - pr.position).normalized(), 210.0, false, pr.stun_duration, pr.slow_duration, pr.from_ult, false, false, p_tag)
							_release_enemy_buf()
							# Bubble-Zap Synergy: Frog bubbles erupt into a 3D Volumetric Thunder-Bubble Nova + 5-enemy chain lightning!
							if pr.style == "frog_bubble" and GameState.has_synergy("bubble_zap"):
								vfx.spawn_vfx_sprite("nova", pr.position, 210.0, 0.44, randf() * TAU, 2.5, Color.WHITE, 0.42, 1.2)
								var z_vis: Dictionary = {e.get_instance_id(): true}
								var z_pts: Array = [pr.position]
								var z_cur := pr.position
								for _zj in range(5):
									var zn := find_nearest_enemy(z_cur, 260.0, z_vis)
									if zn == null: break
									z_vis[zn.get_instance_id()] = true
									z_pts.append(zn.position)
									_damage_enemy(zn, pr.damage * 0.65, (zn.position - z_cur).normalized(), 110.0, true, 0.45, 1.2, pr.from_ult, true)
									z_cur = zn.position
								if z_pts.size() >= 2:
									vfx.spawn_lightning_chain(z_pts, Color("#7CC6FE"))
						# Ricochet Bounce (Capybara Yuzu / Buddy Hedgehog Ball!)
						if pr.bounces_left > 0:
							pr.bounces_left -= 1
							# Demo-Crew Synergy: Hedgehog pinball bounces call down bonus Mini-Carrot Bombs!
							if pr.style == "hedgehog_ball" and GameState.has_synergy("demo_crew") and (pr.bounces_left % 2 == 0):
								var cproj := _acquire_projectile()
								cproj.setup_sky_drop("carrot_bomb", e.position, pr.damage * 0.7, 92.0)
							var nxt := find_nearest_enemy(pr.position, 340.0, pr.hit_ids)
							if nxt != null:
								pr.velocity = (nxt.position - pr.position).normalized() * pr.velocity.length()
								pr.life = maxf(pr.life, 0.65)
								vfx.spawn_starburst(pr.position, 26.0, Color("#FFD166"), 6, 0.16)
								break
						pr.pierce -= 1
						if pr.pierce <= 0:
							remove = true
							break
				_release_enemy_buf()
			if not remove and is_instance_valid(pr) and not pr.dead:
				var hit_props := _acquire_prop_buf()
				prop_grid.query_props_radius(pr.position, pr.radius, hit_props, true)
				for prop in hit_props:
					if not is_instance_valid(prop) or prop.destroyed:
						continue
					if prop.prop_type in ["box", "hydrant", "noise_tower"]:
						_hit_prop(prop, pr.damage, pr.velocity.normalized())
						pr.pierce -= 1
						if pr.pierce <= 0:
							remove = true
							break
					elif prop.prop_type in ["bike", "taxi"] and not prop.slide_active:
						# Safe ranged vehicle kick: finishers ALWAYS trigger; standard shots only trigger at close range (<=260px) under manual aim so stray bullets never kick away tactical tower bikes!
						var is_fin_proj := pr.style in ["golden_nut", "fish_boomerang"]
						var near_manual := GameState.manual_aim and prop.position.distance_squared_to(player.position) <= 67600.0
						if is_fin_proj or near_manual:
							var aim_v := _compute_vehicle_kick_dir(prop)
							var kick_dir: Vector2 = aim_v["dir"] if aim_v["snapped_tower"] != null else pr.velocity.normalized()
							_launch_vehicle_prop(prop, kick_dir, 1.15 if is_fin_proj else 1.0)
							pr.pierce -= 1
							if pr.pierce <= 0:
								remove = true
								break
					elif prop.prop_type == "cherry_tree" and prop.action_cooldown <= 0.0:
						var is_fin_proj := pr.style in ["golden_nut", "fish_boomerang"]
						if is_fin_proj or prop.position.distance_squared_to(player.position) <= 67600.0:
							_trigger_cherry_tree(prop)
							pr.pierce -= 1
							if pr.pierce <= 0:
								remove = true
								break
				_release_prop_buf()

		if is_instance_valid(pr) and (remove or pr.dead or pr.position.distance_squared_to(player.position) > 1690000.0): # 1300^2
			pr.dead = true

	# Pass 2: Single deterministic compaction & pool-release sweep (zero mid-loop array shifting!)
	var ci := 0
	while ci < _projectiles.size():
		var p := _projectiles[ci]
		if not is_instance_valid(p) or p.dead:
			if is_instance_valid(p):
				_release_projectile(p)
			while not _projectiles.is_empty() and not is_instance_valid(_projectiles.back()):
				_projectiles.pop_back()
			if ci < _projectiles.size():
				var last := _projectiles.size() - 1
				if ci < last:
					_projectiles[ci] = _projectiles[last]
				_projectiles.pop_back()
		else:
			ci += 1


func _step_pickups(delta: float) -> void:
	var stats := GameState.get_stats()
	var pull_r := float(stats["pickup_range"]) * (1.15 if player.is_raging_visual() else 1.0)
	var i := 0
	while i < _pickups.size():
		var pk := _pickups[i]
		if not is_instance_valid(pk):
			while not _pickups.is_empty() and not is_instance_valid(_pickups.back()):
				_pickups.pop_back()
			if i < _pickups.size():
				var last_inv := _pickups.size() - 1
				if i < last_inv:
					_pickups[i] = _pickups[last_inv]
				_pickups.pop_back()
			continue
		pk.step_pickup(delta)
		var to_p := player.position - pk.position
		var dist := to_p.length()
		if dist > 1900.0 and pk.kind != "chest" and pk.kind != "magnet":
			_release_pickup(pk)
			while not _pickups.is_empty() and not is_instance_valid(_pickups.back()):
				_pickups.pop_back()
			if i < _pickups.size():
				var last_far := _pickups.size() - 1
				if i < last_far:
					_pickups[i] = _pickups[last_far]
				_pickups.pop_back()
			continue
		if dist <= pull_r:
			pk.magnet_locked = true
		if pk.magnet_locked and dist > 1.0:
			pk.position += to_p.normalized() * 640.0 * delta
		if dist <= player.radius + 16.0:
			match pk.kind:
				"magnet":
					AudioSynth.play("merge", -4.0)
					vfx.spawn_ring(player.position, 20.0, 240.0, Color("#7CC6FE"), 7.0, 0.45)
					vfx.spawn_text(player.position + Vector2(0, -60), I18n.t("🧲 全屏大吸铁石!!", "🧲 Mega Magnet!!"), Color("#7CC6FE"), 20, 1.1, true)
					for other in _pickups:
						if is_instance_valid(other):
							other.magnet_locked = true
				"chest":
					AudioSynth.play("level_up", -3.0)
					GameState.pending_chest_drafts += 1
					vfx.spawn_starburst(player.position, 72.0, Color("#FFD166"), 12, 0.4)
					vfx.spawn_text(player.position + Vector2(0, -64), I18n.t("✨ 开启暴走觉醒宝箱!", "✨ Rampage Chest Opened!"), Color("#FFB703"), 21, 1.1, true)
				"coin":
					var gained := GameState.add_coins(maxi(1, pk.coin_value))
					AudioSynth.play_coin()
					vfx.spawn_text(player.position + Vector2(0, -34), "+%d 🪙" % gained, Color("#FFD166"), 16, 0.55)
				_:
					if pk.xp_value > 0.0:
						player.on_bubble_collected(self)
						if GameState.add_xp(pk.xp_value):
							AudioSynth.play("level_up", -5.0)
							vfx.spawn_ring(player.position, 20.0, 130.0, Color("#FFD166"), 7.0, 0.48, true)
							vfx.spawn_starburst(player.position, 58.0, Color("#FFD166"), 10, 0.35)
					if pk.heal_value > 0.0:
						if player.hp >= player.max_hp - 0.5:
							var sh_gain := clampf(pk.heal_value * 0.45, 6.0, 12.0)
							player.shield = minf(42.0, player.shield + sh_gain)
							vfx.spawn_text(player.position + Vector2(0, -48), I18n.t("💖 满血转盾 +%d!", "💖 Overheal Shield +%d!") % int(round(sh_gain)), Color("#7CC6FE"), 15, 0.85)
							AudioSynth.play("heal", -7.0, 1.18)
						else:
							player.heal(pk.heal_value, self)
							AudioSynth.play("heal", -7.0)
					else:
						AudioSynth.play_pickup()
			_release_pickup(pk)
			while not _pickups.is_empty() and not is_instance_valid(_pickups.back()):
				_pickups.pop_back()
			if i < _pickups.size():
				var last_col := _pickups.size() - 1
				if i < last_col:
					_pickups[i] = _pickups[last_col]
				_pickups.pop_back()
		else:
			i += 1


func _get_run_summary(is_victory: bool) -> Dictionary:
	return {
		"is_victory": is_victory,
		"animal_id": GameState.animal_id,
		"game_mode": GameState.game_mode,
		"endless_loops": GameState.endless_loops,
		"kills": GameState.total_kills,
		"elites": GameState.elites_killed,
		"towers": GameState.towers_smashed,
		"props": GameState.props_triggered,
		"silence": GameState.silence_bonuses,
		"max_combo": GameState.max_combo,
		"elapsed": GameState.elapsed_time,
		"buddies": GameState.buddies.duplicate(),
		"synergies": GameState.get_active_synergies(),
		"ascension": GameState.ascension_level,
		"loadout_id": GameState.loadout_id,
		"fusions": GameState.get_active_fusions(),
		"evolutions": GameState.hero_evolutions.keys(),
		"quiet_coins": GameState.quiet_coins,
	}


func _finish_run(is_victory: bool) -> void:
	if _run_ended:
		return
	_run_ended = true
	if player != null:
		player.clear_input_buffers()
	GameState.victory = is_victory
	if SaveManager != null:
		GameState.last_run_summary = SaveManager.record_run_result(_get_run_summary(is_victory))
	AudioSynth.play("victory" if is_victory else "defeat", -3.0)
	run_finished.emit(is_victory)


func _on_player_died() -> void:
	_finish_run(false)


# ==============================================================================
# CENTRALIZED GPU-BATCHED WORLD RENDERING (2 SINGLE ATLAS DRAW CALLS!)
# ==============================================================================

func _get_world_cull_rect() -> Rect2:
	var center := camera.get_screen_center_position() if camera != null else (player.position if player != null else Vector2.ZERO)
	var vp := get_viewport_rect().size
	if vp.x <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var z := camera.zoom if camera != null else Vector2.ONE
	var world_vp := Vector2(vp.x / maxf(z.x, 0.35), vp.y / maxf(z.y, 0.35))
	var pad := Vector2(260.0, 260.0)
	return Rect2(center - world_vp * 0.5 - pad, world_vp + pad * 2.0)


func _on_draw_batch_ground() -> void:
	if player == null:
		return
	_batch_renderer.draw_ground_pass(_batch_ground, self, _get_world_cull_rect())


func _on_draw_batch_world() -> void:
	if player == null:
		return
	_batch_renderer.draw_world_pass(_batch_world, self, _get_world_cull_rect())


# ==============================================================================
# MODULAR HUD, DRAFT, STREET SUPPLY SHOP & PAUSE COORDINATOR
# ==============================================================================

func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	add_child(_hud_layer)

	hud = BattleHUD.new()
	hud.setup(self)
	hud.aim_toggle_requested.connect(_toggle_aim_mode)
	hud.pause_requested.connect(_toggle_pause)
	hud.skill_pressed.connect(func():
		if not _paused and not _draft_open and not _shop_open and not _shrine_open and not _run_ended and _victory_celebrate_timer <= 0.0:
			player.trigger_active_skill(self)
	)
	hud.ult_pressed.connect(func():
		if not _paused and not _draft_open and not _shop_open and not _shrine_open and not _run_ended and _victory_celebrate_timer <= 0.0:
			player.trigger_ultimate(self)
	)
	_hud_layer.add_child(hud)

	_draft_modal = DraftModal.new()
	_draft_modal.choice_picked.connect(_apply_draft_choice)
	_draft_modal.reroll_requested.connect(_reroll_draft_cards)
	_draft_modal.banish_requested.connect(_banish_draft_card)
	_draft_modal.declined.connect(_on_shrine_draft_declined)
	_hud_layer.add_child(_draft_modal)

	_shop_modal = StreetShopModal.new()
	_shop_modal.item_purchased.connect(_on_shop_item_purchased)
	_shop_modal.closed.connect(_on_shop_closed)
	_hud_layer.add_child(_shop_modal)

	_shrine_modal = StreetShrineModal.new()
	_shrine_modal.option_picked.connect(_on_shrine_option_picked)
	_shrine_modal.closed.connect(_on_shrine_closed)
	_hud_layer.add_child(_shrine_modal)

	_pause_modal = PauseModal.new()
	_pause_modal.resume_requested.connect(_toggle_pause)
	_pause_modal.settings_requested.connect(func():
		if _settings_modal != null:
			_settings_modal.open_modal()
	)
	_pause_modal.retry_requested.connect(func(): retry_requested.emit())
	_pause_modal.change_animal_requested.connect(func(): change_animal_requested.emit())
	_pause_modal.return_to_title_requested.connect(func(): return_to_title_requested.emit())
	_hud_layer.add_child(_pause_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.allow_reset_save = false
	_settings_modal.closed.connect(func():
		_sync_aim_button()
		if hud != null:
			hud.refresh_key_hints()
		if _pause_modal != null:
			_pause_modal.refresh_key_hints()
			if _paused and _pause_modal.visible:
				_pause_modal.restore_focus(true)
	)
	_hud_layer.add_child(_settings_modal)

	_sync_audio_buttons()


func _release_gui_focus() -> void:
	if is_inside_tree() and get_viewport() != null:
		var fo := get_viewport().gui_get_focus_owner()
		if fo != null:
			fo.release_focus()


func _advance_tutorial(to_step: int) -> void:
	if hud != null:
		hud.advance_tutorial(to_step)


func _rebuild_squad_dock() -> void:
	if hud != null:
		hud.rebuild_squad_dock()


func _collect_nearby_coins_for_shop(center: Vector2, radius: float) -> int:
	var total := 0
	var r2 := radius * radius
	var pi := 0
	while pi < _pickups.size():
		var pk := _pickups[pi]
		if not is_instance_valid(pk):
			while not _pickups.is_empty() and not is_instance_valid(_pickups.back()):
				_pickups.pop_back()
			if pi < _pickups.size():
				var last_inv := _pickups.size() - 1
				if pi < last_inv:
					_pickups[pi] = _pickups[last_inv]
				_pickups.pop_back()
			continue
		if pk.kind == "coin" and pk.position.distance_squared_to(center) <= r2:
			total += GameState.add_coins(maxi(1, pk.coin_value))
			_release_pickup(pk)
			while not _pickups.is_empty() and not is_instance_valid(_pickups.back()):
				_pickups.pop_back()
			if pi < _pickups.size():
				var last := _pickups.size() - 1
				if pi < last:
					_pickups[pi] = _pickups[last]
				_pickups.pop_back()
		else:
			pi += 1
	return total


func _open_street_shop(act_idx: int, preserve_inventory: bool = false) -> void:
	_shop_open = true
	if player != null:
		player.clear_input_buffers()
	AudioSynth.stop_all_sfx()
	AudioSynth.play("achievement", -4.0, 1.05)
	if _shop_modal != null:
		_shop_modal.open_shop(act_idx, preserve_inventory)


func _on_shop_item_purchased(item: Dictionary) -> void:
	if not GameState.is_shop_item_valid(item):
		return
	var stype := String(item.get("slot_type", ""))
	match stype:
		"buddy":
			var bid := String(item.get("id", ""))
			if int(GameState.buddies.get(bid, 0)) >= GameState.MAX_BUDDY_LEVEL:
				return
			var lv := GameState.add_buddy_level(bid)
			if lv > 0:
				AudioSynth.play("merge" if lv >= GameState.MAX_BUDDY_LEVEL else "buy", -4.0)
				_sync_buddies_from_state()
		"upgrade":
			var up_id := String(item.get("id", ""))
			var capped := (up_id != "" and not up_id.begins_with("supply_box_") and GameState.get_upgrade_rank(up_id) >= DataCatalog.get_upgrade_max_rank(up_id))
			if not capped:
				var mods: Dictionary = item.get("mods", {})
				GameState.apply_upgrade_mods(mods, up_id)
				player.sync_max_hp()
				if mods.has("instant_heal"):
					player.heal(float(mods["instant_heal"]), self)
		"chip":
			var mods: Dictionary = item.get("mods", {})
			GameState.apply_upgrade_mods(mods, "")
			player.sync_max_hp()
			if mods.has("instant_heal"):
				player.heal(float(mods["instant_heal"]), self)
		"utility":
			var uid := String(item.get("id", ""))
			if uid == "util_draft_pack":
				GameState.draft_rerolls += 2
				GameState.draft_banishes += 1
				player.add_rage(35.0, 1.0, "supply")
			else:
				player.heal(65.0, self)
				player.shield = minf(60.0, player.shield + 30.0)
				player.add_rage(40.0, 1.0, "supply")
	_rebuild_squad_dock()
	build_engine.check_and_announce_milestones(self)


func _on_shop_closed() -> void:
	_shop_open = false
	var was_pre_boss_van := (_pre_final_boss_pending and _active_shop_van != null and _active_shop_van == _pre_final_boss_van)
	var all_sold := (_shop_modal != null and _shop_modal.are_all_items_sold())
	if _active_shop_van != null and is_instance_valid(_active_shop_van):
		if all_sold:
			_active_shop_van.uses_left = 0
		else:
			# Allow re-entering the same van after 3.5s cooldown (preserving inventory, zero free reroll!)
			_active_shop_van.action_cooldown = 3.5
		_active_shop_van = null
	if was_pre_boss_van:
		if all_sold:
			_pre_final_boss_timer = minf(_pre_final_boss_timer, 1.0)
		else:
			_pre_final_boss_timer = minf(_pre_final_boss_timer, 3.8)
			vfx.spawn_text(player.position + Vector2(0, -76), I18n.t("⚠️ 终极 Boss 即将降临！", "⚠️ Final Boss Approaching!"), Color("#FF5964"), 20, 1.8, true)
	player.invuln_timer = maxf(player.invuln_timer, 0.90)
	vfx.spawn_ring(player.position, 20.0, 145.0, Color("#64C987"), 6.5, 0.38, true)
	_release_gui_focus()


func _open_street_shrine(shrine: ArenaProp) -> void:
	_shrine_open = true
	_active_shrine = shrine
	if player != null:
		player.clear_input_buffers()
	AudioSynth.stop_all_sfx()
	AudioSynth.play("achievement", -4.0, 0.92)
	if _shrine_modal != null:
		_shrine_modal.open_shrine(GameState.roll_shrine_offers(player.hp, player.max_hp, GameState.quiet_coins))


func _on_shrine_closed() -> void:
	_shrine_open = false
	if _active_shrine != null and is_instance_valid(_active_shrine):
		_active_shrine.action_cooldown = 3.5
		_active_shrine = null
	player.invuln_timer = maxf(player.invuln_timer, 0.90)
	_release_gui_focus()


func _on_shrine_option_picked(offer: Dictionary) -> void:
	if not _shrine_open or _shrine_modal == null or not _shrine_modal.is_guard_ready():
		return
	var oid := String(offer.get("id", ""))
	if oid == "coin_blessing":
		var cc := int(offer.get("coin_cost", 18))
		if not GameState.spend_coins(cc):
			AudioSynth.play("player_hurt", -8.0, 1.3)
			return
	_shrine_open = false
	if _active_shrine != null and is_instance_valid(_active_shrine):
		_active_shrine.uses_left = 0
		_active_shrine = null
	UIAnimator.hide_modal(_shrine_modal)
	player.invuln_timer = maxf(player.invuln_timer, 0.90)

	match oid:
		"curse_bargain":
			var hp_c := int(offer.get("hp_cost", 0))
			if hp_c > 0 and player.hp > 1.0:
				player.hp = maxf(1.0, player.hp - float(hp_c))
				spawn_damage_taken_text(player.position + Vector2(0, -44), I18n.t("-%d 血契", "-%d Pact") % hp_c)
			var db_c := float(offer.get("db_cost", 0.0))
			if db_c > 0.0:
				raise_city_db(db_c)
			var creward := int(offer.get("coin_reward", 25))
			if creward > 0:
				GameState.add_coins(creward)
			var curse_choices: Array = GameState.roll_curse_choices(3)
			if curse_choices.size() > 0:
				_draft_open = true
				_draft_is_chest = false
				_draft_is_evo = false
				_shrine_draft_active = true
				AudioSynth.play("achievement", -3.0, 0.95)
				if _draft_modal != null:
					_draft_modal.open_draft(false, curse_choices, false, "shrine")
				return
			else:
				_open_draft_overlay(true)
				return
		"noise_gamble":
			raise_city_db(float(offer.get("db_cost", 28.0)))
			GameState.add_coins(int(offer.get("coin_reward", 20)))
			GameState.pending_chest_drafts += 1
			player.add_rage(float(offer.get("rage_reward", 35.0)), 1.0, "shrine")
			var diff := _get_difficulty()
			var amb_ang := randf() * TAU
			_spawn_enemy("drill", player.position + Vector2(cos(amb_ang), sin(amb_ang)) * 420.0, diff, true)
			for k in range(6):
				var sa := amb_ang + float(k - 3) * 0.35
				_spawn_enemy("scooter" if k % 2 == 0 else "alarm", player.position + Vector2(cos(sa), sin(sa)) * 460.0, diff, false, "", true)
			AudioSynth.play("boss_boom", -5.0, 1.15)
			vfx.spawn_ring(player.position, 24.0, 200.0, Color("#FF7A6B"), 8.0, 0.45, true)
			vfx.spawn_text(player.position + Vector2(0, -76), I18n.t("🔊 喧嚣赌约！伏兵来袭 · 黄金宝箱 +1!", "🔊 Noise Gamble! Ambush Wave · Gold Chest +1!"), Color("#FF7A6B"), 20, 1.8, true)
		"coin_blessing":
			player.heal(player.max_hp * float(offer.get("heal_pct", 0.45)), self)
			player.shield = minf(60.0, player.shield + float(offer.get("shield_gain", 25.0)))
			lower_city_db(float(offer.get("db_drop", 25.0)))
			GameState.draft_rerolls += int(offer.get("reroll_gain", 1))
			AudioSynth.play("silence_bonus", -4.0, 1.1)
			vfx.spawn_ring(player.position, 20.0, 180.0, Color("#64C987"), 7.5, 0.45, true)
			vfx.spawn_text(player.position + Vector2(0, -72), I18n.t("🪙 神龛静音祈愿！满血护盾 + 刷新+1!", "🪙 Quiet Prayer! Heal + Shield + Reroll +1!"), Color("#4FB894"), 20, 1.5, true)
		_:
			player.heal(float(offer.get("heal_flat", 12.0)), self)
			lower_city_db(float(offer.get("db_drop", 10.0)))
			AudioSynth.play("heal", -5.0, 1.05)
			vfx.spawn_ring(player.position, 18.0, 140.0, Color("#7ED9B8"), 6.0, 0.40, true)
			vfx.spawn_text(player.position + Vector2(0, -68), I18n.t("🙏 静心祈福 · 状态回复!", "🙏 Humble Blessing · HP Restored!"), Color("#4FB894"), 18, 1.2, true)
	player.sync_max_hp()
	build_engine.check_and_announce_milestones(self)
	_release_gui_focus()


func _on_shrine_draft_declined() -> void:
	if not _draft_open or not _shrine_draft_active:
		return
	_draft_open = false
	_draft_is_evo = false
	_shrine_draft_active = false
	if _draft_modal != null:
		_draft_modal.close_draft()
	player.invuln_timer = maxf(player.invuln_timer, 0.90)
	vfx.spawn_text(player.position + Vector2(0, -68), I18n.t("🚶 婉拒血契遗物，平安离开神龛", "🚶 Declined Relics, Left Shrine Safely"), Color("#B983FF"), 18, 1.3, true)
	_release_gui_focus()


func _open_evo_draft_overlay(choices: Array) -> void:
	_draft_open = true
	_draft_is_chest = false
	_draft_is_evo = true
	_shrine_draft_active = false
	if player != null:
		player.clear_input_buffers()
	AudioSynth.stop_all_sfx()
	AudioSynth.play("achievement", -3.0, 1.1)
	if _draft_modal != null:
		_draft_modal.open_draft(false, choices, true)


func _open_draft_overlay(is_chest: bool) -> void:
	_draft_open = true
	_draft_is_chest = is_chest
	_draft_is_evo = false
	_shrine_draft_active = false
	if player != null:
		player.clear_input_buffers()
	AudioSynth.stop_all_sfx()
	AudioSynth.play("level_up" if not is_chest else "achievement", -5.0)
	if _draft_modal != null:
		_draft_modal.open_draft(_draft_is_chest, GameState.roll_draft_choices(_draft_is_chest), false)


func _reroll_draft_cards() -> void:
	if not _draft_open or _draft_is_evo or _shrine_draft_active or _paused or _run_ended or _draft_modal == null or not _draft_modal.is_guard_ready() or GameState.draft_rerolls <= 0:
		return
	GameState.draft_rerolls -= 1
	AudioSynth.play("ui_click", -4.0, 1.15)
	_draft_modal.refresh_choices(GameState.roll_draft_choices(_draft_is_chest), 0.12)


func _banish_draft_card(ch: Dictionary) -> void:
	if not _draft_open or _draft_is_evo or _shrine_draft_active or _paused or _run_ended or _draft_modal == null or not _draft_modal.is_guard_ready():
		return
	var cid := String(ch.get("id", ""))
	if not GameState.banish_choice(cid):
		return
	AudioSynth.play("hit", -5.0, 1.2)
	_draft_modal.refresh_choices(GameState.roll_draft_choices(_draft_is_chest), 0.14)


func _apply_draft_choice(ch: Dictionary) -> void:
	if not _draft_open or _paused or _run_ended or _draft_modal == null or not _draft_modal.is_guard_ready():
		return
	var kind := String(ch.get("kind", "upgrade"))
	if kind == "evolution":
		GameState.unlock_evolution(String(ch["id"]))
		AudioSynth.play("ult", -4.0, 1.12)
		vfx.spawn_starburst(player.position, 92.0, Color("#FFD166"), 14, 0.42)
		vfx.spawn_text(player.position + Vector2(0, -86), I18n.t("🌟 形态进化：%s %s!!", "🌟 Evolution: %s %s!!") % [ch["icon"], ch["title"]], Color("#FFB703"), 21, 1.8, true)
	elif kind == "buddy":
		var lv := 0
		if ch.has("replace_buddy_id"):
			lv = GameState.replace_buddy(String(ch["replace_buddy_id"]), String(ch["id"]))
		else:
			lv = GameState.add_buddy_level(ch["id"])
		AudioSynth.play("merge" if lv >= GameState.MAX_BUDDY_LEVEL else "buy", -4.0)
		_sync_buddies_from_state()
	else:
		AudioSynth.play("buy", -4.0, 1.15)
		var mods: Dictionary = ch["mods"]
		GameState.apply_upgrade_mods(mods, String(ch.get("id", "")))
		player.sync_max_hp()
		if mods.has("instant_heal"):
			player.heal(float(mods["instant_heal"]), self)
		if mods.has("instant_rage"):
			player.add_rage(float(mods["instant_rage"]), 1.0, "supply")

	_draft_open = false
	_draft_is_evo = false
	_shrine_draft_active = false
	_draft_modal.close_draft()
	_draft_grace_timer = BalanceConfig.DRAFT_GRACE_SECONDS
	player.invuln_timer = maxf(player.invuln_timer, 0.75)
	_rebuild_squad_dock()
	build_engine.check_and_announce_milestones(self)
	if hud != null and hud.tutorial_step == 2:
		_advance_tutorial(3)
	vfx.spawn_ring(player.position, 22.0, 150.0, Color("#FFD166"), 7.0, 0.42, true)
	_release_gui_focus()


func _sync_aim_button() -> void:
	if hud != null:
		hud.sync_aim_button()


func _toggle_aim_mode() -> void:
	if _paused or _draft_open or _shop_open or _shrine_open or _run_ended or _victory_celebrate_timer > 0.0:
		return
	GameState.manual_aim = not GameState.manual_aim
	AudioSynth.play("ui_click")
	_sync_aim_button()


func _toggle_pause() -> void:
	if _run_ended or _shop_open or _shrine_open or _victory_celebrate_timer > 0.0:
		return
	_paused = not _paused
	if player != null:
		player.clear_input_buffers()
	if _paused:
		AudioSynth.set_paused(true)
		_sync_audio_buttons()
		if _pause_modal != null:
			_pause_modal.open_pause(player)
	else:
		if _settings_modal != null and _settings_modal.visible:
			UIAnimator.hide_modal(_settings_modal)
		if _pause_modal != null:
			_pause_modal.close_pause()
		if not _draft_open:
			player.invuln_timer = maxf(player.invuln_timer, 0.35)
			_release_gui_focus()
		elif _draft_modal != null:
			_draft_modal.restore_focus()
		AudioSynth.set_paused(false)
		AudioSynth.play("ui_click")
