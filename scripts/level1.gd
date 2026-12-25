class_name Level1
extends Node3D
# Bölüm 1 — İstanbul: çarşı, motor yolu, depo, Bekçi
signal completed
var ui: GameUI
var touch: TouchPad
var player: Player
var fast := false
var coins: Array = []
var clues: Array = []
var clue_count := 0
var interact: Array = []
var flags := {}
var checkpoint := Vector3(0, 0.1, 0)
var gate1: Node3D
var gate2: Node3D
var kadir: Human
var boss: Human
var bike: Node3D
var wave := 0
var alive := 0
var busy := false
var coin_mesh: CylinderMesh
var coin_mat: StandardMaterial3D
var fac: Array = []
var rng := RandomNumberGenerator.new()
const WAVES := [3, 4, 5]

func _ready() -> void:
	rng.seed = 7
	_env()
	coin_mesh = CylinderMesh.new()
	coin_mesh.top_radius = 0.28
	coin_mesh.bottom_radius = 0.28
	coin_mesh.height = 0.06
	coin_mesh.radial_segments = 12
	coin_mat = U.mat(Color(1.0, 0.8, 0.2), 0.25, Color(1.0, 0.7, 0.1), 1.2, 0.9)
	for i in 5:
		fac.append(U.facade_mat(i + 1, [Color(0.5, 0.42, 0.34), Color(0.42, 0.36, 0.33), Color(0.55, 0.38, 0.3), Color(0.38, 0.4, 0.42), Color(0.48, 0.45, 0.38)][i]))
	U.solid(self, Vector3(110, 1, 660), Vector3(0, -0.5, -270), U.noise_mat(Color(0.2, 0.2, 0.21), Color(0.12, 0.12, 0.13), 0.35, 0.8))
	_bazaar()
	_road()
	_yard()
	_arena()
	_mosque()
	player = Player.new()
	player.touch = touch
	add_child(player)
	player.global_position = checkpoint
	player.died.connect(_on_died)
	player.hurt.connect(_on_hurt)
	ui.objective("o_clues")
	ui.set_coins(G.coins)
	get_tree().create_timer(1.5).timeout.connect(func(): ui.mono("m_start"))

func _env() -> void:
	var sky_m := ProceduralSkyMaterial.new()
	sky_m.sky_top_color = Color(0.05, 0.07, 0.16)
	sky_m.sky_horizon_color = Color(0.85, 0.42, 0.25)
	sky_m.ground_horizon_color = Color(0.5, 0.3, 0.25)
	sky_m.ground_bottom_color = Color(0.05, 0.05, 0.08)
	sky_m.sun_angle_max = 12.0
	var sky := Sky.new()
	sky.sky_material = sky_m
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.42, 0.6)
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.38, 0.36)
	env.fog_density = 0.012
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-14), deg_to_rad(155), 0)
	sun.light_color = Color(1.0, 0.62, 0.4)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

func _bld(x: float, z: float, w: float, d: float, h: float) -> void:
	U.solid(self, Vector3(w, h, d), Vector3(x, h * 0.5, z), fac[rng.randi() % fac.size()])
	U.box(self, Vector3(w + 0.4, 0.3, d + 0.4), Vector3(x, h + 0.15, z), U.mat(Color(0.25, 0.14, 0.1)))

func _coin(p: Vector3) -> void:
	var c := U.mi(self, coin_mesh, p, coin_mat)
	c.rotation.z = PI / 2.0
	coins.append(c)

