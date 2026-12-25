class_name Comic
extends Control
# Çizgi roman açılışı: 3B sahneden alınan kareler mürekkep/noktalı tram filtresiyle sayfaya dizilir
signal finished
signal tapped
var fast := false
var vp: SubViewport
var stage: ComicStage
var page: Control
var shader: Shader
var hint: Label
const PAPER := Color(0.93, 0.9, 0.82)
const INK := Color(0.07, 0.06, 0.09)
# sayfa -> kareler: [id, Rect2(oran), altyazı, [[konuşan, anahtar, Vector2(oran), kuyruk_x]], [sfx metni, Vector2, açı, renk], ses]
var pages := [
	[[1, Rect2(0, 0, 1, 0.5), "i_cap", [], [], "whoosh"],
	 [2, Rect2(0, 0.5, 0.56, 0.5), "", [["zehra", "i_1", Vector2(0.05, 0.08), 0.3], ["zeki", "i_2", Vector2(0.45, 0.62), 0.7]], [], "open"],
	 [3, Rect2(0.56, 0.5, 0.44, 0.5), "i_3", [], [], "open"]],
	[[4, Rect2(0, 0, 0.6, 0.56), "", [["zeki", "i_4", Vector2(0.42, 0.06), 0.7]], ["VUUUMM", Vector2(0.06, 0.62), -0.14, Color(0.65, 0.5, 1.0)], "portal"],
	 [5, Rect2(0.6, 0, 0.4, 0.56), "", [], [], "whoosh"],
	 [6, Rect2(0, 0.56, 1, 0.44), "", [["zeki", "i_5", Vector2(0.62, 0.1), 0.6]], ["ÇAT!", Vector2(0.4, 0.5), 0.12, Color(1.0, 0.8, 0.2)], "hit"]],
	[[7, Rect2(0, 0, 0.5, 0.52), "", [], [], "portal"],
	 [8, Rect2(0.5, 0, 0.5, 0.52), "", [["zehra", "i_6", Vector2(0.5, 0.08), 0.3]], [], "whoosh"],
	 [9, Rect2(0, 0.52, 1, 0.48), "", [["zeki", "i_7", Vector2(0.08, 0.1), 0.5]], ["FSSSS...", Vector2(0.62, 0.6), -0.08, Color(0.65, 0.5, 1.0)], "portal"]],
	[[10, Rect2(0, 0, 0.56, 0.6), "", [["zeki", "i_9", Vector2(0.06, 0.07), 0.5]], [], "close"],
	 [11, Rect2(0.56, 0, 0.44, 0.6), "", [["kadir", "i_10", Vector2(0.06, 0.66), 0.6]], [], "open"],
	 [12, Rect2(0, 0.6, 1, 0.4), "", [["zeki", "i_11", Vector2(0.1, 0.1), 0.4], ["kadir", "i_12", Vector2(0.52, 0.45), 0.6]], [], "open"]],
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = PAPER
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	vp = SubViewport.new()
	vp.size = Vector2i(1024, 576)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	stage = ComicStage.new()
	vp.add_child(stage)
	shader = Shader.new()
	shader.code = """
shader_type canvas_item;
void fragment(){
	vec2 px = TEXTURE_PIXEL_SIZE * 1.4;
	vec3 W = vec3(0.299, 0.587, 0.114);
	vec3 c = texture(TEXTURE, UV).rgb;
	c = pow(c, vec3(0.82)) * 1.12;
	float tl = dot(texture(TEXTURE, UV + px * vec2(-1.0, -1.0)).rgb, W); float tc = dot(texture(TEXTURE, UV + px * vec2(0.0, -1.0)).rgb, W); float tr = dot(texture(TEXTURE, UV + px * vec2(1.0, -1.0)).rgb, W);
	float ml = dot(texture(TEXTURE, UV + px * vec2(-1.0, 0.0)).rgb, W); float mr = dot(texture(TEXTURE, UV + px * vec2(1.0, 0.0)).rgb, W);
	float bl = dot(texture(TEXTURE, UV + px * vec2(-1.0, 1.0)).rgb, W); float bc = dot(texture(TEXTURE, UV + px * vec2(0.0, 1.0)).rgb, W); float br = dot(texture(TEXTURE, UV + px * vec2(1.0, 1.0)).rgb, W);
	float gx = -tl - 2.0 * ml - bl + tr + 2.0 * mr + br;
	float gy = -tl - 2.0 * tc - tr + bl + 2.0 * bc + br;
	float e = smoothstep(0.16, 0.42, length(vec2(gx, gy)));
	float L = clamp(dot(c, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	vec3 hue = c / max(L, 0.02);
	float steps = 4.0;
	float base = floor(L * steps);
	float fr = L * steps - base;
	vec2 g = mat2(vec2(0.707, -0.707), vec2(0.707, 0.707)) * FRAGCOORD.xy / 5.0;
	float d = length(fract(g) - 0.5);
	float ht = step(d, fr * 0.62);
	float Lq = (base + ht) / steps;
	vec3 col = clamp(hue * (Lq * 0.92 + 0.04), 0.0, 1.0);
	col = mix(col, vec3(dot(col, vec3(0.333))), 0.12) * vec3(1.03, 1.0, 0.93);
	col = mix(col, vec3(0.05, 0.04, 0.07), e);
	COLOR = vec4(col, 1.0);
}
"""
	page = Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_left = 26
	page.offset_top = 22
	page.offset_right = -196
	page.offset_bottom = -22
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	hint = Sk.label("▶", 44, INK, true)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.position = Vector2(-120, -70)
	add_child(hint)

func _input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventKey and e.pressed and e.keycode == KEY_ENTER):
		tapped.emit()

