class_name Stage1
extends City
# Bölüm 1 — İstanbul: çarşı mahallesi (dallı sokaklar), meydan bulmacası, motor kovalamacası, depo, Bekçi
signal completed
var ui: GameUI
var touch: TouchPad
var hero: Hero
var menu_cam: Camera3D
var playing := false
var fast := false
var t := 0.0
var coins: Array = []
var clues: Array = []
var clue_count := 0
var interact: Array = []
var flags := {}
var checkpoint := Vector3(0, 0.1, 4)
var gate1: Node3D
var gate2: Node3D
var cage: Node3D
var kadir: Avatar
var boss: Avatar
var bike: Node3D
var bike_home := Vector3(2.6, 0, -121)
var levers: Array = []
var lever_seq: Array = []
var wave := 0
var alive := 0
var busy := false
var chase_t := -1.0
var portal_light: OmniLight3D
var coin_mesh: CylinderMesh
var coin_mat: StandardMaterial3D
const WAVES := [3, 4, 5]
const CHASE_TIME := 50.0
const W := 4.2

func _ready() -> void:
	rng.seed = 11
	env(Vector3(deg_to_rad(-36), deg_to_rad(196), 0), Color(1.0, 0.7, 0.48), 1.5, Color(0.72, 0.5, 0.42), 0.007)
	base_mats()
	var ground := pbr("ground", 0.45, Color(0.6, 0.57, 0.55), Color(0.36, 0.34, 0.32), Color(0.2, 0.19, 0.18))
	U.solid(self, Vector3(320, 1, 520), Vector3(40, -0.5, -200), ground)
	coin_mesh = CylinderMesh.new()
	coin_mesh.top_radius = 0.26
	coin_mesh.bottom_radius = 0.26
	coin_mesh.height = 0.05
	coin_mesh.radial_segments = 14
	coin_mat = U.mat(Color(1.0, 0.8, 0.2), 0.25, Color(1.0, 0.7, 0.1), 1.0, 0.9)
	_map()
	_bazaar()
	_road()
	_yard()
	hero = Hero.new()
	hero.touch = touch
	add_child(hero)
	hero.global_position = checkpoint
	hero.died.connect(_on_died)
	hero.hurt.connect(_on_hurt)
	menu_cam = Camera3D.new()
	menu_cam.fov = 50
	menu_cam.far = 500.0
	add_child(menu_cam)

# ---------- harita ----------
func _map() -> void:
	# çarşı mahallesi
	block(-46, -49.8, -W, 18, "EN")
	block(-W, 10, W, 18, "N")
	block(W, -34, 38, 18, "W")
	block(W, -49.8, 38, -34, "WNE")
	block(38, -34, 80, -26, "N")
	block(-54, -58.2, -46, -49.8, "E")
	block(-46, -116, -W, -58.2, "SE")
	block(W, -107.6, 38, -58.2, "WSNE")
	block(38, -107.6, 50, -74, "SEN")
	block(58.4, -107.6, 80, -74, "WS")
	block(58.4, -116, 66, -107.6, "W")
	block(72, -74, 80, -34, "W")
	block(W, -124, 66, -116, "SW")
	# kovalamaca yolu
	block(-20, -236, -W, -116, "E", true)
	block(W, -214, 20, -124, "WN", true)
	block(20, -214, 104, -200, "N", true)
	block(-W, -236, 81.6, -222.4, "S", true)
	block(81.6, -300, 95.6, -222.4, "ES", true)
	block(104, -300, 118, -200, "W", true)
	mosque(Vector3(-90, 0, -150))
	mosque(Vector3(150, 0, -260), 0.8)

func _coin(p: Vector3) -> void:
	var c := U.mi(self, coin_mesh, p, coin_mat)
	c.rotation.z = PI / 2.0
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coins.append(c)

func _coin_line(a: Vector3, b: Vector3, step := 3.0) -> void:
	var n := int(a.distance_to(b) / step)
	for i in n + 1:
		_coin(a.lerp(b, float(i) / max(n, 1)) + Vector3(0, 0.85, 0))

