class_name Intro
extends Node3D
# Açılış sahnesi: Adar'ın kaçırılışı
signal finished
var ui: GameUI
var fast := false
var cam: Camera3D
var zeki: Human
var zehra: Human
var adar: Human
var loop_h: Human
var kadir: Human
var portal: Node3D
var portal_light: OmniLight3D
var lamp: OmniLight3D

func _w(s: float) -> void:
	await get_tree().create_timer(0.01 if fast else s).timeout

func _say(sp: String, key: String) -> void:
	if fast:
		return
	await ui.say(sp, key, 6.0)

func _mv(n: Node3D, to: Vector3, d: float) -> void:
	var tw := create_tween()
	tw.tween_property(n, "position", to, 0.01 if fast else d)
	await tw.finished

func _shot(from: Vector3, at: Vector3, drift := Vector3.ZERO, d := 6.0) -> void:
	cam.position = from
	cam.look_at(at)
	if drift != Vector3.ZERO:
		create_tween().tween_property(cam, "position", from + drift, d)

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.3, 0.28)
	env.ambient_light_energy = 0.5
	env.glow_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var wall := U.noise_mat(Color(0.55, 0.47, 0.38), Color(0.45, 0.38, 0.3), 0.5)
	var floor_m := U.noise_mat(Color(0.3, 0.2, 0.13), Color(0.22, 0.14, 0.09), 0.8, 0.6)
	U.box(self, Vector3(10, 0.2, 8), Vector3(0, -0.1, 0), floor_m)
	U.box(self, Vector3(10, 3.2, 0.2), Vector3(0, 1.6, -4), wall)
	U.box(self, Vector3(0.2, 3.2, 8), Vector3(-5, 1.6, 0), wall)
	U.box(self, Vector3(0.2, 3.2, 8), Vector3(5, 1.6, 0), wall)
	U.box(self, Vector3(10, 0.2, 8), Vector3(0, 3.3, 0), wall)
	# halı, masa, pasta, boş sandalye
	U.box(self, Vector3(4, 0.02, 3), Vector3(0, 0.01, 0.5), U.mat(Color(0.5, 0.12, 0.12)))
	var wood := U.mat(Color(0.32, 0.2, 0.1), 0.5)
	U.box(self, Vector3(1.6, 0.08, 0.9), Vector3(2.6, 0.75, 1.2), wood)
	for dx in [-0.7, 0.7]:
		for dz in [-0.35, 0.35]:
			U.box(self, Vector3(0.07, 0.75, 0.07), Vector3(2.6 + dx, 0.37, 1.2 + dz), wood)
	U.cyl(self, 0.22, 0.14, Vector3(2.6, 0.86, 1.2), U.mat(Color(0.95, 0.9, 0.85), 0.6))
	U.cyl(self, 0.012, 0.1, Vector3(2.6, 0.98, 1.2), U.mat(Color(1, 0.4, 0.4)))
	U.sph(self, 0.025, Vector3(2.6, 1.05, 1.2), U.mat(Color(1, 0.8, 0.3), 0.3, Color(1, 0.7, 0.2), 4.0))
	U.box(self, Vector3(0.45, 0.05, 0.45), Vector3(3.6, 0.45, 0.2), wood)
	U.box(self, Vector3(0.45, 0.6, 0.05), Vector3(3.6, 0.75, -0.02), wood)
	# kanepe
	U.box(self, Vector3(2.4, 0.45, 0.9), Vector3(-2.5, 0.22, -3.2), U.mat(Color(0.2, 0.25, 0.3)))
	U.box(self, Vector3(2.4, 0.6, 0.2), Vector3(-2.5, 0.7, -3.6), U.mat(Color(0.2, 0.25, 0.3)))
	lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 2.9, 0.5)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 2.4
	lamp.omni_range = 9.0
	lamp.shadow_enabled = true
	add_child(lamp)
	U.sph(self, 0.14, Vector3(0, 3.05, 0.5), U.mat(Color(1, 0.85, 0.6), 0.3, Color(1, 0.8, 0.5), 3.0))

	zeki = Human.new().build({"top": Color(0.07, 0.07, 0.08), "bottom": Color(0.12, 0.14, 0.2), "beard": Color(0.07, 0.06, 0.06), "skin": Color(0.78, 0.6, 0.48)})
	zeki.position = Vector3(1.6, 0, 1.0)
	add_child(zeki)
	zeki.face(Vector3(-1, 0, -0.2))
	zehra = Human.new().build({"top": Color(0.08, 0.08, 0.09), "bottom": Color(0.1, 0.1, 0.12), "scarf": Color(0.85, 0.7, 0.45), "skin": Color(0.9, 0.76, 0.68), "coat": true, "scale": 0.94})
	zehra.position = Vector3(-0.6, 0, 0.6)
	add_child(zehra)
	zehra.face(Vector3(1, 0, 0.1))
	zehra.arm_l.rotation.x = 1.2
	zehra.arm_r.rotation.x = 1.2
	adar = Human.new().build({"top": Color(0.8, 0.12, 0.12), "bottom": Color(0.2, 0.2, 0.3), "hair": Color(0.05, 0.04, 0.04), "skin": Color(0.85, 0.68, 0.56), "scale": 0.36})
	zehra.add_child(adar)
	adar.position = Vector3(0, 0.95, -0.3)
	loop_h = Human.new().build({"top": Color(0.14, 0.14, 0.17), "bottom": Color(0.08, 0.08, 0.1), "coat": true, "mask": true, "ring": true, "scale": 1.12})
	loop_h.visible = false
	add_child(loop_h)
	kadir = Human.new().build({"top": Color(0.35, 0.25, 0.15), "bottom": Color(0.2, 0.18, 0.15), "hair": Color(0.9, 0.9, 0.9), "beard": Color(0.92, 0.92, 0.92), "coat": true, "cane": true, "skin": Color(0.75, 0.6, 0.5), "scale": 0.96})
	kadir.position = Vector3(4.2, 0, 3.2)
	kadir.visible = false
	add_child(kadir)
	portal = Node3D.new()
	portal.position = Vector3(-1.5, 1.4, -2.8)
	add_child(portal)
	var pm := U.mat(Color(0.4, 0.3, 1.0), 0.2, Color(0.55, 0.35, 1.0), 6.0)
	var tm := TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.25
	U.mi(portal, tm, Vector3.ZERO, pm).rotation.x = PI / 2.0
	var disc := U.cyl(portal, 1.05, 0.02, Vector3.ZERO, U.mat(Color(0.05, 0.0, 0.15), 0.1, Color(0.25, 0.1, 0.6), 2.0))
	disc.rotation.x = PI / 2.0
	portal_light = OmniLight3D.new()
	portal_light.light_color = Color(0.6, 0.4, 1.0)
	portal_light.light_energy = 0.0
	portal_light.omni_range = 9.0
	portal.add_child(portal_light)
	portal.scale = Vector3(0.001, 0.001, 0.001)
	cam = Camera3D.new()
	cam.fov = 55
	add_child(cam)
	cam.current = true

