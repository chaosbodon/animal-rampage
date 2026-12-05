extends Node

var _ui_layer: CanvasLayer = null
var _current_screen: Node = null
var _current_arena: BattleArena = null


func _ready() -> void:
	GameState.ensure_input_actions()
	_ui_layer = CanvasLayer.new()
	add_child(_ui_layer)
	_show_title_screen()


func _exit_tree() -> void:
	UITheme.clear_cache()
	ArtAssets.clear_cache()
	WorldGround.clear_cache()
	GameAtlas.clear_cache()


func _clear_current() -> void:
	AudioSynth.set_paused(false)
	if is_instance_valid(_current_screen):
		_current_screen.queue_free()
		_current_screen = null
	if is_instance_valid(_current_arena):
		_current_arena.queue_free()
		_current_arena = null


func _show_title_screen() -> void:
	_clear_current()
	AudioSynth.set_bgm_track("title")
	var screen := TitleScreen.new()
	screen.play_pressed.connect(_show_character_select)
	_ui_layer.add_child(screen)
	_current_screen = screen


func _show_character_select() -> void:
	_clear_current()
	AudioSynth.set_bgm_track("title")
	var screen := TitleSelectScreen.new()
	screen.start_run_requested.connect(_on_start_run)
	screen.back_to_title_requested.connect(_show_title_screen)
	_ui_layer.add_child(screen)
	_current_screen = screen


func _on_start_run(animal_id: String, mode_id: String = "normal") -> void:
	GameState.start_new_run(animal_id, mode_id, -1, "", GameState.preferred_starter_buddy)
	_start_open_world_run()


func _start_open_world_run() -> void:
	_clear_current()
	AudioSynth.set_bgm_track("battle")
	var arena := BattleArena.new()
	arena.run_finished.connect(_on_run_finished)
	arena.return_to_title_requested.connect(_show_title_screen)
	arena.change_animal_requested.connect(_show_character_select)
	arena.retry_requested.connect(func(): _on_start_run(GameState.animal_id, GameState.game_mode))
	add_child(arena)
	_current_arena = arena


func _on_run_finished(is_victory: bool) -> void:
	AudioSynth.set_bgm_track("victory" if is_victory else "title")
	_show_result_screen()


func _show_result_screen() -> void:
	_clear_current()
	var res := ResultScreen.new()
	res.retry_requested.connect(func(): _on_start_run(GameState.animal_id, GameState.game_mode))
	res.title_requested.connect(_show_character_select)
	res.main_menu_requested.connect(_show_title_screen)
	_ui_layer.add_child(res)
	_current_screen = res