func _clue(p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	var m := U.mat(Color(0.6, 0.5, 1.0), 0.2, Color(0.55, 0.4, 1.0), 5.0)
	U.box(n, Vector3(0.3, 0.08, 0.18), Vector3(0, 0.7, 0), m).rotation = Vector3(0.4, 0.3, 0.2)
	var beam := U.cyl(n, 0.05, 6.0, Vector3(0, 3.2, 0), U.mat(Color(0.6, 0.5, 1.0, 0.25), 0.2, Color(0.55, 0.4, 1.0), 2.0))
	(beam.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.45, 1.0)
	l.light_energy = 1.5
	l.omni_range = 5.0
	l.position.y = 1.0
	n.add_child(l)
	clues.append(n)
	return n

func _foe(p: Vector3, sight := 13.0) -> Foe:
	var e := Foe.new()
	add_child(e)
	e.global_position = p
	e.home = p
	e.sight = sight
	e.target = hero
	e.killed.connect(_on_killed)
	return e

func _stall(p: Vector3, yaw: float, col: Color) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var wood: Material = M["crate"]
	U.solid(n, Vector3(3.2, 0.95, 1.3), Vector3(0, 0.48, 0), wood)
	for dx in [-1.5, 1.5]:
		U.box(n, Vector3(0.08, 2.5, 0.08), Vector3(dx, 1.25, -0.6), wood)
		U.box(n, Vector3(0.08, 2.5, 0.08), Vector3(dx, 1.25, 0.6), wood)
	var aw := U.box(n, Vector3(3.6, 0.05, 2.2), Vector3(0, 2.6, 0.2), U.mat(col, 0.95))
	aw.rotation.x = 0.16
	for i in 9:
		var gc := Color.from_hsv(rng.randf(), 0.7, 0.8)
		U.sph(n, 0.13, Vector3(-1.3 + i * 0.32, 1.07, rng.randf_range(-0.4, 0.4)), U.mat(gc, 0.6))

func _lever(p: Vector3, yaw: float, id: int, label: String, col: Color) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	U.solid(n, Vector3(0.7, 1.0, 0.5), Vector3(0, 0.5, 0), M["stone"])
	U.sph(n, 0.11, Vector3(0, 1.12, 0), U.mat(col, 0.2, col, 2.5))
	var piv := Node3D.new()
	piv.position = Vector3(0, 0.95, 0.28)
	n.add_child(piv)
	U.cyl(piv, 0.035, 0.6, Vector3(0, 0.3, 0), M["iron"])
	U.sph(piv, 0.07, Vector3(0, 0.62, 0), M["brass"])
	piv.rotation.x = -0.6
	var lb := Label3D.new()
	lb.text = label
	lb.font = Sk.black()
	lb.font_size = 64
	lb.pixel_size = 0.004
	lb.position = Vector3(0, 0.55, 0.26)
	lb.modulate = col.lerp(Color(1, 1, 1), 0.4)
	lb.outline_size = 12
	n.add_child(lb)
	levers.append(piv)
	interact.append({"pos": func(): return n.global_position, "r": 2.0, "key": "b_pull", "fn": _pull.bind(id), "on": func(): return not flags.has("cage_open")})

func _bazaar() -> void:
	# giriş sokağı süsleri
	for z in [-8.0, -22.0, -36.0, -70.0, -88.0]:
		laundry(Vector3(-W, 5.4, z), Vector3(W, 5.4, z))
	for i in 6:
		wire(Vector3(-W, rng.randf_range(6.5, 9.0), -4.0 - i * 17.0), Vector3(W, rng.randf_range(6.5, 9.0), -6.0 - i * 17.0))
	prop("WoodenTable_01", Vector3(-3.0, 0, -9.0), 0.3, 0.6)
	prop("WoodenChair_01", Vector3(-2.3, 0, -9.9), 2.0)
	prop("Barrel_01", Vector3(3.3, 0, -15.0), 0.0, 0.45)
	prop("Barrel_01", Vector3(3.2, 0, -16.1), 1.0, 0.45)
	prop("CoffeeCart_01", Vector3(-2.9, 0, -27.0), 1.57, 0.8)
	prop("CheeseBox_01", Vector3(3.1, 0, -40.0), 0.4)
	_coin_line(Vector3(0, 0, -6), Vector3(0, 0, -44))
	_coin_line(Vector3(-8, 0, -54), Vector3(-36, 0, -54))
	_coin_line(Vector3(8, 0, -54), Vector3(34, 0, -54))
	_coin_line(Vector3(0, 0, -64), Vector3(0, 0, -104))
	_coin_line(Vector3(54.2, 0, -78), Vector3(54.2, 0, -104))
	_coin_line(Vector3(48, 0, -111.8), Vector3(10, 0, -111.8))
	# batı çıkmazı: 1. iz + iki adam
	_clue(Vector3(-43.5, 0, -54))
	crate(Vector3(-40, 0, -51.5), 1.2, 0.3)
	crate(Vector3(-41.2, 0, -56.6), 0.9, 0.8)
	prop("Barrel_01", Vector3(-38.5, 0, -57), 0.0, 0.45)
	_foe(Vector3(-37, 0.1, -53))
	_foe(Vector3(-39, 0.1, -55.5))
	# meydan
	var mc := Vector3(55, 0, -54)
	U.solid(self, Vector3(5.6, 0.5, 5.6), mc + Vector3(0, 0.25, 0), M["stone"]).rotation.y = PI / 4.0
	U.cyl(self, 2.2, 0.06, mc + Vector3(0, 0.52, 0), U.mat(Color(0.1, 0.25, 0.3), 0.05, Color(0, 0, 0), 0.0, 0.7))
	U.cyl(self, 0.35, 2.2, mc + Vector3(0, 1.1, 0), M["stone"])
	U.cyl(self, 1.0, 0.18, mc + Vector3(0, 1.9, 0), M["stone"], 1.2)
	U.sph(self, 0.3, mc + Vector3(0, 2.45, 0), M["brass"])
	# çınar ağacı
	var tp := Vector3(44, 0, -66)
	var bark := U.mat(Color(0.28, 0.2, 0.14), 0.95)
	U.cyl(self, 0.55, 5.0, tp + Vector3(0, 2.5, 0), bark, 0.4)
	var leaf := U.mat(Color(0.16, 0.28, 0.12), 0.95)
	for i in 7:
		U.sph(self, rng.randf_range(2.0, 3.0), tp + Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(5.5, 8.0), rng.randf_range(-2.5, 2.5)), leaf)
	var tb := StaticBody3D.new()
	tb.position = tp + Vector3(0, 1, 0)
	add_child(tb)
	var tcs := CollisionShape3D.new()
	var tsh := CylinderShape3D.new()
	tsh.radius = 0.6
	tsh.height = 2.0
	tcs.shape = tsh
	tb.add_child(tcs)
	_stall(Vector3(42, 0, -38.5), 0.0, Color(0.6, 0.12, 0.1))
	_stall(Vector3(50, 0, -38.5), 0.0, Color(0.12, 0.3, 0.42))
	_stall(Vector3(69, 0, -50), -PI / 2.0, Color(0.75, 0.6, 0.3))
	_stall(Vector3(69, 0, -58), -PI / 2.0, Color(0.2, 0.38, 0.22))
	for i in 4:
		var a := i * PI / 2.0 + 0.4
		_coin(mc + Vector3(cos(a) * 6.0, 0.85, sin(a) * 6.0))
		_coin(mc + Vector3(cos(a + 0.5) * 9.0, 0.85, sin(a + 0.5) * 9.0))
	for lx in [40.0, 70.0]:
		for lz in [-36.0, -72.0]:
			U.lamp(self, Vector3(lx, 0, lz), Color(1.0, 0.78, 0.5), true)
	# Kadir Baba'nın çay masası
	prop("WoodenTable_01", Vector3(45.0, 0, -45.5), 0.2, 0.6)
	prop("WoodenChair_01", Vector3(46.2, 0, -45.0), -1.2)
	kadir = Avatar.new().setup("res://assets/characters/zeki.glb")
	kadir.style({"outfit": Color(0.55, 0.42, 0.3), "scale": 0.95})
	kadir.pose = "old"
	add_child(kadir)
	kadir.position = Vector3(46.4, 0, -43.6)
	kadir.rotation.y = 2.4
	_old_man(kadir)
	U.cyl(self, 0.02, 1.0, Vector3(46.05, 0.5, -44.05), U.mat(Color(0.3, 0.18, 0.08), 0.6))
	interact.append({"pos": func(): return kadir.global_position, "r": 3.0, "key": "b_talk", "fn": _talk_kadir, "on": func(): return true})
	# kol bulmacası (ay - yıldız - güneş)
	_lever(mc + Vector3(-4.6, 0, 3.4), 0.6, 0, "GÜNEŞ", Color(1.0, 0.75, 0.2))
	_lever(mc + Vector3(0, 0, 5.2), 0.0, 1, "AY", Color(0.5, 0.7, 1.0))
	_lever(mc + Vector3(4.6, 0, 3.4), -0.6, 2, "YILDIZ", Color(0.95, 0.95, 1.0))
	# demir kafes + 2. iz
	cage = Node3D.new()
	cage.position = Vector3(66.5, 0, -68.5)
	add_child(cage)
	for i in 4:
		var a := i * PI / 2.0
		var s := U.solid(cage, Vector3(3.0, 2.6, 0.12), Vector3(sin(a) * 1.5, 1.3, cos(a) * 1.5), M["iron"])
		s.rotation.y = a
	for i in 9:
		for a2 in 4:
			var ang := a2 * PI / 2.0
			var off := (i - 4) * 0.33
			var bp := Vector3(sin(ang) * 1.5 + cos(ang) * off, 1.3, cos(ang) * 1.5 - sin(ang) * off)
			U.cyl(cage, 0.03, 2.6, bp, M["brass"])
	_clue(Vector3(66.5, 0, -68.5))
	# 3. iz: kuzey sokağı, üç adam
	_clue(Vector3(30, 0, -111.8))
	crate(Vector3(27, 0, -114.5), 1.3, 0.2)
	crate(Vector3(33.5, 0, -109.0), 1.0, 0.7)
	_foe(Vector3(26, 0.1, -111), 14.0)
	_foe(Vector3(33, 0.1, -113), 14.0)
	_foe(Vector3(36, 0.1, -110.5), 14.0)
	# kapı 1
	gate1 = U.solid(self, Vector3(W * 2.0, 5.5, 0.5), Vector3(0, 2.75, -116.2), U.mat(Color(0.15, 0.13, 0.12), 0.5, Color(0.5, 0.3, 1.0), 0.3, 0.7))
	U.box(self, Vector3(W * 2.0, 1.2, 0.8), Vector3(0, 6.1, -116.2), M["stone"])

