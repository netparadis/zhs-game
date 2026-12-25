extends Node3D
# Oyun akışı: menü -> çizgi roman açılışı -> Bölüm 1
var ui: GameUI
var touch: TouchPad
var world: Stage1
var panel: Control
var menu: MainMenu
var comic: Comic
var selftest := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	selftest = args.has("--selftest")
	var cl := CanvasLayer.new()
	cl.layer = 3
	add_child(cl)
	touch = TouchPad.new()
	cl.add_child(touch)
	ui = GameUI.new()
	add_child(ui)
	ui.skip_pressed.connect(_end_comic)
	ui.pause_pressed.connect(_pause)
	if args.has("--gfxshots"):
		_gfxshots()
	elif selftest:
		_selftest()
	else:
		_menu(true)

func _clear_panel() -> void:
	if panel:
		panel.queue_free()
		panel = null

func _new_world() -> Stage1:
	if world:
		world.queue_free()
	world = Stage1.new()
	world.touch = touch
	world.ui = ui
	world.fast = selftest
	add_child(world)
	world.completed.connect(_level_done)
	return world

func _menu(first := false) -> void:
	get_tree().paused = false
	_clear_panel()
	ui.close_dialog()
	ui.show_hud(false)
	ui.skip_b.visible = false
	touch.active = false
	if first:
		ui.fade_r.color.a = 1.0
	if world == null or world.playing:
		_new_world()
	world.enter_menu()
	Sfx.music("menu")
	if menu:
		menu.queue_free()
	menu = MainMenu.new()
	ui.root.add_child(menu)
	ui.root.move_child(menu, 0)
	menu.play.connect(_play)
	menu.settings.connect(_settings)
	await ui.fade(0.0, 1.2 if first else 0.5)

func _play() -> void:
	Sfx.play("whoosh")
	await ui.fade(1.0, 0.45)
	if menu:
		menu.queue_free()
		menu = null
	comic = Comic.new()
	comic.fast = selftest
	ui.root.add_child(comic)
	ui.root.move_child(comic, 0)
	comic.finished.connect(_end_comic)
	ui.skip_b.visible = true
	await ui.fade(0.0, 0.4)
	comic.run()

func _end_comic() -> void:
	if comic == null:
		return
	var c := comic
	comic = null
	ui.skip_b.visible = false
	await ui.fade(1.0, 0.01 if selftest else 0.5)
	c.queue_free()
	if not selftest:
		Sfx.play("portal")
		await ui.title("SON İZ", 1.6)
	_start_level()

func _start_level() -> void:
	_clear_panel()
	if world == null or world.playing:
		_new_world()
		await get_tree().process_frame
	world.enter_play()
	Sfx.music("level")
	ui.show_hud(true)
	ui.show_stats(true)
	touch.reset()
	touch.show_fight = true
	touch.active = true
	if not selftest:
		ui.title(G.t("lv1"), 1.4)
		await ui.fade(0.0, 1.2)
	else:
		ui.fade_r.color.a = 0.0

func _settings() -> void:
	ui.root.add_child(SettingsPanel.new())

func _mk_panel(bg: Color) -> VBoxContainer:
	_clear_panel()
	panel = Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.root.add_child(panel)
	var r := ColorRect.new()
	r.color = bg
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(r)
	var card := PanelContainer.new()
	var sb := Sk.glass(24, 30)
	sb.bg_color = Color(0.05, 0.045, 0.09, 0.95)
	sb.border_color = Sk.GOLD_D
	sb.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", sb)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)
	Sfx.play("open")
	return vb

func _btn(vb: Container, text: String, fn: Callable, ico := "") -> void:
	vb.add_child(FancyButton.make(text, ico, fn))

func _label(vb: Container, text: String, size: int, col := Color(1, 1, 1)) -> void:
	var l := Sk.label(text, size, col, size >= 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l)

func _pause() -> void:
	if panel or menu or comic or world == null or not world.playing:
		return
	get_tree().paused = true
	var vb := _mk_panel(Color(0, 0, 0, 0.6))
	_label(vb, G.t("paused"), 46, Sk.GOLD)
	_btn(vb, G.t("resume"), func():
		_clear_panel()
		get_tree().paused = false, "play")
	_btn(vb, G.t("settings"), _settings, "gear")
	_btn(vb, G.t("menu"), func(): _menu(), "home")

