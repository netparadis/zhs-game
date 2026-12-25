class_name GameUI
extends CanvasLayer
# HUD, altyazı, diyalog, geçiş efektleri
signal advanced
signal skip_pressed
signal pause_pressed
var hud: Control
var coin_l: Label
var hp_bar: ProgressBar
var obj_l: Label
var obj_key := ""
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

func _sb(c: Color, radius := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(14)
	return s

func _lab(size: int, col := Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	coin_l = _lab(24, Color(1, 0.85, 0.3))
	coin_l.position = Vector2(24, 16)
	hud.add_child(coin_l)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(24, 56)
	hp_bar.size = Vector2(220, 18)
	hp_bar.show_percentage = false
	hp_bar.add_theme_stylebox_override("fill", _sb(Color(0.85, 0.2, 0.2), 6))
	hp_bar.add_theme_stylebox_override("background", _sb(Color(0, 0, 0, 0.5), 6))
	hud.add_child(hp_bar)
	obj_l = _lab(22)
	obj_l.set_anchors_preset(Control.PRESET_CENTER_TOP)
	obj_l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	obj_l.position.y = 14
	obj_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(obj_l)
	pause_b = Button.new()
	pause_b.text = "II"
	pause_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_b.position = Vector2(-70, 12)
	pause_b.custom_minimum_size = Vector2(54, 48)
	pause_b.pressed.connect(func(): pause_pressed.emit())
	hud.add_child(pause_b)

	mono_p = PanelContainer.new()
	mono_p.add_theme_stylebox_override("panel", _sb(Color(0, 0, 0, 0.55)))
	mono_p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	mono_p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	mono_p.position.y = 64
	mono_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mono_p)
	mono_l = _lab(22, Color(0.92, 0.92, 0.85))
	mono_l.custom_minimum_size = Vector2(560, 0)
	mono_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mono_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mono_p.add_child(mono_l)
	mono_p.visible = false

	dlg = PanelContainer.new()
	dlg.add_theme_stylebox_override("panel", _sb(Color(0.03, 0.03, 0.05, 0.82)))
	dlg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dlg.offset_left = 220
	dlg.offset_right = -220
	dlg.offset_top = -190
	dlg.offset_bottom = -24
	dlg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dlg)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	dlg.add_child(hb)
	dlg_pic = TextureRect.new()
	dlg_pic.custom_minimum_size = Vector2(110, 138)
	dlg_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hb.add_child(dlg_pic)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	dlg_name = _lab(22, Color(1, 0.8, 0.35))
	vb.add_child(dlg_name)
	dlg_text = _lab(26)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(dlg_text)
	dlg.visible = false

	cap_l = _lab(26, Color(0.9, 0.9, 0.9))
	cap_l.set_anchors_preset(Control.PRESET_TOP_LEFT)
	cap_l.position = Vector2(40, 40)
	add_child(cap_l)

	fade_r = ColorRect.new()
	fade_r.color = Color(0, 0, 0, 0)
	fade_r.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_r)
	title_l = _lab(96, Color(0.95, 0.9, 0.8))
	title_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_l.modulate.a = 0.0
	add_child(title_l)
	skip_b = Button.new()
	skip_b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip_b.position = Vector2(-150, 16)
	skip_b.custom_minimum_size = Vector2(130, 52)
	skip_b.add_theme_font_size_override("font_size", 22)
	skip_b.pressed.connect(func(): skip_pressed.emit())
	skip_b.visible = false
	add_child(skip_b)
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

func set_coins(n: int) -> void:
	coin_l.text = "● %d" % n

func set_hp(v: float) -> void:
	hp_bar.value = v

func objective(key: String) -> void:
	obj_key = key
	obj_l.text = G.t(key) if key != "" else ""

func caption(key: String) -> void:
	cap_l.text = G.t(key) if key != "" else ""

func mono(key: String, dur := 5.0) -> void:
	mono_l.text = G.t(key)
	mono_p.visible = true
	mono_p.reset_size()
	mono_t = dur

func say(speaker: String, key: String, auto := 0.0) -> void:
	dlg_name.text = G.t("n_" + speaker)
	dlg_text.text = G.t(key)
	var tex: Texture2D = G.portraits.get(speaker, null)
	dlg_pic.texture = tex
	dlg_pic.visible = tex != null
	dlg.visible = true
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