func _process(delta: float) -> void:
	if portal:
		portal.rotation.z += delta * 2.0

func run() -> void:
	ui.fade_r.color.a = 1.0
	_shot(Vector3(0.5, 1.7, 4.6), Vector3(0.3, 1.2, 0.5), Vector3(0, 0, -0.8), 9.0)
	ui.caption("i_cap")
	await ui.fade(0.0, 0.01 if fast else 1.5)
	await _w(1.2)
	await _say("zehra", "i_1")
	await _say("zeki", "i_2")
	ui.caption("")
	_shot(Vector3(0.6, 1.55, 1.6), Vector3(-0.6, 1.45, 0.6), Vector3(-0.3, 0, 0), 7.0)
	await _say("zehra", "i_3")
	# ışıklar titrer
	for i in 6:
		lamp.light_energy = 0.3 if i % 2 == 0 else 2.0
		await _w(0.12)
	lamp.light_energy = 0.5
	_shot(Vector3(2.5, 1.6, 3.2), Vector3(-1.2, 1.3, -1.5))
	Sfx.play("portal")
	var tw := create_tween()
	tw.tween_property(portal, "scale", Vector3.ONE, 0.01 if fast else 1.2).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(portal_light, "light_energy", 4.0, 0.01 if fast else 1.2)
	await tw.finished
	await _say("zeki", "i_4")
	loop_h.position = Vector3(-1.5, 0, -2.6)
	loop_h.face(Vector3(0.4, 0, 1))
	loop_h.visible = true
	await _mv(loop_h, Vector3(-0.9, 0, -0.3), 1.4)
	# Zeki atılır, savrulur
	_shot(Vector3(-2.6, 1.3, 2.4), Vector3(0.2, 1.2, 0))
	zeki.face(Vector3(-1, 0, -0.5))
	await _mv(zeki, Vector3(0.2, 0, 0.3), 0.35)
	Sfx.play("hit")
	loop_h.arm_r.rotation.x = 1.5
	await _mv(zeki, Vector3(4.2, 0, 1.6), 0.3)
	zeki.rotation.x = -0.9
	zeki.position.y = 0.25
	await _say("zeki", "i_5")
	# Adar alınır
	adar.reparent(loop_h)
	adar.position = Vector3(0.25, 1.0, -0.25)
	zehra.arm_l.rotation.x = 1.6
	zehra.arm_r.rotation.x = 1.6
	loop_h.face(Vector3(-0.3, 0, -1))
	_shot(Vector3(1.8, 1.5, 1.8), Vector3(-1.4, 1.3, -2.4))
	await _mv(loop_h, Vector3(-1.5, 0, -2.7), 1.3)
	loop_h.visible = false
	Sfx.play("portal")
	await _say("zehra", "i_6")
	zehra.face(Vector3(-0.4, 0, -1))
	var tz := create_tween()
	tz.tween_property(zehra, "position", Vector3(-1.5, 0.5, -2.7), 0.01 if fast else 0.55)
	tz.parallel().tween_property(zehra, "scale", Vector3(0.05, 0.05, 0.05), 0.01 if fast else 0.55)
	await tz.finished
	zehra.visible = false
	zeki.rotation.x = 0.0
	zeki.position.y = 0.0
	zeki.face(Vector3(-1, 0, -0.8))
	_shot(Vector3(-3.6, 1.2, -0.6), Vector3(-1.5, 1.3, -2.8))
	create_tween().tween_property(zeki, "position", Vector3(-1.2, 0, -1.6), 0.01 if fast else 0.9)
	await _say("zeki", "i_7")
	var tp := create_tween()
	tp.tween_property(portal, "scale", Vector3(0.001, 0.001, 0.001), 0.01 if fast else 0.5)
	tp.parallel().tween_property(portal_light, "light_energy", 0.0, 0.01 if fast else 0.5)
	await tp.finished
	# diz çöker
	zeki.position.y = -0.42
	zeki.leg_l.rotation.x = -1.4
	zeki.leg_r.rotation.x = -1.4
	zeki.body.rotation.x = -0.25
	lamp.light_energy = 0.9
	# oyuncak ve parça
	U.sph(self, 0.09, Vector3(-0.9, 0.09, -0.9), U.mat(Color(0.9, 0.75, 0.3)))
	U.box(self, Vector3(0.12, 0.03, 0.07), Vector3(-1.5, 0.03, -2.2), U.mat(Color(0.6, 0.5, 1.0), 0.2, Color(0.55, 0.4, 1.0), 4.0))
	_shot(Vector3(-0.2, 0.7, 0.4), Vector3(-1.2, 0.9, -1.6), Vector3(-0.3, 0.1, -0.3), 8.0)
	await _w(1.8)
	await _say("zeki", "i_8")
	await _say("zeki", "i_9")
	kadir.visible = true
	kadir.face(Vector3(-1, 0, -1))
	_shot(Vector3(1.6, 1.5, 0.6), Vector3(4.2, 1.5, 3.2))
	await _say("kadir", "i_10")
	await _say("zeki", "i_11")
	await _say("kadir", "i_12")
	await ui.fade(1.0, 0.01 if fast else 1.2)
	if not fast:
		await ui.title(G.t("title"))
	finished.emit()