func _old_man(a: Avatar) -> void:
	var white := U.mat(Color(0.92, 0.92, 0.9), 0.8)
	var beard := Node3D.new()
	var b := U.sph(beard, 0.085, Vector3.ZERO, white)
	b.scale = Vector3(1.0, 1.25, 0.8)
	a.attach("Head", beard, Vector3(0, 0.035, 0.085))
	var cap := Node3D.new()
	var c := U.sph(cap, 0.108, Vector3.ZERO, white)
	c.scale = Vector3(1.0, 0.62, 1.05)
	a.attach("Head", cap, Vector3(0, 0.165, 0.0))

func _road() -> void:
	# motor
	bike = Node3D.new()
	add_child(bike)
	bike.position = bike_home
	var bm := U.mat(Color(0.5, 0.08, 0.08), 0.3, Color(0, 0, 0), 0.0, 0.6)
	var tire := U.mat(Color(0.05, 0.05, 0.05))
	var chrome := U.mat(Color(0.7, 0.7, 0.72), 0.2, Color(0, 0, 0), 0.0, 1.0)
	for dz in [-0.72, 0.72]:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.33
		U.mi(bike, tm, Vector3(0, 0.33, dz), tire).rotation.z = PI / 2.0
		U.cyl(bike, 0.2, 0.05, Vector3(0, 0.33, dz), chrome).rotation.z = PI / 2.0
	U.cap(bike, 0.17, 0.75, Vector3(0, 0.72, -0.1), bm).rotation.x = PI / 2.0
	U.box(bike, Vector3(0.3, 0.1, 0.62), Vector3(0, 0.84, 0.38), U.mat(Color(0.07, 0.07, 0.07), 0.6))
	U.box(bike, Vector3(0.22, 0.3, 0.5), Vector3(0, 0.5, 0.05), chrome)
	U.box(bike, Vector3(0.68, 0.04, 0.04), Vector3(0, 1.06, -0.55), chrome)
	U.cyl(bike, 0.028, 0.62, Vector3(0, 0.72, -0.64), chrome).rotation.x = -0.42
	U.cyl(bike, 0.04, 0.7, Vector3(0.16, 0.42, 0.45), chrome).rotation.x = PI / 2.0
	U.sph(bike, 0.085, Vector3(0, 0.95, -0.72), U.mat(Color(1, 1, 0.8), 0.2, Color(1, 0.95, 0.7), 4.0))
	interact.append({"pos": func(): return bike.global_position, "r": 2.6, "key": "b_ride", "fn": _mount, "on": func(): return not hero.riding and flags.has("gate")})
	# engeller
	var side := 1.0
	for z in range(-140, -210, -16):
		crate(Vector3(side * 2.2, 0, z), 1.5, rng.randf())
		crate(Vector3(side * 2.4, 1.5, z), 1.0, rng.randf())
		prop("Barrel_01", Vector3(-side * 3.2, 0, z - 6), 0.0, 0.45)
		side = -side
	for x in range(18, 92, 15):
		crate(Vector3(x, 0, -218.2 + side * 2.0), 1.6, rng.randf())
		crate(Vector3(x + 1.2, 0, -218.2 + side * 3.2), 1.0, rng.randf())
		side = -side
	for z in range(-238, -296, -14):
		crate(Vector3(99.8 + side * 2.0, 0, z), 1.5, rng.randf())
		prop("Barrel_01", Vector3(99.8 - side * 3.0, 0, z - 5), 0.0, 0.45)
		side = -side
	_coin_line(Vector3(0, 0, -126), Vector3(0, 0, -210), 4.0)
	_coin_line(Vector3(6, 0, -218.2), Vector3(94, 0, -218.2), 4.0)
	_coin_line(Vector3(99.8, 0, -226), Vector3(99.8, 0, -296), 4.0)
	for z in range(-130, -214, -40):
		U.lamp(self, Vector3(-3.8, 0, z))
	for x in range(10, 96, 40):
		U.lamp(self, Vector3(x, 0, -222.0))
	for z in range(-240, -300, -40):
		U.lamp(self, Vector3(95.9, 0, z))

