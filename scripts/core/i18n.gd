extends Node

signal language_changed(new_lang: String)

const _I18nData := preload("res://scripts/core/i18n_data.gd")

static var lang: String = "en"


static func is_zh() -> bool:
	return lang == "zh"


static func is_en() -> bool:
	return lang != "zh"


static func t(zh: String, en: String) -> String:
	return zh if lang == "zh" else en


static func tx(s: String) -> String:
	if lang == "zh" or s.is_empty():
		return s
	return String(_I18nData.EN_MAP.get(s, s))


static func tx_arr(arr: Array) -> Array[String]:
	var out: Array[String] = []
	for item in arr:
		out.append(tx(String(item)))
	return out


func _ready() -> void:
	var initial := _detect_initial_lang()
	lang = initial
	_apply_window_title()


func _detect_initial_lang() -> String:
	# 1. Explicit URL parameter on Web (?lang=zh or ?lang=en) takes highest priority
	if OS.has_feature("web"):
		var url_lang: Variant = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('lang') || ''")
		var ul := String(url_lang).strip_edges().to_lower()
		if ul == "zh" or ul == "en":
			if SaveManager != null:
				SaveManager.set_setting("language", ul)
			JavaScriptBridge.eval("try{localStorage.setItem('ar_lang','%s')}catch(e){}" % ul)
			return ul
	# 2. Saved in-game preference
	if SaveManager != null:
		var saved := String(SaveManager.get_setting("language", "")).strip_edges().to_lower()
		if saved == "zh" or saved == "en":
			return saved
	# 3. Shared browser localStorage preference (synced with website homepage)
	if OS.has_feature("web"):
		var ls_lang: Variant = JavaScriptBridge.eval("try{localStorage.getItem('ar_lang')||''}catch(e){''}")
		var ll := String(ls_lang).strip_edges().to_lower()
		if ll == "zh" or ll == "en":
			return ll
	# 4. Default to English
	return "en"


func set_lang(new_lang: String, save_pref: bool = true) -> void:
	var normalized := "zh" if new_lang.strip_edges().to_lower() == "zh" else "en"
	var changed := (lang != normalized)
	lang = normalized
	if save_pref and SaveManager != null:
		SaveManager.set_setting("language", lang)
	if save_pref and OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.setItem('ar_lang','%s')}catch(e){}" % lang)
	_apply_window_title()
	if changed:
		language_changed.emit(lang)


func toggle_lang() -> void:
	set_lang("zh" if lang == "en" else "en", true)


func _apply_window_title() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_title(
		"毛绒大暴走：逃离喧嚣 (Animal Rampage)" if lang == "zh" else "Animal Rampage: Escape the Noise"
	)
