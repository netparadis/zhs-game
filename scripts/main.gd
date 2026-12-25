extends Node3D
# Oyun akışı: menü -> açılış -> bölüm
var ui: GameUI
var touch: TouchPad
var world: Node3D
var panel: Control
var selftest := false

func _ready() -> void:
	selftest = OS.get_cmdline_user_args().has("--selftest")
	var cl := CanvasLayer.new()
	cl.layer = 3
	add_child(cl)
	touch = TouchPad.new()
	cl.add_child(touch)
	ui = GameUI.new()
	add_child(ui)
	ui.skip_pressed.connect(_start_level)
	ui.pause_pressed.connect(_pause)
	G.lang_changed.connect(func():
		if panel and panel.has_meta("menu"):
			_menu())
	if OS.get_cmdline_user_args().has("--gfxshots"):
		_gfxshots()
	elif OS.get_cmdline_user_args().has("--shots"):
		_shots()
	elif selftest:
		_selftest()
	else:
		_menu()

func _clear_panel() -> void:
	if panel:
		panel.queue_free()
		panel = null

func _mk_panel(bg: Color) -> VBoxContainer:
	_clear_panel()
	panel = Control.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(panel)
	var r := ColorRect.new()
	r.color = bg
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(r)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.grow_horizontal = Control.GROW_DIRECTION_BOTH
	vb.grow_vertical = Control.GROW_DIRECTION_BOTH
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	return vb

