extends Node

signal settings_changed

const SFX_SAMPLE_RATE := 44100
const POOL_SIZE := 12
const PRIORITY_POOL_SIZE := 6
const MAX_ACTIVE_NORMAL_SFX := 6
const BGM_CROSSFADE_SEC := 0.65

const HIGH_PRIORITY_CLIPS := {
	"ult": true,
	"level_up": true,
	"boss_boom": true,
	"boss_phase2": true,
	"victory": true,
	"defeat": true,
	"silence_bonus": true,
	"shield_shatter": true,
	"fusion_boom": true,
	"achievement": true,
	"buy": true,
	"player_hurt": true,
	"splash": true,
	"onsen": true,
	"heavy_hit": true,
}

# Cooldowns across ALL repeatable combat clips prevent dense-swarm mud & chatter!
const CLIP_COOLDOWNS_MS := {
	"hit": 62,
	"heavy_hit": 105,
	"melee": 85,
	"shoot": 72,
	"crit": 95,
	"enemy_pop": 78,
	"pickup": 68,
	"coin": 68,
	"heal": 115,
	"skill": 110,
	"bike_bell": 120,
	"spring": 130,
	"splash": 140,
	"boss_boom": 145,
	"fusion_boom": 150,
	"player_hurt": 190,
	"ui_hover": 45,
}

# Multi-variation banks for high-frequency combat actions (eliminates robotic machine-gun repetition!)
const VARIANT_COUNTS := {
	"hit": 3,
	"heavy_hit": 2,
	"crit": 3,
	"melee": 3,
	"shoot": 3,
	"enemy_pop": 3,
}

const SINGLE_CLIPS := [
	"ui_click", "ui_hover", "pet",
	"bark_shiba", "meow_cat", "squeak_hamster", "chime_capy",
	"player_hurt", "pickup", "coin", "heal", "buy", "merge",
	"bike_bell", "spring", "splash", "skill", "onsen",
	"ult", "shield_shatter", "fusion_boom", "boss_phase2",
	"silence_bonus", "level_up", "boss_boom", "victory", "defeat", "achievement",
]

# C-major pentatonic ratios for pleasant, never-dissonant pickup streaks!
const PENTATONIC_RATIOS := [1.0, 1.12246, 1.25992, 1.49831, 1.68179]

var sfx_enabled: bool = true
var bgm_enabled: bool = true
var master_volume: float = 0.90
var bgm_volume: float = 0.78
var sfx_volume: float = 0.88
var paused: bool = false
var current_track: String = "title"

var _clips: Dictionary = {}          # clip_name -> AudioStreamWAV (primary stream for tests/single clips)
var _clip_variants: Dictionary = {}  # clip_name -> Array[AudioStreamWAV]
var _last_variant_idx: Dictionary = {}
var _bgm_tracks: Dictionary = {}     # "title", "battle", "boss", "victory" -> AudioStreamWAV
var _players: Array[AudioStreamPlayer] = []
var _priority_players: Array[AudioStreamPlayer] = []
var _prio_index: int = 0
var _clip_last_ms: Dictionary = {}
var _bgm_player: AudioStreamPlayer = null
var _bgm_fade_out_player: AudioStreamPlayer = null
var _bgm_crossfade_t: float = 1.0
var _pickup_streak: int = 0
var _pickup_reset_timer: float = 0.0
var _sfx_bus_name: String = "Master"
var _bgm_bus_name: String = "Master"
var _has_played_audio: bool = false
var _cleaned_up: bool = false


func _is_audio_output_disabled() -> bool:
	return DisplayServer.get_name() == "headless" or AudioServer.get_driver_name() == "Dummy"


