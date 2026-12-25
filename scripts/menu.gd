class_name MainMenu
extends Control
# Ana menü: arkada canlı 3B sokak, önde animasyonlu başlık ve düğmeler
signal play
signal settings
var col: VBoxContainer
var title_l: Label
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	G.lang_changed.connect(_build)
	_build()

func _build() -> void:
	for c in get_children():
		c.queue_free()
	var rtl := G.lang == "fa"
	# kenar gölgesi (metin tarafı)
	var g := Gradient.new()
	g.set_color(0, Color(Sk.BG.r, Sk.BG.g, Sk.BG.b, 0.96))
	g.set_color(1, Color(Sk.BG.r, Sk.BG.g, Sk.BG.b, 0.0))
	g.add_point(0.45, Color(Sk.BG.r, Sk.BG.g, Sk.BG.b, 0.7))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(1, 0) if rtl else Vector2(0, 0)
	gt.fill_to = Vector2(0.3, 0) if rtl else Vector2(0.7, 0)
	var shade := TextureRect.new()
	shade.texture = gt
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# alt karartma
	var g2 := Gradient.new()
	g2.set_color(0, Color(0, 0, 0, 0.0))
	g2.set_color(1, Color(0, 0, 0, 0.7))
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g2
	gt2.fill_from = Vector2(0, 0.6)
	gt2.fill_to = Vector2(0, 1)
	var shade2 := TextureRect.new()
	shade2.texture = gt2
	shade2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade2.stretch_mode = TextureRect.STRETCH_SCALE
	shade2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade2)

	col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	if rtl:
		col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
		col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		col.offset_right = -96
		col.alignment = BoxContainer.ALIGNMENT_CENTER
	else:
		col.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		col.offset_left = 96
	col.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(col)
	var align := HORIZONTAL_ALIGNMENT_RIGHT if rtl else HORIZONTAL_ALIGNMENT_LEFT
	var tag := Sk.label(G.t("tagline"), 24, Sk.VIOLET)
	tag.horizontal_alignment = align
	col.add_child(tag)
	title_l = Sk.label("SON İZ", 84 if rtl else 104, Sk.GOLD, true, 10)
	title_l.horizontal_alignment = align
	title_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title_l.add_theme_constant_override("shadow_offset_y", 6)
	title_l.add_theme_constant_override("line_spacing", -30)
	col.add_child(title_l)
	if rtl:
		var sub := Sk.label(G.t("title"), 34, Sk.CREAM, true)
		sub.horizontal_alignment = align
		col.add_child(sub)
	var line := ColorRect.new()
	line.color = Sk.GOLD
	line.custom_minimum_size = Vector2(0, 4)
	col.add_child(line)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 2 if rtl else 14)
	col.add_child(sp)
	var items := [
		FancyButton.make(G.t("play"), "play", func(): play.emit()),
		FancyButton.make(G.t("settings"), "gear", func(): settings.emit()),
		FancyButton.make(G.t("lang"), "globe", G.toggle_lang),
	]
	for b in items:
		col.add_child(b)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	if rtl:
		foot.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(foot)
	foot.add_child(GameUI.Ico.new("coin", 30))
	foot.add_child(Sk.label(str(G.coins), 26, Sk.GOLD))
	foot.add_child(Sk.label("   v0.2", 20, Sk.DIM))
	# giriş animasyonu
	var k := 0
	for c in col.get_children():
		(c as Control).modulate.a = 0.0
		var tw := (c as Control).create_tween()
		tw.tween_interval(0.15 + k * 0.09)
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		k += 1
	title_l.pivot_offset = Vector2(0, 80)

func _process(d: float) -> void:
	t += d
	if title_l:
		var k := 0.5 + 0.5 * sin(t * 1.4)
		title_l.add_theme_color_override("font_color", Sk.GOLD.lerp(Color(1.0, 0.9, 0.7), k * 0.6))