func _yard() -> void:
	var mw: Material = M["metalwall"]
	wall(68, -301, 95.6, -300, 7, mw)
	wall(104, -301, 132, -300, 7, mw)
	wall(68, -362, 70, -300, 7, mw)
	wall(130, -362, 132, -300, 7, mw)
	wall(68, -364, 96, -362, 7, mw)
	wall(104, -364, 132, -362, 7, mw)
	blocks.append(Rect2(68, -364, 2, 64))
	blocks.append(Rect2(130, -364, 2, 64))
	var cc := [Color(0.55, 0.15, 0.1), Color(0.1, 0.3, 0.5), Color(0.2, 0.4, 0.2), Color(0.6, 0.45, 0.1)]
	var ps := [Vector3(80, 0, -315), Vector3(118, 0, -322), Vector3(84, 0, -340), Vector3(120, 0, -345), Vector3(108, 0, -330), Vector3(92, 0, -354)]
	for i in ps.size():
		var c := pbr("metal", 0.5, cc[i % 4] * 1.6, cc[i % 4], cc[i % 4] * 0.7)
		var s := U.solid(self, Vector3(2.6, 2.8, 7.0), (ps[i] as Vector3) + Vector3(0, 1.4, 0), c)
		s.rotation.y = rng.randf_range(-0.6, 0.6)
	U.lamp(self, Vector3(72, 0, -310), Color(0.8, 0.9, 1.0))
	U.lamp(self, Vector3(128, 0, -335), Color(0.8, 0.9, 1.0))
	U.lamp(self, Vector3(72, 0, -355), Color(0.8, 0.9, 1.0))
	gate2 = U.solid(self, Vector3(8, 6, 0.5), Vector3(100, 3, -363), U.mat(Color(0.15, 0.13, 0.12), 0.5, Color(0.5, 0.3, 1.0), 0.3, 0.7))
	# arena
	var st := pbr("stone", 0.35, Color(0.7, 0.68, 0.72), Color(0.4, 0.38, 0.42), Color(0.3, 0.28, 0.32))
	wall(82, -404, 84, -364, 10, st)
	wall(116, -404, 118, -364, 10, st)
	wall(82, -406, 118, -404, 10, st)
	portal_light = U.portal(self, Vector3(100, 2.9, -402.8), 2.5, true, true)
	boss = Avatar.new().setup("res://assets/characters/zeki.glb")
	boss.style({"outfit": Color(0.22, 0.16, 0.32), "mask": "black", "gloves": Color(0.05, 0.05, 0.06), "scale": 1.2})
	add_child(boss)
	boss.position = Vector3(100, 0, -392)
	boss.rotation.y = PI