func _wait_tap(auto := 9.0) -> void:
	if fast:
		return
	hint.visible = true
	var tm := get_tree().create_timer(auto)
	tm.timeout.connect(func(): tapped.emit())
	await tapped
	hint.visible = false

func _capture(id: int) -> Texture2D:
	stage.shot(id)
	for i in 3:
		await get_tree().process_frame
	if not fast:
		await RenderingServer.frame_post_draw
	var img: Image = null if fast else vp.get_texture().get_image()
	if img == null or img.is_empty():
		img = Image.create(64, 36, false, Image.FORMAT_RGB8)
		img.fill(Color(0.3, 0.25, 0.3))
	return ImageTexture.create_from_image(img)

func _balloon(parent: Control, speaker: String, key: String, at: Vector2, tail_x: float) -> void:
	var loud := G.t(key).to_upper() == G.t(key) and G.t(key).length() < 24 and G.t(key).contains("!")
	var pc := PanelContainer.new()
	var sb := Sk.box(Color(1, 1, 1), 22, INK, 3, 14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	pc.add_theme_stylebox_override("panel", sb)
	pc.position = at * parent.size
	parent.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -2)
	pc.add_child(vb)
	var nm := Sk.label(G.t("n_" + speaker), 15, Color(0.55, 0.3, 0.1), true)
	vb.add_child(nm)
	var l := Sk.label(G.t(key), 34 if loud else 22, INK, loud)
	if G.t(key).length() > 26:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(min(parent.size.x * 0.55, 340.0), 0)
	vb.add_child(l)
	pc.reset_size()
	await get_tree().process_frame
	# kuyruk
	var tail := Polygon2D.new()
	var tx := pc.size.x * tail_x
	tail.polygon = PackedVector2Array([Vector2(tx - 12, pc.size.y - 3), Vector2(tx + 12, pc.size.y - 3), Vector2(tx + (16 if tail_x > 0.5 else -16), pc.size.y + 24)])
	tail.color = Color(1, 1, 1)
	pc.add_child(tail)
	var ol := Line2D.new()
	ol.points = PackedVector2Array([Vector2(tx - 12, pc.size.y - 2), Vector2(tx + (16 if tail_x > 0.5 else -16), pc.size.y + 24), Vector2(tx + 12, pc.size.y - 2)])
	ol.width = 3.0
	ol.default_color = INK
	pc.add_child(ol)
	if pc.position.x + pc.size.x > parent.size.x - 8:
		pc.position.x = parent.size.x - pc.size.x - 8
	pc.pivot_offset = pc.size / 2.0
	if not fast:
		pc.scale = Vector2(0.6, 0.6)
		pc.modulate.a = 0.0
		var tw := pc.create_tween().set_parallel(true)
		tw.tween_property(pc, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(pc, "modulate:a", 1.0, 0.15)

func _panel(def: Array) -> void:
	var tex: Texture2D = await _capture(def[0])
	var r: Rect2 = def[1]
	var gut := 7.0
	var p := Control.new()
	p.position = r.position * page.size + Vector2(gut, gut)
	p.size = r.size * page.size - Vector2(gut, gut) * 2.0
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(p)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sm := ShaderMaterial.new()
	sm.shader = shader
	tr.material = sm
	p.add_child(tr)
	var fr := Panel.new()
	var fs := Sk.box(Color(0, 0, 0, 0), 2, INK, 5, 0)
	fs.draw_center = false
	fr.add_theme_stylebox_override("panel", fs)
	fr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(fr)
	Sfx.play(def[5])
	if not fast:
		p.pivot_offset = p.size / 2.0
		p.scale = Vector2(1.06, 1.06)
		p.modulate.a = 0.0
		var tw := p.create_tween().set_parallel(true)
		tw.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate:a", 1.0, 0.25)
		await tw.finished
	if def[2] != "":
		var cp := PanelContainer.new()
		cp.add_theme_stylebox_override("panel", Sk.box(Color(1.0, 0.87, 0.36), 2, INK, 3, 10))
		cp.position = Vector2(10, 10)
		p.add_child(cp)
		cp.add_child(Sk.label(G.t(def[2]), 22, INK))
	var sfx: Array = def[4]
	if sfx.size() > 0:
		var sl := Sk.label(sfx[0], 76, sfx[3], true, 16)
		sl.add_theme_color_override("font_outline_color", INK)
		sl.position = (sfx[1] as Vector2) * p.size
		sl.rotation = sfx[2]
		p.add_child(sl)
		if not fast:
			sl.scale = Vector2(0.3, 0.3)
			sl.create_tween().tween_property(sl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for b in def[3]:
		if not fast:
			await get_tree().create_timer(0.35).timeout
		await _balloon(p, b[0], b[1], b[2], b[3])

func run() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	hint.visible = false
	for pg in pages:
		for c in page.get_children():
			c.queue_free()
		for def in pg:
			await _panel(def)
			await _wait_tap()
		if not fast:
			var tw := create_tween()
			tw.tween_property(page, "modulate:a", 0.0, 0.3)
			await tw.finished
			for c in page.get_children():
				c.queue_free()
			page.modulate.a = 1.0
	finished.emit()
