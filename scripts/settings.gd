class_name SettingsPanel
extends Control
# Ayarlar: müzik, efekt, kamera hassasiyeti, dil
signal closed
var card: PanelContainer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	G.lang_changed.connect(_build)
	_build()
	Sfx.play("open")

func _row(vb: VBoxContainer, ico: String, key: String, val: float, lo: float, hi: float, fn: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	vb.add_child(h)
	h.add_child(GameUI.Ico.new(ico, 40, Sk.GOLD))
	var l := Sk.label(G.t(key), 28)
	l.custom_minimum_size = Vector2(300, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = val
	s.custom_minimum_size = Vector2(320, 48)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(fn)
	s.drag_ended.connect(func(_c): 
		G.save()
		Sfx.play("click"))
	h.add_child(s)

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	card = PanelContainer.new()
	var sb := Sk.glass(24, 30)
	sb.bg_color = Color(0.05, 0.045, 0.09, 0.95)
	sb.border_color = Sk.GOLD_D
	sb.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", sb)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 20)
	card.add_child(vb)
	var ttl := Sk.label(G.t("settings"), 44, Sk.GOLD, true)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)
	_row(vb, "music", "music", G.vol_music, 0.0, 1.0, func(v: float):
		G.vol_music = v
		Sfx.apply_volumes())
	_row(vb, "sound", "sfxv", G.vol_sfx, 0.0, 1.0, func(v: float):
		G.vol_sfx = v
		Sfx.apply_volumes())
	_row(vb, "look", "sens", G.sens, 0.4, 2.0, func(v: float): G.sens = v)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	hb.add_child(FancyButton.make(G.t("lang"), "globe", G.toggle_lang, 340.0))
	hb.add_child(FancyButton.make(G.t("close"), "back", func():
		Sfx.play("close")
		closed.emit()
		queue_free(), 300.0))
	if Sfx.credits != "":
		var cr := Sk.label(G.t("credits") + "\n" + Sfx.credits.strip_edges(), 13, Sk.DIM)
		cr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(cr)
	card.modulate.a = 0.0
	card.scale = Vector2(0.92, 0.92)
	await get_tree().process_frame
	card.pivot_offset = card.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(card, "modulate:a", 1.0, 0.2)
	tw.tween_property(card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