func _clue(p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var m := U.mat(Color(0.6, 0.5, 1.0), 0.2, Color(0.55, 0.4, 1.0), 5.0)
	U.box(n, Vector3(0.3, 0.08, 0.18), Vector3(0, 0.6, 0), m).rotation = Vector3(0.4, 0.3, 0.2)
	var beam := U.cyl(n, 0.06, 7.0, Vector3(0, 3.5, 0), U.mat(Color(0.6, 0.5, 1.0, 0.3), 0.2, Color(0.55, 0.4, 1.0), 2.0))
	(beam.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.45, 1.0)
	l.light_energy = 1.5
	l.omni_range = 5.0
	l.position.y = 1.0
	n.add_child(l)
	clues.append(n)

func _npc(p: Vector3, look: Vector3, cfg: Dictionary) -> Human:
	var h := Human.new().build(cfg)
	h.position = p
	add_child(h)
	h.face(look)
	return h

func _stall(x: float, z: float, col: Color) -> void:
	var wood := U.mat(Color(0.33, 0.21, 0.12), 0.8)
	U.solid(self, Vector3(4.0, 1.0, 2.4), Vector3(x, 0.5, z), wood)
	for dx in [-1.9, 1.9]:
		U.box(self, Vector3(0.1, 2.6, 0.1), Vector3(x + dx, 1.3, z - 1.1), wood)
		U.box(self, Vector3(0.1, 2.6, 0.1), Vector3(x + dx, 1.3, z + 1.1), wood)
	var aw := U.box(self, Vector3(4.4, 0.08, 3.0), Vector3(x, 2.7, z), U.mat(col, 0.9))
	aw.rotation.z = 0.12 if x < 0 else -0.12
	for i in 7:
		var gc := Color.from_hsv(rng.randf(), 0.7, 0.85)
		U.sph(self, 0.16, Vector3(x - 1.5 + i * 0.5, 1.14, z + rng.randf_range(-0.6, 0.6)), U.mat(gc, 0.6))

func _bazaar() -> void:
	for i in 7:
		var z := 6.0 - i * 20.0
		_bld(-30, z, 12, 19.5, rng.randf_range(9, 16))
		_bld(30, z, 12, 19.5, rng.randf_range(9, 16))
	_bld(0, 18, 72, 10, 14)
	var cols := [Color(0.7, 0.15, 0.12), Color(0.12, 0.35, 0.55), Color(0.75, 0.55, 0.15), Color(0.2, 0.45, 0.25)]
	var k := 0
	for z in range(-12, -112, -14):
		_stall(-9, z, cols[k % 4])
		_stall(9, z - 7, cols[(k + 2) % 4])
		k += 1
	for z in range(-10, -120, -30):
		U.lamp(self, Vector3(-2.5, 0, z))
		U.lamp(self, Vector3(16, 0, z - 15), Color(1.0, 0.78, 0.5), false)
	# para
	for z in range(-6, -116, -5):
		_coin(Vector3(sin(z * 0.2) * 3.0, 0.8, z))
	for i in 12:
		_coin(Vector3(-19, 0.8, -20 - i * 4))
		_coin(Vector3(19, 0.8, -40 - i * 4))
	# izler
	_clue(Vector3(-19, 0, -22))
	_clue(Vector3(19.5, 0, -64))
	_clue(Vector3(-17, 0, -102))
	# halk
	var tops := [Color(0.6, 0.2, 0.2), Color(0.2, 0.3, 0.5), Color(0.7, 0.65, 0.5), Color(0.25, 0.4, 0.3), Color(0.45, 0.3, 0.5), Color(0.8, 0.8, 0.78)]
	var j := 0
	for z in range(-12, -100, -14):
		var c := {"top": tops[j % 6], "bottom": Color(0.15, 0.15, 0.18), "skin": Color(0.78, 0.62, 0.5)}
		if j % 2 == 1:
			c["scarf"] = tops[(j + 3) % 6]
			c["coat"] = true
		elif j % 3 == 0:
			c["beard"] = Color(0.15, 0.12, 0.1)
		_npc(Vector3(-9 if j % 2 == 0 else 9, 0, z + (1.9 if j % 2 == 0 else -5.1)), Vector3(0, 0, -1 if j % 2 == 0 else 1), c)
		j += 1
	# Kadir Baba ve çay masası
	kadir = _npc(Vector3(-4.6, 0, -36), Vector3(1, 0, 0.6), {"top": Color(0.35, 0.25, 0.15), "bottom": Color(0.2, 0.18, 0.15), "hair": Color(0.9, 0.9, 0.9), "beard": Color(0.92, 0.92, 0.92), "coat": true, "cane": true, "skin": Color(0.75, 0.6, 0.5), "scale": 0.96})
	U.cyl(self, 0.4, 0.05, Vector3(-4.0, 0.7, -37.0), U.mat(Color(0.5, 0.4, 0.3), 0.4, Color(0, 0, 0), 0.0, 0.6))
	U.cyl(self, 0.04, 0.7, Vector3(-4.0, 0.35, -37.0), U.mat(Color(0.2, 0.2, 0.2)))
	U.cyl(self, 0.04, 0.09, Vector3(-4.0, 0.77, -37.0), U.mat(Color(0.7, 0.2, 0.1), 0.2, Color(0.8, 0.3, 0.1), 0.8))
	interact.append({"pos": func(): return kadir.global_position, "r": 3.0, "key": "b_talk", "fn": _talk_kadir, "on": func(): return true})
	# haydutlar (3. izin yanında)
	_spawn_enemy(Vector3(-14, 0.1, -98))
	_spawn_enemy(Vector3(-12, 0.1, -105))
	# kapı 1
	var stone := U.noise_mat(Color(0.4, 0.37, 0.33), Color(0.3, 0.28, 0.25), 0.4)
	U.solid(self, Vector3(20, 7, 2), Vector3(-14, 3.5, -122), stone)
	U.solid(self, Vector3(20, 7, 2), Vector3(14, 3.5, -122), stone)
	U.box(self, Vector3(8, 1.5, 2), Vector3(0, 6.25, -122), stone)
	gate1 = U.solid(self, Vector3(8, 5.5, 0.5), Vector3(0, 2.75, -122), U.mat(Color(0.15, 0.13, 0.12), 0.5, Color(0.5, 0.3, 1.0), 0.25, 0.7))

func _car(x: float, z: float, col: Color) -> void:
	U.solid(self, Vector3(1.9, 0.9, 4.3), Vector3(x, 0.75, z), U.mat(col, 0.35, Color(0, 0, 0), 0.0, 0.5))
	U.box(self, Vector3(1.7, 0.7, 2.2), Vector3(x, 1.5, z + 0.2), U.mat(Color(0.08, 0.1, 0.12), 0.1, Color(0, 0, 0), 0.0, 0.6))
	var tire := U.mat(Color(0.05, 0.05, 0.05))
	for dx in [-0.95, 0.95]:
		for dz in [-1.4, 1.4]:
			U.cyl(self, 0.35, 0.25, Vector3(x + dx, 0.35, z + dz), tire).rotation.z = PI / 2.0

func _road() -> void:
	for i in 14:
		var z := -136.0 - i * 21.0
		_bld(-15, z, 12, 20.5, rng.randf_range(10, 22))
		_bld(15, z, 12, 20.5, rng.randf_range(10, 22))
	# yol çizgisi
	var line := U.mat(Color(0.8, 0.8, 0.7), 0.7)
	for z in range(-130, -416, -8):
		U.box(self, Vector3(0.2, 0.02, 3.0), Vector3(0, 0.01, z), line)
	var crate := U.noise_mat(Color(0.45, 0.32, 0.18), Color(0.3, 0.2, 0.1), 1.2)
	var side := 1.0
	var ccols := [Color(0.6, 0.1, 0.1), Color(0.75, 0.75, 0.78), Color(0.1, 0.2, 0.45), Color(0.9, 0.75, 0.1)]
	var n := 0
	for z in range(-160, -410, -24):
		if n % 2 == 0:
			_car(4.2 * side, z, ccols[n % 4])
		else:
			U.solid(self, Vector3(2.2, 2.0, 2.2), Vector3(3.0 * side, 1.0, z), crate)
			U.solid(self, Vector3(1.6, 1.4, 1.6), Vector3(3.0 * side - 2.0 * side, 0.7, z - 1.0), crate)
		side = -side
		n += 1
	for z in range(-140, -416, -46):
		U.lamp(self, Vector3(-7.6, 0, z))
	for z in range(-132, -414, -3):
		_coin(Vector3(sin(z * 0.045) * 4.5, 0.9, z))
	# motor
	bike = Node3D.new()
	add_child(bike)
	bike.position = Vector3(3.0, 0, -128)
	var bm := U.mat(Color(0.5, 0.08, 0.08), 0.3, Color(0, 0, 0), 0.0, 0.6)
	var tire := U.mat(Color(0.05, 0.05, 0.05))
	for dz in [-0.75, 0.75]:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.34
		U.mi(bike, tm, Vector3(0, 0.34, dz), tire).rotation.z = PI / 2.0
	U.box(bike, Vector3(0.28, 0.3, 1.1), Vector3(0, 0.7, 0), bm)
	U.box(bike, Vector3(0.3, 0.1, 0.6), Vector3(0, 0.9, 0.3), U.mat(Color(0.08, 0.08, 0.08)))
	U.box(bike, Vector3(0.7, 0.05, 0.05), Vector3(0, 1.1, -0.6), U.mat(Color(0.6, 0.6, 0.6), 0.3, Color(0, 0, 0), 0.0, 0.9))
	U.cyl(bike, 0.03, 0.6, Vector3(0, 0.75, -0.68), U.mat(Color(0.6, 0.6, 0.6), 0.3, Color(0, 0, 0), 0.0, 0.9)).rotation.x = -0.4
	U.sph(bike, 0.08, Vector3(0, 0.95, -0.82), U.mat(Color(1, 1, 0.8), 0.2, Color(1, 0.95, 0.7), 4.0))
	interact.append({"pos": func(): return bike.global_position, "r": 2.6, "key": "b_ride", "fn": func(): player.mount(bike), "on": func(): return not player.riding})

func _yard() -> void:
	var metal := U.noise_mat(Color(0.32, 0.34, 0.36), Color(0.22, 0.23, 0.25), 0.3, 0.6)
	U.solid(self, Vector3(2, 8, 104), Vector3(-22, 4, -470), metal)
	U.solid(self, Vector3(2, 8, 104), Vector3(22, 4, -470), metal)
	U.solid(self, Vector3(16, 8, 2), Vector3(-13, 4, -420), metal)
	U.solid(self, Vector3(16, 8, 2), Vector3(13, 4, -420), metal)
	var cc := [Color(0.55, 0.15, 0.1), Color(0.1, 0.3, 0.5), Color(0.2, 0.4, 0.2), Color(0.6, 0.45, 0.1)]
	var ps := [Vector3(-13, 0, -440), Vector3(12, 0, -452), Vector3(-10, 0, -470), Vector3(14, 0, -482), Vector3(-14, 0, -496), Vector3(6, 0, -504)]
	for i in ps.size():
		var p: Vector3 = ps[i]
		var s := U.solid(self, Vector3(2.6, 2.8, 7.0), p + Vector3(0, 1.4, 0), U.mat(cc[i % 4], 0.6, Color(0, 0, 0), 0.0, 0.4))
		s.rotation.y = rng.randf_range(-0.5, 0.5)
	U.lamp(self, Vector3(-19, 0, -445), Color(0.8, 0.9, 1.0))
	U.lamp(self, Vector3(19, 0, -470), Color(0.8, 0.9, 1.0))
	U.lamp(self, Vector3(-19, 0, -498), Color(0.8, 0.9, 1.0))
	U.solid(self, Vector3(17, 8, 2), Vector3(-13.5, 4, -520), metal)
	U.solid(self, Vector3(17, 8, 2), Vector3(13.5, 4, -520), metal)
	gate2 = U.solid(self, Vector3(10, 6, 0.5), Vector3(0, 3, -520), U.mat(Color(0.15, 0.13, 0.12), 0.5, Color(0.5, 0.3, 1.0), 0.25, 0.7))

func _arena() -> void:
	var dark := U.noise_mat(Color(0.16, 0.15, 0.2), Color(0.1, 0.09, 0.13), 0.3, 0.5)
	U.solid(self, Vector3(2, 10, 46), Vector3(-15, 5, -543), dark)
	U.solid(self, Vector3(2, 10, 46), Vector3(15, 5, -543), dark)
	U.solid(self, Vector3(32, 10, 2), Vector3(0, 5, -566), dark)
	var tm := TorusMesh.new()
	tm.inner_radius = 2.6
	tm.outer_radius = 3.0
	var ring := U.mi(self, tm, Vector3(0, 3.4, -563), U.mat(Color(0.3, 0.25, 0.6), 0.3, Color(0.5, 0.35, 1.0), 2.5, 0.8))
	ring.rotation.x = PI / 2.0
	var l := OmniLight3D.new()
	l.position = Vector3(0, 4, -558)
	l.light_color = Color(0.6, 0.45, 1.0)
	l.light_energy = 3.0
	l.omni_range = 22.0
	add_child(l)
	boss = _npc(Vector3(0, 0, -550), Vector3(0, 0, 1), {"top": Color(0.2, 0.18, 0.3), "bottom": Color(0.1, 0.1, 0.14), "hair": Color(0.3, 0.3, 0.32), "beard": Color(0.3, 0.3, 0.32), "coat": true, "skin": Color(0.72, 0.58, 0.48), "scale": 1.18})

func _mosque() -> void:
	var st := U.mat(Color(0.3, 0.28, 0.3), 0.9)
	var c := Vector3(-70, 0, -235)
	U.box(self, Vector3(34, 16, 34), c + Vector3(0, 8, 0), st)
	U.sph(self, 15.0, c + Vector3(0, 17, 0), st).scale.y = 0.8
	for dx in [-20.0, 20.0]:
		for dz in [-20.0, 20.0]:
			U.cyl(self, 1.1, 42.0, c + Vector3(dx, 21, dz), st)
			U.cyl(self, 1.3, 6.0, c + Vector3(dx, 45, dz), st, 0.0)

func _spawn_enemy(p: Vector3) -> Enemy:
	var e := Enemy.new()
	add_child(e)
	e.global_position = p
	e.killed.connect(_on_killed)
	return e

func _on_killed(e: Enemy) -> void:
	var p := e.global_position
	for i in 3:
		_coin(p + Vector3(rng.randf_range(-1, 1), 0.8, rng.randf_range(-1, 1)))
	if flags.has("yard") and not flags.has("yard_done"):
		alive -= 1
		if alive <= 0:
			_next_wave()

func _next_wave() -> void:
	if wave >= WAVES.size():
		flags["yard_done"] = true
		player.hp = min(100.0, player.hp + 40.0)
		_open(gate2)
		ui.objective("o_boss")
		checkpoint = Vector3(0, 0.1, -514)
		return
	if wave == 1:
		ui.mono("m_wave")
	var n: int = WAVES[wave]
	wave += 1
	alive = n
	if not fast:
		await get_tree().create_timer(1.5).timeout
	for i in n:
		var p := Vector3(rng.randf_range(-16, 16), 0.1, rng.randf_range(-505, -470))
		var e := _spawn_enemy(p)
		e.target = player
		e.sight = 80.0
		e.speed = 3.4 + wave * 0.3

func _open(g: Node3D) -> void:
	if g == null:
		return
	var tw := create_tween()
	tw.tween_property(g, "position:y", -4.0, 0.05 if fast else 1.6)
	tw.tween_callback(g.queue_free)
	Sfx.play("portal")

func _talk(lines: Array) -> void:
	busy = true
	player.control = false
	touch.active = false
	touch.reset()
	if not fast:
		for l in lines:
			await ui.say(l[0], l[1])
	touch.active = true
	player.control = true
	busy = false

func _add_coins(n: int) -> void:
	G.coins += n
	ui.set_coins(G.coins)
	Sfx.play("coin")

func _talk_kadir() -> void:
	if busy:
		return
	if G.talked_kadir:
		await _talk([["kadir", "k_again"]])
		return
	await _talk([["kadir", "k_1"], ["zeki", "k_2"], ["kadir", "k_3"], ["zeki", "k_4"], ["kadir", "k_5"], ["kadir", "k_6"], ["kadir", "k_7"]])
	G.talked_kadir = true
	_add_coins(15)

func _on_hurt() -> void:
	if player.hp < 40.0 and player.hp > 0.0 and not flags.has("hurt"):
		flags["hurt"] = true
		ui.mono("m_hurt")

func _on_died() -> void:
	if busy:
		return
	busy = true
	player.control = false
	ui.mono("m_dead")
	if not fast:
		await ui.fade(1.0, 0.8)
	if player.riding:
		player.dismount(self)
	player.global_position = checkpoint
	player.velocity = Vector3.ZERO
	player.hp = 100.0
	flags.erase("hurt")
	if not fast:
		await ui.fade(0.0, 0.8)
	player.control = true
	busy = false

func _boss_fight() -> void:
	if player.riding:
		player.dismount(self)
	player.human.face(Vector3(0, 0, -1))
	await _talk([["boss1", "b_1"], ["zeki", "b_2"], ["boss1", "b_3"], ["zeki", "b_4"]])
	busy = true
	player.control = false
	touch.active = false
	var won := false
	while not won:
		var d := Duel.new()
		d.hint = G.talked_kadir
		d.auto = fast
		d.shot.connect(func(at_boss: bool):
			if at_boss:
				boss.flash()
				boss.punch_t = 0.0
			else:
				player.human.flash())
		ui.add_child(d)
		won = await d.finished
		d.queue_free()
		if not won:
			ui.mono("d_lost", 3.0)
			await get_tree().create_timer(2.5).timeout
	var tw := create_tween()
	tw.tween_property(boss, "rotation:x", -PI / 2.0, 0.6)
	tw.parallel().tween_property(boss, "position:y", 0.25, 0.6)
	await _talk([["boss1", "b_win1"], ["zeki", "b_win2"]])
	kadir.position = Vector3(3, 0, -544)
	kadir.face(Vector3(-1, 0, 0.3))
	await _talk([["kadir", "b_win3"]])
	_add_coins(50)
	G.save()
	player.control = false
	touch.active = false
	completed.emit()

func _process(delta: float) -> void:
	if player == null:
		return
	var pp := player.global_position
	ui.set_hp(player.hp)
	# para
	var reach := 2.4 if player.riding else 1.4
	var i := coins.size() - 1
	while i >= 0:
		var c: MeshInstance3D = coins[i]
		c.rotation.y += delta * 3.0
		if abs(c.position.z - pp.z) < reach and c.position.distance_to(pp + Vector3(0, 0.8, 0)) < reach:
			c.queue_free()
			coins.remove_at(i)
			_add_coins(1)
		i -= 1
	# izler
	for n in clues.duplicate():
		if (n as Node3D).position.distance_to(pp) < 1.8:
			clues.erase(n)
			n.queue_free()
			clue_count += 1
			Sfx.play("ok")
			ui.mono("m_clue%d" % clue_count)
			if clue_count >= 3:
				_open(gate1)
				gate1 = null
				ui.objective("o_gate")
	# etkileşim
	var best = null
	if not busy:
		for it in interact:
			if it["on"].call() and (it["pos"].call() as Vector3).distance_to(pp) < it["r"]:
				best = it
	if best:
		touch.interact_label = G.t(best["key"])
	elif player.riding:
		touch.interact_label = G.t("b_off")
	else:
		touch.interact_label = ""
	touch.show_fight = not player.riding
	if touch.consume("interact") and not busy:
		if best:
			best["fn"].call()
		elif player.riding:
			player.dismount(self)
	# düşman hedefi
	if not flags.has("thugs") and pp.z < -82.0:
		flags["thugs"] = true
		ui.mono("m_thugs")
		for e in get_tree().get_nodes_in_group("enemy"):
			e.target = player
	if not flags.has("gate") and pp.z < -125.0:
		flags["gate"] = true
		checkpoint = Vector3(0, 0.1, -127)
		ui.objective("o_road")
		ui.mono("m_bike")
	if not flags.has("road") and pp.z < -260.0:
		flags["road"] = true
		ui.mono("m_road")
	if not flags.has("yard") and pp.z < -424.0:
		flags["yard"] = true
		if player.riding:
			player.dismount(self)
		checkpoint = Vector3(0, 0.1, -426)
		ui.objective("o_fight")
		ui.mono("m_yard")
		_next_wave()
	if not flags.has("boss") and flags.has("yard_done") and pp.z < -536.0:
		flags["boss"] = true
		_boss_fight()