# ---------- menü / oyun ----------
func enter_menu() -> void:
	playing = false
	hero.control = false
	hero.spd = 0.0
	hero.global_position = Vector3(1.1, 0.05, -12.0)
	hero.avatar.rotation.y = 0.12
	menu_cam.current = true

func enter_play() -> void:
	playing = true
	hero.global_position = checkpoint
	hero.avatar.rotation.y = 0.0
	hero.cam_yaw = 0.0
	hero.cam_pitch = -0.12
	hero.control = true
	hero.cam.current = true
	ui.minimap.rects = []
	for b in blocks:
		ui.minimap.rects.append([b, Color(0.07, 0.06, 0.1, 0.95)])
	ui.objective("o_clues")
	ui.set_coins(G.coins)
	if not fast:
		get_tree().create_timer(2.0).timeout.connect(func(): ui.mono("m_start"))

func _markers() -> void:
	var ms: Array = []
	for c in clues:
		ms.append([Vector2((c as Node3D).position.x, (c as Node3D).position.z), Sk.VIOLET, "pin"])
	if not G.talked_kadir:
		ms.append([Vector2(kadir.position.x, kadir.position.z), Sk.GOLD, "dot"])
	if flags.has("gate") and not flags.has("yard"):
		ms.append([Vector2(99.8, -300), Sk.GOLD, "pin"])
	if flags.has("yard_done") and not flags.has("done"):
		ms.append([Vector2(100, -392), Sk.RED, "pin"])
	ui.minimap.markers = ms