func _btn(vb: Container, text: String, fn: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(340, 64)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(fn)
	vb.add_child(b)
	return b

func _label(vb: Container, text: String, size: int, col := Color(1, 1, 1)) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	vb.add_child(l)
	return l

func _menu() -> void:
	get_tree().paused = false
	if world:
		world.queue_free()
		world = null
	ui.close_dialog()
	ui.show_hud(false)
	ui.skip_b.visible = false
	ui.fade_r.color.a = 0.0
	touch.active = false
	var vb := _mk_panel(Color(0.03, 0.03, 0.06))
	panel.set_meta("menu", true)
	_label(vb, "SON İZ", 92, Color(0.95, 0.88, 0.75))
	if G.lang == "fa":
		_label(vb, G.t("title"), 30, Color(0.7, 0.65, 0.9))
	_label(vb, " ", 10)
	_btn(vb, G.t("gfx_a"), _start_gfx.bind("3d"))
	_btn(vb, G.t("gfx_b"), _start_gfx.bind("photo"))
	_btn(vb, G.t("lang"), G.toggle_lang)
	_label(vb, G.t("sens"), 20, Color(0.8, 0.8, 0.8))
	var s := HSlider.new()
	s.min_value = 0.4
	s.max_value = 2.0
	s.step = 0.1
	s.value = G.sens
	s.custom_minimum_size = Vector2(340, 36)
	s.value_changed.connect(func(v: float):
		G.sens = v
		G.save())
	vb.add_child(s)
	_label(vb, "● %d" % G.coins, 22, Color(1, 0.85, 0.3))

func _start_gfx(m: String) -> void:
	_clear_panel()
	if world:
		world.queue_free()
	var g := Gfx.new()
	g.mode = m
	g.touch = touch
	world = g
	add_child(g)
	ui.show_hud(true)
	ui.objective("")
	ui.coin_l.visible = false
	ui.hp_bar.visible = false
	touch.reset()
	touch.show_fight = false
	touch.active = true

func _start_game() -> void:
	_clear_panel()
	var intro := Intro.new()
	intro.ui = ui
	world = intro
	add_child(intro)
	intro.finished.connect(_start_level)
	ui.skip_b.visible = true
	intro.run()

func _start_level() -> void:
	ui.skip_b.visible = false
	ui.close_dialog()
	if world:
		world.queue_free()
		world = null
	ui.fade_r.color.a = 1.0
	await get_tree().process_frame
	var lv := Level1.new()
	lv.ui = ui
	lv.touch = touch
	lv.fast = selftest
	world = lv
	add_child(lv)
	lv.completed.connect(_level_done)
	ui.show_hud(true)
	touch.reset()
	touch.active = true
	if not selftest:
		ui.title(G.t("lv1"), 1.6)
		await ui.fade(0.0, 1.5)

func _pause() -> void:
	if panel or world == null:
		return
	get_tree().paused = true
	var vb := _mk_panel(Color(0, 0, 0, 0.7))
	_btn(vb, G.t("resume"), func():
		_clear_panel()
		get_tree().paused = false)
	_btn(vb, G.t("lang"), func():
		G.toggle_lang()
		_clear_panel()
		get_tree().paused = false)
	_btn(vb, G.t("menu"), _menu)

func _level_done() -> void:
	ui.show_hud(false)
	var vb := _mk_panel(Color(0, 0, 0, 0.75))
	_label(vb, G.t("done"), 54, Color(0.95, 0.88, 0.75))
	_label(vb, "● %d" % G.coins, 30, Color(1, 0.85, 0.3))
	_label(vb, G.t("next"), 24, Color(0.75, 0.7, 0.95))
	_btn(vb, G.t("replay"), func():
		_clear_panel()
		_start_level())
	_btn(vb, G.t("menu"), _menu)

# --- Otomatik test (CI): tüm akışı hızlıca çalıştırır ---
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _selftest() -> void:
	print("SELFTEST start")
	_menu()
	await _frames(5)
	G.toggle_lang()
	await _frames(3)
	G.toggle_lang()
	_clear_panel()
	var intro := Intro.new()
	intro.ui = ui
	intro.fast = true
	world = intro
	add_child(intro)
	var done := [false]
	intro.finished.connect(func(): done[0] = true)
	intro.run()
	var guard := 0
	while not done[0] and guard < 600:
		await _frames(1)
		guard += 1
	assert(done[0], "intro did not finish")
	print("SELFTEST intro ok")
	await _start_level()
	var lv: Level1 = world
	await _frames(30)
	assert(lv.player.is_on_floor(), "player not grounded")
	var c0 := G.coins
	for p in [Vector3(-19, 0.1, -22), Vector3(19.5, 0.1, -64), Vector3(-17, 0.1, -102)]:
		lv.player.global_position = p
		await _frames(10)
	assert(lv.clue_count == 3, "clues")
	await _frames(20)
	lv.player.global_position = Vector3(3.0, 0.1, -127)
	await _frames(5)
	lv.player.mount(lv.bike)
	touch.move = Vector2(0, -1)
	await _frames(120)
	assert(lv.player.global_position.z < -140.0, "bike did not move: %s" % lv.player.global_position)
	touch.move = Vector2.ZERO
	lv.player.global_position = Vector3(0, 0.1, -430)
	await _frames(10)
	assert(not lv.player.riding, "auto dismount")
	guard = 0
	while not lv.flags.has("yard_done") and guard < 2000:
		for e in get_tree().get_nodes_in_group("enemy"):
			e.hit(9, lv.player.global_position)
		lv.player.hp = 100.0
		await _frames(2)
		guard += 1
	assert(lv.flags.has("yard_done"), "waves")
	await _frames(30)
	var fin := [false]
	lv.completed.connect(func(): fin[0] = true)
	lv.player.global_position = Vector3(0, 0.1, -540)
	guard = 0
	while not fin[0] and guard < 3000:
		await _frames(1)
		guard += 1
	assert(fin[0], "boss/duel did not complete")
	assert(G.coins > c0, "coins")
	await _frames(10)
	print("SELFTEST OK coins=%d" % G.coins)
	get_tree().quit(0)

# --- Geliştirici: ekran görüntüsü turu ---
func _snap(n: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/shots/%s.png" % n)

func _shots() -> void:
	_menu()
	await _snap("01_menu")
	_start_game()
	await get_tree().create_timer(3.0).timeout
	await _snap("02_intro_a")
	ui.advanced.emit()
	await get_tree().create_timer(0.3).timeout
	ui.advanced.emit()
	await get_tree().create_timer(0.3).timeout
	ui.advanced.emit()
	await get_tree().create_timer(2.6).timeout
	await _snap("03_intro_portal")
	await _start_level()
	var lv: Level1 = world
	for k in 8:
		await get_tree().create_timer(0.4).timeout
		var txt := "t%d hp=%s p=%s flags=%s " % [k, lv.player.hp, lv.player.global_position, lv.flags]
		for e in get_tree().get_nodes_in_group("enemy"):
			txt += str(e.global_position) + " tgt=" + str(e.target != null) + " "
		print(txt)
	await _snap("04_level_start")
	lv.player.global_position = Vector3(-2.5, 0.1, -33)
	lv.player.cam_yaw = 0.9
	await get_tree().create_timer(0.5).timeout
	lv._talk_kadir()
	await get_tree().create_timer(0.5).timeout
	await _snap("05_kadir")
	G.lang = "fa"
	ui.advanced.emit()
	await get_tree().create_timer(0.5).timeout
	await _snap("06_dialog_fa")
	G.lang = "tr"
	for i in 8:
		ui.advanced.emit()
		await get_tree().create_timer(0.2).timeout
	lv.player.global_position = Vector3(1.0, 0.1, -128)
	lv.player.cam_yaw = 0.0
	await get_tree().create_timer(0.4).timeout
	lv.player.mount(lv.bike)
	touch.move = Vector2(0, -1)
	await get_tree().create_timer(3.0).timeout
	await _snap("07_bike")
	touch.move = Vector2.ZERO
	lv.player.global_position = Vector3(0, 0.1, -432)
	await get_tree().create_timer(4.0).timeout
	await _snap("08_yard")
	var d := Duel.new()
	d.hint = true
	ui.add_child(d)
	await get_tree().create_timer(2.2).timeout
	await _snap("09_duel")
	get_tree().quit(0)

func _gsnap(n: String) -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/shots/%s.png" % n))
	print("shot ", n)

func _gfxshots() -> void:
	_start_gfx("3d")
	touch.active = false
	var g: Gfx = world
	await get_tree().create_timer(1.5).timeout
	await _gsnap("3d_1_start")
	g.hero.global_position = Vector3(-0.6, 0.05, -12.0)
	g.hero.cam_yaw = -0.5
	g.hero.cam_pitch = -0.05
	await _gsnap("3d_2_street")
	g.hero.global_position = Vector3(0.8, 0.05, -30.0)
	g.hero.cam_yaw = 2.6
	g.hero.cam_pitch = -0.1
	g.hero.avatar.rotation.y = 0.5
	await _gsnap("3d_3_face")
	g.hero.global_position = Vector3(0.0, 0.05, -66.0)
	g.hero.cam_yaw = 0.0
	g.hero.cam_pitch = -0.02
	g.hero.avatar.rotation.y = 0.0
	await _gsnap("3d_4_portal")
	g.hero.global_position = Vector3(1.5, 0.05, -45.0)
	g.hero.cam_yaw = 0.35
	g.hero.cam_pitch = 0.22
	await _gsnap("3d_5_up")
	_start_gfx("photo")
	touch.active = false
	g = world
	await get_tree().create_timer(1.0).timeout
	for i in 4:
		g.hero.cam_yaw = i * PI / 2.0 + 0.4
		g.hero.cam_pitch = -0.08
		g.hero.avatar.rotation.y = i * PI / 2.0 + 0.9
		await _gsnap("photo_%d" % (i + 1))
	get_tree().quit(0)
