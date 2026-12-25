class_name GameUI
extends CanvasLayer
# HUD, altyazı, diyalog, geçiş efektleri
signal advanced
signal skip_pressed
signal pause_pressed
var root: Control
var hud: Control
var coin_l: Label
var hp_bar: ProgressBar
var stat_p: PanelContainer
var obj_p: PanelContainer
var obj_l: Label
var obj_key := ""
var minimap: MiniMap
var mono_p: PanelContainer
var mono_l: Label
var mono_t := 0.0
var dlg: PanelContainer
var dlg_pic: TextureRect
var dlg_name: Label
var dlg_text: Label
var fade_r: ColorRect
var title_l: Label
var cap_l: Label
var skip_b: Button
var pause_b: Button
var auto_t := -1.0
var dlg_open := false
var _open_frame := 0

class Ico extends Control:
	var n := ""
	var col := Sk.CREAM
	func _init(name_v: String, size_v: float, col_v := Sk.CREAM) -> void:
		n = name_v
		col = col_v
		custom_minimum_size = Vector2(size_v, size_v)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		Sk.icon(self, n, size / 2.0, min(size.x, size.y) * 0.45, col)

class IconBtn extends Button:
	var n := ""
	func _init(name_v: String, size_v: float) -> void:
		n = name_v
		custom_minimum_size = Vector2(size_v, size_v)
		var sb := Sk.glass(int(size_v / 2.0), 0)
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, sb)
		button_down.connect(func(): Sfx.play("click"))
	func _draw() -> void:
		Sk.icon(self, n, size / 2.0, size.x * 0.24, Sk.GOLD)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Sk.theme()
	add_child(root)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)
	# sol üst: can + altın
	stat_p = PanelContainer.new()
	stat_p.add_theme_stylebox_override("panel", Sk.glass(18, 14))
	stat_p.position = Vector2(24, 20)
	stat_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(stat_p)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	stat_p.add_child(sv)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 10)
	sv.add_child(r1)
	r1.add_child(Ico.new("heart", 34, Sk.RED))
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(230, 22)
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.show_percentage = false
	hp_bar.value = 100
	r1.add_child(hp_bar)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 10)
	sv.add_child(r2)
	r2.add_child(Ico.new("coin", 34))
	coin_l = Sk.label("0", 30, Sk.GOLD)
	r2.add_child(coin_l)
	# üst orta: hedef
	obj_p = PanelContainer.new()
	obj_p.add_theme_stylebox_override("panel", Sk.glass(22, 12))
	obj_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	obj_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	obj_p.position.y = 20
	obj_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(obj_p)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 10)
	obj_p.add_child(oh)
	oh.add_child(Ico.new("pin", 30, Sk.GOLD))
	obj_l = Sk.label("", 26)
	oh.add_child(obj_l)
	obj_p.visible = false
	# sağ üst: harita + duraklat
	minimap = MiniMap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-192, 20)
	hud.add_child(minimap)
	pause_b = IconBtn.new("pause", 64)
	pause_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_b.position = Vector2(-272, 22)
	pause_b.pressed.connect(func(): pause_pressed.emit())
	hud.add_child(pause_b)

	mono_p = PanelContainer.new()
	var ms := Sk.glass(16, 14)
	ms.border_width_left = 4
	ms.border_color = Sk.VIOLET
	mono_p.add_theme_stylebox_override("panel", ms)
	mono_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mono_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mono_p.position.y = 96
	mono_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(mono_p)
	mono_l = Sk.label("", 26, Color(0.93, 0.92, 0.98))
	mono_l.custom_minimum_size = Vector2(620, 0)
	mono_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mono_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mono_p.add_child(mono_l)
	mono_p.visible = false

	dlg = PanelContainer.new()
	var ds := Sk.glass(20, 20)
	ds.bg_color = Color(0.03, 0.025, 0.06, 0.9)
	ds.border_color = Sk.GOLD_D
	ds.set_border_width_all(2)
	dlg.add_theme_stylebox_override("panel", ds)
	dlg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dlg.offset_left = 200
	dlg.offset_right = -200
	dlg.offset_top = -210
	dlg.offset_bottom = -28
	dlg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dlg)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	dlg.add_child(hb)
	dlg_pic = TextureRect.new()
	dlg_pic.custom_minimum_size = Vector2(120, 150)
	dlg_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hb.add_child(dlg_pic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	dlg_name = Sk.label("", 26, Sk.GOLD, true)
	vb.add_child(dlg_name)
	dlg_text = Sk.label("", 32)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(dlg_text)
	dlg.visible = false

	cap_l = Sk.label("", 30, Sk.CREAM, false, 6)
	cap_l.position = Vector2(44, 44)
	root.add_child(cap_l)

	fade_r = ColorRect.new()
	fade_r.color = Color(0, 0, 0, 0)
	fade_r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_r)
	title_l = Sk.label("", 110, Sk.GOLD, true, 10)
	title_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_l.modulate.a = 0.0
	root.add_child(title_l)
	skip_b = Button.new()
	skip_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_b.position = Vector2(-190, 20)
	skip_b.custom_minimum_size = Vector2(160, 64)
	skip_b.pressed.connect(func():
		Sfx.play("click")
		skip_pressed.emit())
	skip_b.visible = false
	root.add_child(skip_b)
	G.lang_changed.connect(refresh)
	refresh()
	show_hud(false)