# ---------- olaylar ----------
func _on_killed(e: Foe) -> void:
	var p := e.global_position
	for i in 3:
		_coin(p + Vector3(rng.randf_range(-1, 1), 0.85, rng.randf_range(-1, 1)))
	if flags.has("yard") and not flags.has("yard_done"):
		alive -= 1
		if alive <= 0:
			_next_wave()

func _next_wave() -> void:
	if wave >= WAVES.size():
		flags["yard_done"] = true
		hero.hp = min(100.0, hero.hp + 40.0)
		_open(gate2)
		ui.objective("o_boss")
		checkpoint = Vector3(100, 0.1, -356)
		return
	if wave == 1:
		ui.mono("m_wave")
	var n: int = WAVES[wave]
	wave += 1
	alive = n
	if not fast:
		await get_tree().create_timer(1.5).timeout
	for i in n:
		var e := _foe(Vector3(rng.randf_range(74, 126), 0.1, rng.randf_range(-358, -335)), 90.0)
		e.speed = 3.1 + wave * 0.3

func _open(g: Node3D) -> void:
	if g == null:
		return
	var tw := create_tween()
	tw.tween_property(g, "position:y", -6.0, 0.05 if fast else 1.6)
	tw.tween_callback(g.queue_free)
	Sfx.play("gate")