func _ready() -> void:
	if SaveManager != null:
		bgm_enabled = bool(SaveManager.audio_prefs.get("bgm_enabled", true))
		sfx_enabled = bool(SaveManager.audio_prefs.get("sfx_enabled", true))
		master_volume = clampf(float(SaveManager.audio_prefs.get("master_volume", 0.90)), 0.0, 1.0)
		bgm_volume = clampf(float(SaveManager.audio_prefs.get("bgm_volume", 0.78)), 0.0, 1.0)
		sfx_volume = clampf(float(SaveManager.audio_prefs.get("sfx_volume", 0.88)), 0.0, 1.0)

	_setup_audio_buses()

	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = _sfx_bus_name
		add_child(p)
		_players.append(p)
	for i in range(PRIORITY_POOL_SIZE):
		var pp := AudioStreamPlayer.new()
		pp.bus = _sfx_bus_name
		add_child(pp)
		_priority_players.append(pp)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = _bgm_bus_name
	add_child(_bgm_player)
	_bgm_fade_out_player = AudioStreamPlayer.new()
	_bgm_fade_out_player.bus = _bgm_bus_name
	add_child(_bgm_fade_out_player)

	if not tree_exiting.is_connected(_on_tree_exiting):
		tree_exiting.connect(_on_tree_exiting)
	_load_studio_assets()
	_apply_bgm_volume()
	set_bgm_track("title", true)


func _setup_audio_buses() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		var has_limiter := false
		for ei in range(AudioServer.get_bus_effect_count(master_idx)):
			if AudioServer.get_bus_effect(master_idx, ei) is AudioEffectLimiter:
				has_limiter = true
				break
		if not has_limiter:
			var lim := AudioEffectLimiter.new()
			lim.ceiling_db = -1.2
			lim.threshold_db = -2.8
			lim.soft_clip_db = 2.0
			AudioServer.add_bus_effect(master_idx, lim)

	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx < 0:
		AudioServer.add_bus()
		sfx_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(sfx_idx, "SFX")
		AudioServer.set_bus_send(sfx_idx, "Master")
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 13500.0
		lp.resonance = 0.5
		AudioServer.add_bus_effect(sfx_idx, lp)
	_sfx_bus_name = "SFX"

	var bgm_idx := AudioServer.get_bus_index("BGM")
	if bgm_idx < 0:
		AudioServer.add_bus()
		bgm_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bgm_idx, "BGM")
		AudioServer.set_bus_send(bgm_idx, "Master")
		var blp := AudioEffectLowPassFilter.new()
		blp.cutoff_hz = 10500.0
		blp.resonance = 0.45
		AudioServer.add_bus_effect(bgm_idx, blp)
	_bgm_bus_name = "BGM"


func _load_wav(res_path: String, enable_loop: bool = false) -> AudioStreamWAV:
	if not ResourceLoader.exists(res_path):
		return null
	var st := load(res_path) as AudioStreamWAV
	if st == null:
		return null
	if enable_loop:
		var dup := st.duplicate() as AudioStreamWAV
		dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
		dup.loop_begin = 0
		# Stereo 16-bit = 4 bytes per frame; Mono 16-bit = 2 bytes per frame
		var bytes_per_frame := (4 if dup.stereo else 2) if dup.format == AudioStreamWAV.FORMAT_16_BITS else (2 if dup.stereo else 1)
		dup.loop_end = dup.data.size() / maxi(1, bytes_per_frame)
		return dup
	return st


func _load_studio_assets() -> void:
	_clips.clear()
	_clip_variants.clear()
	_bgm_tracks.clear()

	# 1. Load multi-variant combat Foley banks
	for base_name in VARIANT_COUNTS.keys():
		var cnt: int = int(VARIANT_COUNTS[base_name])
		var bank: Array[AudioStreamWAV] = []
		for vi in range(cnt):
			var wav := _load_wav("res://assets/audio/%s_%d.wav" % [base_name, vi], false)
			if wav != null:
				bank.append(wav)
		if bank.size() > 0:
			_clip_variants[base_name] = bank
			_clips[base_name] = bank[0]

	# 2. Load single studio SFX clips
	for cname in SINGLE_CLIPS:
		var wav := _load_wav("res://assets/audio/%s.wav" % cname, false)
		if wav != null:
			_clips[cname] = wav

	# 3. Load 4 Stereo Multi-Track BGM Loops
	for tname in ["title", "battle", "boss", "victory"]:
		var bwav := _load_wav("res://assets/audio/bgm_%s.wav" % tname, true)
		if bwav != null:
			_bgm_tracks[tname] = bwav