func refresh() -> void:
	skip_b.text = G.t("skip")
	if obj_key != "":
		obj_l.text = G.t(obj_key)
	set_coins(G.coins)

func show_hud(on: bool) -> void:
	hud.visible = on

func show_stats(on: bool) -> void:
	stat_p.visible = on

func set_coins(n: int) -> void:
	coin_l.text = str(n)

func set_hp(v: float) -> void:
	hp_bar.value = v

func objective(key: String) -> void:
	obj_key = key
	obj_l.text = G.t(key) if key != "" else ""
	obj_p.visible = key != ""
	obj_p.reset_size()
	if key != "":
		obj_p.modulate.a = 0.0
		create_tween().tween_property(obj_p, "modulate:a", 1.0, 0.5)

func objective_text(txt: String) -> void:
	obj_key = ""
	obj_l.text = txt
	obj_p.visible = true
	obj_p.reset_size()

func caption(key: String) -> void:
	cap_l.text = G.t(key) if key != "" else ""

func mono(key: String, dur := 5.0) -> void:
	mono_l.text = G.t(key)
	mono_p.visible = true
	mono_p.reset_size()
	mono_p.modulate.a = 0.0
	create_tween().tween_property(mono_p, "modulate:a", 1.0, 0.35)
	mono_t = dur

func say(speaker: String, key: String, auto := 0.0) -> void:
	dlg_name.text = G.t("n_" + speaker)
	dlg_text.text = G.t(key)
	var tex: Texture2D = G.portraits.get(speaker, null)
	dlg_pic.texture = tex
	dlg_pic.visible = tex != null
	dlg.visible = true
	dlg.modulate.a = 0.0
	create_tween().tween_property(dlg, "modulate:a", 1.0, 0.2)
	dlg_open = true
	_open_frame = Engine.get_process_frames()
	auto_t = auto if auto > 0.0 else -1.0
	await advanced
	dlg.visible = false
	dlg_open = false

func close_dialog() -> void:
	dlg.visible = false
	dlg_open = false
	mono_p.visible = false
	cap_l.text = ""
	title_l.modulate.a = 0.0

func fade(to: float, dur := 0.6) -> void:
	var tw := create_tween()
	tw.tween_property(fade_r, "color:a", to, dur)
	await tw.finished

func title(text: String, hold := 2.5) -> void:
	title_l.text = text
	var tw := create_tween()
	tw.tween_property(title_l, "modulate:a", 1.0, 1.2)
	tw.tween_interval(hold)
	tw.tween_property(title_l, "modulate:a", 0.0, 0.8)
	await tw.finished

func _process(delta: float) -> void:
	if mono_t > 0.0:
		mono_t -= delta
		if mono_t <= 0.0:
			mono_p.visible = false
	if dlg_open and auto_t > 0.0:
		auto_t -= delta
		if auto_t <= 0.0:
			auto_t = -1.0
			advanced.emit()

func _input(e: InputEvent) -> void:
	if not dlg_open or get_tree().paused:
		return
	if Engine.get_process_frames() - _open_frame < 6:
		return
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventKey and e.pressed and e.keycode == KEY_ENTER):
		auto_t = -1.0
		advanced.emit()