func _talk(lines: Array) -> void:
	busy = true
	hero.control = false
	touch.active = false
	touch.reset()
	if not fast:
		for l in lines:
			await ui.say(l[0], l[1])
	touch.active = true
	hero.control = true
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
	await _talk([["kadir", "k_1"], ["zeki", "k_2"], ["kadir", "k_3"], ["zeki", "k_4"], ["kadir", "k_5"], ["kadir", "k_6"], ["kadir", "k_7"], ["kadir", "k_8"]])
	G.talked_kadir = true
	_add_coins(15)

func _pull(id: int) -> void:
	if busy or flags.has("cage_open") or lever_seq.has(id):
		return
	Sfx.play("lever")
	lever_seq.append(id)
	create_tween().tween_property(levers[id], "rotation:x", 0.6, 0.25)
	if lever_seq.size() < 3:
		return
	if lever_seq == [1, 2, 0]:
		flags["cage_open"] = true
		Sfx.play("ok")
		ui.mono("m_cage")
		_open(cage)
	else:
		Sfx.play("fail")
		ui.mono("m_trap")
		lever_seq = []
		for l in levers:
			create_tween().tween_property(l, "rotation:x", -0.6, 0.4)
		if not flags.has("trap"):
			flags["trap"] = true
			_foe(Vector3(53, 0.1, -80), 60.0).alert = true
			_foe(Vector3(55.5, 0.1, -83), 60.0).alert = true

func _mount() -> void:
	hero.mount(bike)
	if not flags.has("yard") and chase_t < 0.0:
		chase_t = CHASE_TIME
		ui.mono("m_road")

func _on_hurt() -> void:
	if hero.hp < 40.0 and hero.hp > 0.0 and not flags.has("hurt"):
		flags["hurt"] = true
		ui.mono("m_hurt")

func _respawn(key: String) -> void:
	if busy:
		return
	busy = true
	hero.control = false
	ui.mono(key)
	if not fast:
		await ui.fade(1.0, 0.8)
	if hero.riding:
		hero.dismount(self)
	if flags.has("gate") and not flags.has("yard"):
		bike.global_position = bike_home
		chase_t = -1.0
		ui.objective("o_road")
	hero.global_position = checkpoint
	hero.velocity = Vector3.ZERO
	hero.hp = 100.0
	flags.erase("hurt")
	if not fast:
		await ui.fade(0.0, 0.8)
	hero.control = true
	busy = false

func _on_died() -> void:
	_respawn("m_dead")

