extends Node3D
# Oyun akışı: menü -> açılış -> bölüm
var ui: GameUI
var touch: TouchPad
var world: Node3D
var panel: Control
var menu: MainMenu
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
	if OS.get_cmdline_user_args().has("--gfxshots"):
		_gfxshots()
	elif selftest:
		_selftest()
	else:
		_menu(true)

func _clear_panel() -> void:
	if panel:
		panel.queue_free()
		panel = null

func _street() -> Gfx:
	if world is Gfx:
		return world
	if world:
		world.queue_free()
	var g := Gfx.new()
	g.touch = touch
	g.ui = ui
	world = g
	add_child(g)
	return g

func _menu(first := false) -> void:
	get_tree().paused = false
	_clear_panel()
	ui.close_dialog()
	ui.show_hud(false)
	ui.skip_b.visible = false
	touch.active = false
	if first:
		ui.fade_r.color.a = 1.0
	_street().enter_menu()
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
	_street().enter_play()
	ui.show_hud(true)
	ui.show_stats(true)
	ui.set_hp(100.0)
	ui.objective("o_walk")
	touch.reset()
	touch.show_fight = false
	touch.active = true
	await ui.fade(0.0, 0.7)

func _settings() -> void:
	var sp := SettingsPanel.new()
	ui.root.add_child(sp)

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
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)
	Sfx.play("open")
	return vb

func _btn(vb: Container, text: String, fn: Callable, ico := "") -> Button:
	var b := FancyButton.make(text, ico, fn)
	vb.add_child(b)
	return b

func _label(vb: Container, text: String, size: int, col := Color(1, 1, 1)) -> Label:
	var l := Sk.label(text, size, col, size >= 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(l)
	return l

func _pause() -> void:
	if panel or menu or world == null:
		return
	get_tree().paused = true
	var vb := _mk_panel(Color(0, 0, 0, 0.6))
	_label(vb, G.t("paused"), 48, Sk.GOLD)
	_btn(vb, G.t("resume"), func():
		_clear_panel()
		get_tree().paused = false, "play")
	_btn(vb, G.t("settings"), _settings, "gear")
	_btn(vb, G.t("menu"), func(): _menu(), "home")

func _level_done() -> void:
	ui.show_hud(false)
	var vb := _mk_panel(Color(0, 0, 0, 0.75))
	_label(vb, G.t("done"), 54, Sk.GOLD)
	_label(vb, "%s: %d" % [G.t("coins"), G.coins], 30, Sk.GOLD)
	_label(vb, G.t("next"), 24, Sk.DIM)
	_btn(vb, G.t("replay"), func():
		_clear_panel()
		_start_level(), "play")
	_btn(vb, G.t("menu"), func(): _menu(), "home")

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
	if menu:
		menu.queue_free()
		menu = null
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

# --- Otomatik test (CI): tüm akışı hızlıca çalıştırır ---
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _selftest() -> void:
	print("SELFTEST start")
	await _menu()
	await _frames(5)
	G.toggle_lang()
	await _frames(3)
	G.toggle_lang()
	_settings()
	await _frames(5)
	await _play()
	touch.move = Vector2(0, -1)
	await _frames(90)
	touch.move = Vector2.ZERO
	assert((world as Gfx).hero.global_position.z < -5.0, "hero did not walk")
	_pause()
	await _frames(3)
	get_tree().paused = false
	_clear_panel()
	print("SELFTEST street ok")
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


func _gsnap(n: String) -> void:
	await get_tree().create_timer(0.8, true).timeout
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/shots"))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://build/shots/%s.png" % n))
	print("shot ", n)

func _gfxshots() -> void:
	await _menu(true)
	await get_tree().create_timer(1.5).timeout
	await _gsnap("1_menu")
	G.lang = "fa"
	G.lang_changed.emit()
	await _gsnap("2_menu_fa")
	G.lang = "tr"
	G.lang_changed.emit()
	_settings()
	await _gsnap("3_settings")
	for c in ui.root.get_children():
		if c is SettingsPanel:
			c.queue_free()
	await _play()
	var g: Gfx = world
	await _gsnap("4_play_start")
	g.hero.global_position = Vector3(-0.6, 0.05, -24.0)
	g.hero.cam_yaw = -0.5
	g.hero.cam_pitch = -0.05
	touch.interact_label = "Konuş"
	ui.mono("m_start")
	await _gsnap("5_play_street")
	g.hero.global_position = Vector3(0.8, 0.05, -40.0)
	g.hero.cam_yaw = 2.6
	g.hero.avatar.rotation.y = 0.5
	await _gsnap("6_play_face")
	g.hero.global_position = Vector3(0.0, 0.05, -66.0)
	g.hero.cam_yaw = 0.0
	g.hero.avatar.rotation.y = 0.0
	await _gsnap("7_play_portal")
	_pause()
	await _gsnap("8_pause")
	get_tree().quit(0)