func _stop_all_players(clear_streams: bool = false) -> void:
	for bp in [_bgm_player, _bgm_fade_out_player]:
		if is_instance_valid(bp):
			bp.stop()
			if clear_streams:
				bp.stream = null
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			if clear_streams:
				p.stream = null
	for pp in _priority_players:
		if is_instance_valid(pp):
			pp.stop()
			if clear_streams:
				pp.stream = null


func _drain_audio_server_on_exit() -> void:
	if not _has_played_audio or _is_audio_output_disabled():
		return
	var max_wait_ms := clampi(int(ceil(AudioServer.get_output_latency() * 4000.0)), 40, 80)
	var start_ms := Time.get_ticks_msec()
	var prev_mix := AudioServer.get_time_since_last_mix()
	var mix_wraps := 0
	while mix_wraps < 2 and (Time.get_ticks_msec() - start_ms) < max_wait_ms:
		OS.delay_msec(2)
		var cur_mix := AudioServer.get_time_since_last_mix()
		if cur_mix < prev_mix:
			mix_wraps += 1
		prev_mix = cur_mix
	_has_played_audio = false


func _cleanup_on_exit(drain_audio: bool = true) -> void:
	if _cleaned_up:
		return
	_cleaned_up = true
	_stop_all_players(true)
	_clips.clear()
	_clip_variants.clear()
	_bgm_tracks.clear()
	_last_variant_idx.clear()
	_clip_last_ms.clear()
	if drain_audio:
		_drain_audio_server_on_exit()