func _boss_fight() -> void:
	hero.avatar.face(Vector3(0, 0, -1), 1.0)
	await _talk([["boss1", "b_1"], ["zeki", "b_2"], ["boss1", "b_3"], ["zeki", "b_4"]])
	busy = true
	hero.control = false
	touch.active = false
	Sfx.music("duel")
	var won := false
	while not won:
		var d := Duel.new()
		d.hint = G.talked_kadir
		d.auto = fast
		d.shot.connect(func(at_boss: bool):
			if at_boss:
				boss.flash()
			else:
				hero.avatar.flash())
		ui.root.add_child(d)
		won = await d.finished
		d.queue_free()
		if not won:
			ui.mono("d_lost", 3.0)
			await get_tree().create_timer(2.5).timeout
	boss.pose = "fallen"
	var tw := create_tween()
	tw.tween_property(boss, "rotation:x", -PI / 2.0, 0.6)
	tw.parallel().tween_property(boss, "position:y", 0.28, 0.6)
	await _talk([["boss1", "b_win1"], ["zeki", "b_win2"]])
	kadir.position = Vector3(103, 0, -386)
	kadir.rotation.y = -1.9
	await _talk([["kadir", "b_win3"]])
	_add_coins(50)
	G.save()
	flags["done"] = true
	hero.control = false
	touch.active = false
	completed.emit()

func _process(delta: float) -> void:
	t += delta
	if portal_light:
		portal_light.light_energy = 3.2 + sin(t * 7.0) * 0.5 + sin(t * 13.0) * 0.3
	if not playing:
		var a := t * 0.12
		menu_cam.position = Vector3(-0.9 + sin(a) * 0.5, 1.55 + sin(a * 1.7) * 0.08, -8.6 + cos(a) * 0.4)
		menu_cam.look_at(Vector3(2.3, 1.45, -26.0))
		cull(menu_cam.position, delta)
		return
	var pp := hero.global_position
	cull(pp, delta)
	ui.set_hp(hero.hp)
	ui.minimap.pos = Vector2(pp.x, pp.z)
	ui.minimap.yaw = hero.avatar.rotation.y
	_markers()
	# altınlar
	var reach := 2.4 if hero.riding else 1.3
	var i := coins.size() - 1
	while i >= 0:
		var c: MeshInstance3D = coins[i]
		if abs(c.position.z - pp.z) < 40.0 and abs(c.position.x - pp.x) < 40.0:
			c.rotation.y += delta * 3.0
			if c.position.distance_to(pp + Vector3(0, 0.85, 0)) < reach:
				c.queue_free()
				coins.remove_at(i)
				_add_coins(1)
		i -= 1
	# izler
	for n in clues.duplicate():
		var cp: Vector3 = (n as Node3D).position
		if cp.distance_to(pp) < 1.5 and not (cp.x > 60.0 and cp.z > -72.0 and not flags.has("cage_open")):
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
	elif hero.riding:
		touch.interact_label = G.t("b_off")
	else:
		touch.interact_label = ""
	touch.show_fight = not hero.riding
	if touch.consume("interact") and not busy:
		if best:
			best["fn"].call()
		elif hero.riding:
			hero.dismount(self)
	# bölgeler
	if not flags.has("thugs") and pp.x < -18.0 and pp.z < -49.0:
		flags["thugs"] = true
		ui.mono("m_thugs")
	if not flags.has("meydan") and pp.x > 40.0 and pp.z > -74.0 and pp.z < -34.0:
		flags["meydan"] = true
		ui.mono("m_meydan")
	if not flags.has("gate") and pp.z < -118.5:
		flags["gate"] = true
		checkpoint = Vector3(0, 0.1, -119.5)
		ui.objective("o_road")
		ui.mono("m_bike")
	# kovalamaca sayacı
	if chase_t > 0.0 and not flags.has("yard") and not busy:
		chase_t -= delta
		ui.objective_text("%s  %d" % [G.t("o_chase"), int(ceil(chase_t))])
		if chase_t <= 0.0:
			chase_t = -1.0
			_respawn("m_late")
	if not flags.has("yard") and pp.z < -303.0:
		flags["yard"] = true
		chase_t = -1.0
		if hero.riding:
			hero.dismount(self)
		checkpoint = Vector3(99.8, 0.1, -305)
		ui.objective("o_fight")
		ui.mono("m_yard")
		_next_wave()
	if not flags.has("boss") and flags.has("yard_done") and pp.z < -380.0:
		flags["boss"] = true
		_boss_fight()