func _level_done() -> void:
	ui.show_hud(false)
	Sfx.music("menu")
	var vb := _mk_panel(Color(0, 0, 0, 0.75))
	_label(vb, G.t("done"), 50, Sk.GOLD)
	_label(vb, "%s: %d" % [G.t("coins"), G.coins], 30, Sk.GOLD)
	_label(vb, G.t("next"), 24, Sk.DIM)
	_btn(vb, G.t("replay"), func():
		ui.fade_r.color.a = 1.0
		_start_level(), "play")
	_btn(vb, G.t("menu"), func(): _menu(), "home")

# ---------- otomatik test (CI) ----------
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _touch(idx: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos
	e.pressed = pressed
	get_viewport().push_input(e, true)

func _drag(idx: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos
	e.relative = rel
	get_viewport().push_input(e, true)

func _selftest() -> void:
	printerr("SELFTEST start")
	await _menu()
	await _frames(5)
	G.toggle_lang()
	await _frames(3)
	G.toggle_lang()
	_settings()
	await _frames(5)
	for c in ui.root.get_children():
		if c is SettingsPanel:
			c.queue_free()
	await _play()
	var guard := 0
	while (comic != null or not world.playing) and guard < 900:
		await _frames(1)
		guard += 1
	assert(world.playing, "comic did not hand over to the level")
	printerr("SELFTEST comic ok")
	await _frames(20)
	# gerçek dokunma olaylarıyla yürüme
	var vs := get_viewport().get_visible_rect().size
	assert(touch.size.x > 100.0, "touch pad has no size: %s" % touch.size)
	var z0 := world.hero.global_position.z
	_touch(0, Vector2(180, vs.y - 180), true)
	await _frames(2)
	_drag(0, Vector2(180, vs.y - 300), Vector2(0, -120))
	await _frames(90)
	assert(world.hero.global_position.z < z0 - 3.0, "joystick did not move the hero: %s" % world.hero.global_position)
	var yaw0 := world.hero.cam_yaw
	_touch(1, Vector2(vs.x * 0.7, vs.y * 0.4), true)
	await _frames(2)
	_drag(1, Vector2(vs.x * 0.7 + 80, vs.y * 0.4), Vector2(80, 0))
	await _frames(5)
	assert(abs(world.hero.cam_yaw - yaw0) > 0.1, "look drag did not turn the camera")
	_touch(1, Vector2(vs.x * 0.7, vs.y * 0.4), false)
	_touch(0, Vector2(180, vs.y - 300), false)
	await _frames(5)
	printerr("SELFTEST touch ok")
	var lv := world
	var h := lv.hero
	var c0 := G.coins
	# 1. iz (batı çıkmazı) — adamları yen
	h.global_position = Vector3(-30, 0.1, -54)
	guard = 0
	while get_tree().get_nodes_in_group("enemy").size() > 3 and guard < 600:
		for e in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(h.global_position) < 20.0:
				e.hit(9, h.global_position)
		h.hp = 100.0
		await _frames(2)
		guard += 1
	h.global_position = Vector3(-43.5, 0.1, -54)
	await _frames(10)
	assert(lv.clue_count == 1, "clue 1")
	# kafes: yanlış sıra tuzağı, sonra doğru sıra
	h.global_position = Vector3(55, 0.1, -47)
	await _frames(5)
	lv._pull(0)
	lv._pull(1)
	lv._pull(2)
	await _frames(5)
	assert(lv.flags.has("trap") and not lv.flags.has("cage_open"), "wrong lever order should trap")
	lv._pull(1)
	lv._pull(2)
	lv._pull(0)
	await _frames(30)
	assert(lv.flags.has("cage_open"), "cage")
	h.global_position = Vector3(66.5, 0.1, -68.5)
	await _frames(10)
	assert(lv.clue_count == 2, "clue 2")
	h.global_position = Vector3(30, 0.1, -111.8)
	await _frames(10)
	assert(lv.clue_count == 3, "clue 3")
	await _frames(30)
	# kapıdan geç, motora bin, yolu sür
	h.global_position = Vector3(0, 0.1, -119.5)
	await _frames(10)
	assert(lv.flags.has("gate"), "gate flag")
	lv._mount()
	assert(h.riding and lv.chase_t > 0.0, "mount / chase timer")
	touch.move = Vector2(0, -1)
	await _frames(120)
	assert(h.global_position.z < -128.0, "bike did not move: %s" % h.global_position)
	touch.move = Vector2.ZERO
	h.global_position = Vector3(99.8, 0.1, -306)
	await _frames(10)
	assert(lv.flags.has("yard") and not h.riding, "yard entry / auto dismount")
	guard = 0
	while not lv.flags.has("yard_done") and guard < 2500:
		for e in get_tree().get_nodes_in_group("enemy"):
			e.hit(9, h.global_position)
		h.hp = 100.0
		await _frames(2)
		guard += 1
	assert(lv.flags.has("yard_done"), "waves")
	await _frames(30)
	var fin := [false]
	lv.completed.connect(func(): fin[0] = true)
	h.global_position = Vector3(100, 0.1, -383)
	guard = 0
	while not fin[0] and guard < 3000:
		await _frames(1)
		guard += 1
	assert(fin[0], "boss/duel did not complete")
	assert(G.coins > c0, "coins")
	await _frames(10)
	printerr("SELFTEST OK coins=%d houses=%d" % [G.coins, lv.houses.size()])
	get_tree().quit(0)

# ---------- ekran görüntüleri (CI) ----------
func _gsnap(n: String) -> void:
	await get_tree().create_timer(0.7, true).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/shots/%s.png" % n))
	print("shot ", n)

func _gfxshots() -> void:
	await _menu(true)
	await get_tree().create_timer(1.0).timeout
	await _gsnap("01_menu")
	await _play()
	for pg in 4:
		for i in 3:
			await get_tree().create_timer(1.6).timeout
			if i < 2:
				comic.tapped.emit()
		await get_tree().create_timer(1.2).timeout
		await _gsnap("02_comic_page%d" % (pg + 1))
		if comic:
			comic.tapped.emit()
		await get_tree().create_timer(0.8).timeout
	var guard := 0
	while (comic != null or not world.playing) and guard < 900:
		await get_tree().process_frame
		guard += 1
	await get_tree().create_timer(4.5).timeout
	var h := world.hero
	await _gsnap("03_start")
	h.global_position = Vector3(-22, 0.1, -54)
	h.cam_yaw = PI / 2.0
	h.avatar.rotation.y = PI / 2.0
	await get_tree().create_timer(1.2).timeout
	await _gsnap("04_alley_thugs")
	h.global_position = Vector3(47, 0.1, -50)
	h.cam_yaw = -0.9
	h.avatar.rotation.y = -0.9
	h.hp = 100.0
	await _gsnap("05_meydan")
	h.global_position = Vector3(47.5, 0.1, -45.5)
	h.cam_yaw = 2.6
	h.cam_pitch = -0.05
	world._talk_kadir()
	await _gsnap("06_kadir")
	for i in 9:
		ui.advanced.emit()
		await get_tree().create_timer(0.3).timeout
	h.global_position = Vector3(55, 0.1, -46.5)
	h.cam_yaw = 0.0
	h.cam_pitch = -0.25
	await _gsnap("07_levers")
	world.flags["gate"] = true
	h.global_position = Vector3(1.0, 0.1, -121)
	h.cam_yaw = 0.0
	h.cam_pitch = -0.12
	h.avatar.rotation.y = 0.0
	await get_tree().create_timer(0.5).timeout
	world._mount()
	touch.move = Vector2(0, -1)
	await get_tree().create_timer(1.2).timeout
	await _gsnap("08_bike")
	touch.move = Vector2.ZERO
	h.global_position = Vector3(99.8, 0.1, -306)
	await get_tree().create_timer(3.5).timeout
	h.hp = 100.0
	await _gsnap("09_yard")
	for e in get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	h.global_position = Vector3(100, 0.1, -376)
	h.cam_yaw = 0.0
	await _gsnap("10_boss")
	get_tree().quit(0)
