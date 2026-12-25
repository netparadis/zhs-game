extends Node
# Global oyun durumu
signal lang_changed
const SAVE := "user://save.cfg"
var lang := "tr"
var coins := 0
var sens := 1.0
var vol_music := 0.6
var vol_sfx := 0.9
var talked_kadir := false
var portraits := {}

func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE) == OK:
		lang = str(cf.get_value("g", "lang", "tr"))
		coins = int(cf.get_value("g", "coins", 0))
		sens = float(cf.get_value("g", "sens", 1.0))
		vol_music = float(cf.get_value("g", "vol_music", 0.6))
		vol_sfx = float(cf.get_value("g", "vol_sfx", 0.9))

func save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("g", "lang", lang)
	cf.set_value("g", "coins", coins)
	cf.set_value("g", "sens", sens)
	cf.set_value("g", "vol_music", vol_music)
	cf.set_value("g", "vol_sfx", vol_sfx)
	cf.save(SAVE)

func t(key: String) -> String:
	if Strings.S.has(key):
		var a: Array = Strings.S[key]
		return str(a[1] if lang == "fa" else a[0])
	return key

func toggle_lang() -> void:
	lang = "fa" if lang == "tr" else "tr"
	save()
	lang_changed.emit()
