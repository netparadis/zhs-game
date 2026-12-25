class_name Duel
extends Control
# Patron düellosu: renk sırasını ezberle. Doğru = patrona mermi, yanlış/süre = sana mermi. İlk 5 yiyen düşer.
signal finished(won)
signal round_done
signal shot(at_boss)
const COLS := [Color(0.9, 0.2, 0.2), Color(0.2, 0.75, 0.3), Color(0.2, 0.45, 0.95), Color(0.95, 0.8, 0.15)]
var pads: Array = []
var seq: Array = []
var pos := 0
var input_on := false
var time_left := 0.0
var time_max := 1.0
var z_hits := 0
var b_hits := 0
var hint := false
var auto := false
var auto_t := 0.0
var _result := 0
var info: Label
var bar: ProgressBar
var z_l: Label
var b_l: Label
var boss_name := "n_boss1"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.45)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vb.grow_vertical = Control.GROW_DIRECTION_BOTH
	vb.add_theme_constant_override("separation", 12)
	add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 60)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(top)
	z_l = _lab(26, Color(0.6, 0.85, 1.0))
	b_l = _lab(26, Color(1.0, 0.55, 0.5))
	top.add_child(z_l)
	top.add_child(b_l)
	info = _lab(30)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(info)
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(420, 14)
	bar.show_percentage = false
	bar.max_value = 1.0
	vb.add_child(bar)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(grid)
	for i in 4:
		var b := Button.new()
		b.custom_minimum_size = Vector2(200, 150)
		var sb := StyleBoxFlat.new()
		sb.bg_color = COLS[i]
		sb.set_corner_radius_all(18)
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, sb)
		b.modulate = Color(0.4, 0.4, 0.4)
		b.pressed.connect(_press.bind(i))
		grid.add_child(b)
		pads.append(b)
	if hint:
		var h := _lab(18, Color(1, 0.85, 0.4))
		h.text = G.t("d_hint")
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(h)
	_pips()
	run()

func _lab(size: int, col := Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	return l

func _pips() -> void:
	z_l.text = "%s  %s%s" % [G.t("n_zeki"), "●".repeat(5 - z_hits), "○".repeat(z_hits)]
	b_l.text = "%s%s  %s" % ["○".repeat(b_hits), "●".repeat(5 - b_hits), G.t(boss_name)]

func _wait(s: float) -> void:
	await get_tree().create_timer(0.02 if auto else s).timeout

func _light(i: int, on: bool) -> void:
	(pads[i] as Button).modulate = Color(1, 1, 1) if on else Color(0.4, 0.4, 0.4)

func run() -> void:
	await _wait(0.9)
	var rnd := 0
	while z_hits < 5 and b_hits < 5:
		rnd += 1
		var n: int = mini(3 + (rnd >> 1), 7)
		seq = []
		for i in n:
			seq.append(randi() % 4)
		info.text = G.t("d_watch")
		bar.value = 1.0
		await _wait(0.8)
		for s in seq:
			_light(s, true)
			Sfx.play("pad%d" % s)
			await _wait(0.75 if hint else 0.5)
			_light(s, false)
			await _wait(0.18)
		info.text = G.t("d_go")
		pos = 0
		time_max = n * 1.1 + 2.0 + (3.0 if hint else 0.0)
		time_left = time_max
		_result = 0
		input_on = true
		await round_done
		input_on = false
		if _result == 1:
			b_hits += 1
			info.text = G.t("d_hit")
			shot.emit(true)
		else:
			z_hits += 1
			info.text = G.t("d_miss")
			shot.emit(false)
		Sfx.play("shot")
		_pips()
		await _wait(1.2)
	finished.emit(b_hits >= 5)

func _press(i: int) -> void:
	if not input_on:
		return
	Sfx.play("pad%d" % i)
	_light(i, true)
	get_tree().create_timer(0.15).timeout.connect(_light.bind(i, false))
	if seq[pos] == i:
		pos += 1
		if pos >= seq.size():
			_result = 1
			input_on = false
			round_done.emit()
	else:
		_result = -1
		input_on = false
		round_done.emit()

func _process(delta: float) -> void:
	if not input_on:
		return
	time_left -= delta
	bar.value = clamp(time_left / time_max, 0.0, 1.0)
	if auto:
		auto_t -= delta
		if auto_t <= 0.0:
			auto_t = 0.03
			_press(seq[pos])
			return
	if time_left <= 0.0:
		_result = -1
		input_on = false
		round_done.emit()