func _on_tree_exiting() -> void:
	_stop_all_players(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_stop_all_players(false)
	elif what == NOTIFICATION_PREDELETE:
		_cleanup_on_exit(false)


func _exit_tree() -> void:
	_cleanup_on_exit(true)


func _process(delta: float) -> void:
	if paused:
		return
	var dt := minf(delta, 0.05)
	if _pickup_reset_timer > 0.0:
		_pickup_reset_timer -= dt
		if _pickup_reset_timer <= 0.0:
			_pickup_streak = 0
	if _bgm_crossfade_t < 1.0:
		_bgm_crossfade_t = minf(1.0, _bgm_crossfade_t + dt / BGM_CROSSFADE_SEC)
		_apply_bgm_volume()
		if _bgm_crossfade_t >= 1.0 and _bgm_fade_out_player != null:
			_bgm_fade_out_player.stop()


func _effective_sfx_db(base_db: float) -> float:
	var lin := master_volume * sfx_volume
	if lin <= 0.001:
		return -80.0
	return clampf(base_db - 1.5 + linear_to_db(lin), -60.0, -1.0)


func _apply_bgm_volume() -> void:
	var base_lin := master_volume * bgm_volume
	if _bgm_player != null:
		var in_lin := base_lin * sqrt(clampf(_bgm_crossfade_t, 0.0, 1.0))
		_bgm_player.volume_db = -80.0 if in_lin <= 0.001 else (-12.5 + linear_to_db(in_lin))
	if _bgm_fade_out_player != null and _bgm_fade_out_player.playing:
		var out_lin := base_lin * sqrt(clampf(1.0 - _bgm_crossfade_t, 0.0, 1.0))
		_bgm_fade_out_player.volume_db = -80.0 if out_lin <= 0.001 else (-12.5 + linear_to_db(out_lin))


func set_volumes(p_master: float, p_bgm: float, p_sfx: float, persist: bool = true) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	bgm_volume = clampf(p_bgm, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	_apply_bgm_volume()
	if SaveManager != null:
		SaveManager.audio_prefs["master_volume"] = master_volume
		SaveManager.audio_prefs["bgm_volume"] = bgm_volume
		SaveManager.audio_prefs["sfx_volume"] = sfx_volume
		if persist:
			SaveManager.request_save()
	settings_changed.emit()


func save_audio_prefs() -> void:
	if SaveManager != null:
		SaveManager.audio_prefs["master_volume"] = master_volume
		SaveManager.audio_prefs["bgm_volume"] = bgm_volume
		SaveManager.audio_prefs["sfx_volume"] = sfx_volume
		SaveManager.request_save()


func set_bgm_track(track_name: String, force: bool = false) -> void:
	if not _bgm_tracks.has(track_name):
		return
	if not force and current_track == track_name and _bgm_player != null and _bgm_player.playing:
		return
	current_track = track_name
	if _bgm_player == null:
		return
	if not force and bgm_enabled and not paused and _bgm_player.playing and _bgm_fade_out_player != null:
		var prev := _bgm_player
		_bgm_player = _bgm_fade_out_player
		_bgm_fade_out_player = prev
		_bgm_crossfade_t = 0.02
	else:
		_bgm_crossfade_t = 1.0
		if _bgm_fade_out_player != null:
			_bgm_fade_out_player.stop()
	_bgm_player.stream = _bgm_tracks[track_name]
	_apply_bgm_volume()
	if bgm_enabled and not paused:
		_bgm_player.stream_paused = false
		if not _is_audio_output_disabled():
			_has_played_audio = true
			_bgm_player.play()
	elif paused:
		_bgm_player.stream_paused = true


func stop_all_sfx() -> void:
	for p in _players:
		p.stop()
	for pp in _priority_players:
		pp.stop()


func set_paused(is_paused: bool) -> void:
	if paused == is_paused:
		return
	paused = is_paused
	if paused:
		if _bgm_player != null:
			_bgm_player.stream_paused = true
		if _bgm_fade_out_player != null:
			_bgm_fade_out_player.stream_paused = true
		stop_all_sfx()
	else:
		if _bgm_fade_out_player != null:
			_bgm_fade_out_player.stop()
			_bgm_crossfade_t = 1.0
		if _bgm_player != null:
			_apply_bgm_volume()
			_bgm_player.stream_paused = false
			if bgm_enabled:
				if not _is_audio_output_disabled() and not _bgm_player.playing:
					_has_played_audio = true
					_bgm_player.play()
			else:
				_bgm_player.stop()


func toggle_bgm() -> bool:
	bgm_enabled = not bgm_enabled
	if bgm_enabled:
		if not paused:
			_bgm_crossfade_t = 1.0
			_apply_bgm_volume()
			_bgm_player.stream_paused = false
			if not _is_audio_output_disabled() and not _bgm_player.playing:
				_has_played_audio = true
				_bgm_player.play()
	else:
		_bgm_player.stop()
		_bgm_player.stream_paused = false
		if _bgm_fade_out_player != null:
			_bgm_fade_out_player.stop()
	if SaveManager != null:
		SaveManager.set_audio_pref("bgm_enabled", bgm_enabled)
	settings_changed.emit()
	return bgm_enabled


func toggle_sfx() -> bool:
	sfx_enabled = not sfx_enabled
	if not sfx_enabled:
		stop_all_sfx()
	if SaveManager != null:
		SaveManager.set_audio_pref("sfx_enabled", sfx_enabled)
	settings_changed.emit()
	return sfx_enabled


func _pick_idle_player(pool: Array[AudioStreamPlayer], is_priority: bool) -> AudioStreamPlayer:
	var active_count := 0
	var idle_pick: AudioStreamPlayer = null
	for p in pool:
		if p.playing:
			active_count += 1
		elif idle_pick == null:
			idle_pick = p
	if not is_priority and active_count >= MAX_ACTIVE_NORMAL_SFX:
		return null
	if idle_pick != null:
		return idle_pick
	if is_priority:
		var stolen := pool[_prio_index]
		_prio_index = (_prio_index + 1) % pool.size()
		return stolen
	return null


func _pick_stream(clip_name: String) -> AudioStreamWAV:
	if _clip_variants.has(clip_name):
		var bank: Array = _clip_variants[clip_name]
		if bank.size() > 1:
			var prev := int(_last_variant_idx.get(clip_name, -1))
			var idx := randi() % bank.size()
			if idx == prev:
				idx = (idx + 1) % bank.size()
			_last_variant_idx[clip_name] = idx
			return bank[idx] as AudioStreamWAV
		return bank[0] as AudioStreamWAV
	return _clips.get(clip_name, null) as AudioStreamWAV


const UI_CLIPS_ALLOWED_WHILE_PAUSED := {
	"ui_click": true,
	"ui_hover": true,
	"pet": true,
	"buy": true,
}

func play(clip_name: String, volume_db: float = -6.0, pitch_scale: float = 1.0) -> void:
	if (paused and not UI_CLIPS_ALLOWED_WHILE_PAUSED.has(clip_name)) or not sfx_enabled or not _clips.has(clip_name):
		return
	if master_volume * sfx_volume <= 0.005:
		return
	if CLIP_COOLDOWNS_MS.has(clip_name):
		var now_ms := Time.get_ticks_msec()
		var last_ms := int(_clip_last_ms.get(clip_name, -9999))
		if now_ms - last_ms < int(CLIP_COOLDOWNS_MS[clip_name]):
			return
		_clip_last_ms[clip_name] = now_ms

	var is_prio := HIGH_PRIORITY_CLIPS.has(clip_name)
	var p := _pick_idle_player(_priority_players if is_prio else _players, is_prio)
	if p == null:
		return
	var stream := _pick_stream(clip_name)
	if stream == null:
		return
	p.stream = stream
	p.volume_db = _effective_sfx_db(volume_db)
	p.pitch_scale = clampf(pitch_scale, 0.78, 1.55)
	if not _is_audio_output_disabled():
		_has_played_audio = true
		p.play()


func play_ui_test() -> void:
	if not sfx_enabled or master_volume * sfx_volume <= 0.005:
		return
	var p := _pick_idle_player(_priority_players, true)
	if p == null:
		return
	p.stream = _clips.get("pet", _clips.get("ui_click"))
	p.volume_db = _effective_sfx_db(-6.0)
	p.pitch_scale = 1.0
	if not _is_audio_output_disabled():
		_has_played_audio = true
		p.play()


func play_hero_voice(animal_id: String) -> void:
	match animal_id:
		"shiba": play("bark_shiba", -5.5, randf_range(0.96, 1.05))
		"cat": play("meow_cat", -5.5, randf_range(0.96, 1.06))
		"hamster": play("squeak_hamster", -6.0, randf_range(0.96, 1.06))
		"capybara": play("chime_capy", -5.5, randf_range(0.98, 1.04))


func play_pickup() -> void:
	var pitch: float = float(PENTATONIC_RATIOS[mini(_pickup_streak, PENTATONIC_RATIOS.size() - 1)])
	_pickup_streak = mini(_pickup_streak + 1, PENTATONIC_RATIOS.size() - 1)
	_pickup_reset_timer = 0.48
	play("pickup", -9.5, pitch)


func play_coin() -> void:
	var pitch: float = float(PENTATONIC_RATIOS[mini(_pickup_streak, PENTATONIC_RATIOS.size() - 1)])
	_pickup_streak = mini(_pickup_streak + 1, PENTATONIC_RATIOS.size() - 1)
	_pickup_reset_timer = 0.48
	play("coin", -7.5, clampf(pitch, 1.0, 1.26))
