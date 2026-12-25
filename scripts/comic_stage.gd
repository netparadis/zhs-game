class_name ComicStage
extends City
# Çizgi roman karelerinin 3B sahnesi: oda, sokak, oyuncular. shot(id) her kareyi dizer.
var cam: Camera3D
var zeki: Avatar
var zehra: Avatar
var loop_a: Avatar
var kadir: Avatar
var baby: Node3D
var portal: Node3D
var lamp: OmniLight3D
var toy: Node3D
const AV := "res://assets/characters/zeki.glb"
const PORTAL_P := Vector3(-1.5, 1.45, -3.2)

func _ready() -> void:
	rng.seed = 5
	env(Vector3(deg_to_rad(-30), deg_to_rad(200), 0), Color(1.0, 0.7, 0.48), 1.3, Color(0.7, 0.5, 0.42), 0.004, 0.75, 0.45, 0.9)
	base_mats()
	# dış sokak (uzakta)
	U.solid(self, Vector3(60, 1, 120), Vector3(200, -0.5, 0), pbr("ground", 0.45, Color(0.6, 0.57, 0.55), Color(0.36, 0.34, 0.32), Color(0.2, 0.19, 0.18)))
	block(180, -50, 195.8, 50, "E")
	block(204.2, -50, 220, 50, "W")
	laundry(Vector3(195.8, 5.4, -8), Vector3(204.2, 5.4, -8))
	mosque(Vector3(215, 0, -120))
	# oda
	var wallm := pbr("wall_c", 0.6, Color(0.95, 0.88, 0.78), Color(0.55, 0.47, 0.38), Color(0.45, 0.38, 0.3))
	var floorm := pbr("wood", 0.9, Color(1.5, 1.2, 0.95), Color(0.3, 0.2, 0.13), Color(0.22, 0.14, 0.09))
	U.box(self, Vector3(10, 0.2, 8), Vector3(0, -0.1, 0), floorm)
	U.box(self, Vector3(10, 3.2, 0.2), Vector3(0, 1.6, -4), wallm)
	U.box(self, Vector3(0.2, 3.2, 8), Vector3(-5, 1.6, 0), wallm)
	U.box(self, Vector3(0.2, 3.2, 8), Vector3(5, 1.6, 0), wallm)
	U.box(self, Vector3(10, 3.2, 0.2), Vector3(0, 1.6, 4), wallm)
	U.box(self, Vector3(10.4, 0.3, 8.4), Vector3(0, 3.35, 0), wallm)
	U.box(self, Vector3(4, 0.02, 3), Vector3(0, 0.01, 0.5), U.mat(Color(0.5, 0.12, 0.12), 0.95))
	var wood: Material = M["crate"]
	U.box(self, Vector3(1.6, 0.08, 0.9), Vector3(2.6, 0.75, 1.2), wood)
	for dx in [-0.7, 0.7]:
		for dz in [-0.35, 0.35]:
			U.box(self, Vector3(0.07, 0.75, 0.07), Vector3(2.6 + dx, 0.37, 1.2 + dz), wood)
	U.cyl(self, 0.22, 0.14, Vector3(2.6, 0.86, 1.2), U.mat(Color(0.95, 0.9, 0.85), 0.6))
	U.cyl(self, 0.012, 0.1, Vector3(2.6, 0.98, 1.2), U.mat(Color(1, 0.4, 0.4)))
	U.sph(self, 0.03, Vector3(2.6, 1.06, 1.2), U.mat(Color(1, 0.8, 0.3), 0.3, Color(1, 0.7, 0.2), 5.0))
	U.box(self, Vector3(0.45, 0.05, 0.45), Vector3(3.7, 0.45, 0.2), wood)
	U.box(self, Vector3(0.45, 0.6, 0.05), Vector3(3.7, 0.75, -0.02), wood)
	U.box(self, Vector3(2.4, 0.45, 0.9), Vector3(2.6, 0.22, -3.2), U.mat(Color(0.2, 0.25, 0.3), 0.9))
	U.box(self, Vector3(2.4, 0.6, 0.2), Vector3(2.6, 0.7, -3.6), U.mat(Color(0.2, 0.25, 0.3), 0.9))
	# balonlar
	for i in 5:
		var bc := Color.from_hsv(i * 0.19, 0.6, 0.9)
		U.sph(self, 0.17, Vector3(3.6 + (i % 2) * 0.4, 2.3 + i * 0.12, 2.6 - i * 0.3), U.mat(bc, 0.3)).scale.y = 1.2
	# kapı (Kadir Baba burada belirir)
	U.box(self, Vector3(0.12, 2.2, 1.1), Vector3(4.92, 1.1, 2.6), U.mat(Color(0.02, 0.02, 0.03)))
	lamp = OmniLight3D.new()
	lamp.position = Vector3(0, 2.8, 0.5)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 2.6
	lamp.omni_range = 10.0
	lamp.shadow_enabled = true
	add_child(lamp)
	U.sph(self, 0.14, Vector3(0, 3.05, 0.5), U.mat(Color(1, 0.85, 0.6), 0.3, Color(1, 0.8, 0.5), 3.0))
	# oyuncular
	zeki = Avatar.new().setup(AV)
	add_child(zeki)
	zehra = Avatar.new().setup(AV)
	zehra.style({"outfit": Color(0.1, 0.1, 0.11), "mask": "skin", "skin": Color(0.9, 0.76, 0.68), "scale": 0.93})
	add_child(zehra)
	var scarf := Node3D.new()
	var sm := U.mat(Color(0.86, 0.72, 0.5), 0.85)
	U.sph(scarf, 0.135, Vector3.ZERO, sm).scale = Vector3(1.0, 1.08, 1.05)
	U.cap(scarf, 0.13, 0.36, Vector3(0, -0.2, -0.03), sm).scale = Vector3(1.35, 1.0, 0.9)
	zehra.attach("Head", scarf, Vector3(0, 0.1, -0.035))
	var skirt := Node3D.new()
	U.cyl(skirt, 0.36, 0.95, Vector3.ZERO, U.mat(Color(0.05, 0.05, 0.06), 0.9), 0.2)
	zehra.attach("Hips", skirt, Vector3(0, -0.45, 0))
	baby = Node3D.new()
	U.cap(baby, 0.11, 0.42, Vector3.ZERO, U.mat(Color(0.8, 0.12, 0.12), 0.9)).rotation.z = PI / 2.0
	U.sph(baby, 0.085, Vector3(0.2, 0.03, 0), U.mat(Color(0.88, 0.7, 0.58), 0.6))
	U.sph(baby, 0.088, Vector3(0.215, 0.05, 0.0), U.mat(Color(0.05, 0.04, 0.04), 0.7)).scale = Vector3(0.9, 0.8, 1.0)
	add_child(baby)
	loop_a = Avatar.new().setup(AV)
	loop_a.style({"outfit": Color(0.14, 0.14, 0.18), "mask": "mirror", "gloves": Color(0.04, 0.04, 0.05), "scale": 1.1})
	add_child(loop_a)
	var coat := Node3D.new()
	U.cyl(coat, 0.4, 1.0, Vector3.ZERO, U.mat(Color(0.08, 0.08, 0.1), 0.85), 0.22)
	loop_a.attach("Hips", coat, Vector3(0, -0.45, 0))
	var ring := Node3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.3
	tm.outer_radius = 0.36
	U.mi(ring, tm, Vector3.ZERO, U.mat(Color(0.4, 0.3, 0.9), 0.2, Color(0.55, 0.4, 1.0), 3.0, 0.8)).rotation.x = PI / 2.0
	loop_a.attach("Spine2", ring, Vector3(0, 0.12, -0.24))
	kadir = Avatar.new().setup(AV)
	kadir.style({"outfit": Color(0.55, 0.42, 0.3), "scale": 0.95})
	add_child(kadir)
	var white := U.mat(Color(0.92, 0.92, 0.9), 0.8)
	var beard := Node3D.new()
	U.sph(beard, 0.085, Vector3.ZERO, white).scale = Vector3(1.0, 1.25, 0.8)
	kadir.attach("Head", beard, Vector3(0, 0.035, 0.085))
	var capn := Node3D.new()
	U.sph(capn, 0.108, Vector3.ZERO, white).scale = Vector3(1.0, 0.62, 1.05)
	kadir.attach("Head", capn, Vector3(0, 0.165, 0.0))
	portal = Node3D.new()
	add_child(portal)
	U.portal(portal, PORTAL_P, 1.25, false, true)
	toy = Node3D.new()
	U.sph(toy, 0.09, Vector3(-0.9, 0.09, -1.4), U.mat(Color(0.9, 0.75, 0.3), 0.5))
	U.box(toy, Vector3(0.14, 0.03, 0.08), Vector3(-1.5, 0.03, -2.5), U.mat(Color(0.6, 0.5, 1.0), 0.2, Color(0.55, 0.4, 1.0), 5.0))
	add_child(toy)
	cam = Camera3D.new()
	cam.far = 400.0
	add_child(cam)
	cam.current = true

func _put(a: Avatar, p: Vector3, look: Vector3, pose := "", vis := true) -> void:
	a.visible = vis
	a.position = p
	a.rotation = Vector3(0, atan2(-(look.x - p.x), -(look.z - p.z)), 0)
	a.pose = pose
	a.blend = 0.0
	a.animate(0.0, 0.0)

func _cam(p: Vector3, at: Vector3, fov := 50.0) -> void:
	cam.position = p
	cam.fov = fov
	cam.look_at(at)

func _baby_with(a: Avatar) -> void:
	baby.visible = true
	var f := Basis(Vector3.UP, a.rotation.y) * Vector3(0, 0, -0.27)
	baby.position = a.position + f * a.scale.x + Vector3(0, 1.2 * a.scale.x, 0)
	baby.rotation.y = a.rotation.y

func shot(id: int) -> void:
	portal.visible = false
	toy.visible = false
	baby.visible = false
	lamp.light_energy = 2.6
	_put(loop_a, Vector3(0, 0, 0), Vector3(0, 0, 1), "", false)
	_put(kadir, Vector3(0, 0, 0), Vector3(0, 0, 1), "old", false)
	_put(zeki, Vector3(1.6, 0, 1.0), Vector3(-0.6, 0, 0.6))
	_put(zehra, Vector3(-0.6, 0, 0.6), Vector3(1.6, 0, 1.0), "hold")
	match id:
		1:  # dış sokak, akşam
			zeki.visible = false
			zehra.visible = false
			_cam(Vector3(198.5, 2.2, 26.0), Vector3(201.0, 5.5, -30.0), 55.0)
		2:  # doğum günü: Zehra (arkadan) Adar kucağında, Zeki karşısında
			_baby_with(zehra)
			_cam(Vector3(-2.3, 1.65, 1.9), Vector3(1.2, 1.35, 0.9), 48.0)
		3:  # Zeki yakın plan
			_baby_with(zehra)
			_cam(Vector3(0.35, 1.62, 1.35), Vector3(1.6, 1.62, 1.0), 34.0)
		4:  # portal açılır
			lamp.light_energy = 1.1
			portal.visible = true
			_baby_with(zehra)
			_put(zeki, Vector3(1.6, 0, 1.0), PORTAL_P)
			_put(zehra, Vector3(-0.6, 0, 0.6), PORTAL_P, "hold")
			_baby_with(zehra)
			_cam(Vector3(2.6, 1.5, 3.3), Vector3(-1.0, 1.35, -2.0), 52.0)
		5:  # maskeli adam
			lamp.light_energy = 1.0
			portal.visible = true
			zeki.visible = false
			zehra.visible = false
			_put(loop_a, Vector3(-1.4, 0, -2.2), Vector3(0, 0, 3), "")
			_cam(Vector3(-0.9, 1.75, -0.7), Vector3(-1.4, 1.78, -2.2), 36.0)
		6:  # Zeki savrulur
			lamp.light_energy = 1.3
			portal.visible = true
			_put(loop_a, Vector3(-0.6, 0, -0.4), Vector3(3, 0, 1), "command")
			_put(zehra, Vector3(-1.6, 0, 1.6), Vector3(-0.6, 0, -0.4), "hold")
			_baby_with(zehra)
			_put(zeki, Vector3(3.6, 0.35, 1.9), Vector3(-0.6, 0, -0.4), "fallen")
			zeki.rotation.x = -0.9
			_cam(Vector3(1.0, 1.0, 4.2), Vector3(1.2, 1.1, 0.0), 58.0)
		7:  # Adar'ı alıp portala yürür
			lamp.light_energy = 1.0
			portal.visible = true
			zeki.visible = false
			_put(zehra, Vector3(-0.4, 0, 0.6), PORTAL_P, "reach")
			_put(loop_a, Vector3(-1.45, 0, -2.3), Vector3(-1.5, 0, -6), "hold")
			_baby_with(loop_a)
			_cam(Vector3(0.6, 1.6, 2.4), Vector3(-1.4, 1.4, -2.6), 44.0)
		8:  # Zehra atlar
			lamp.light_energy = 1.0
			portal.visible = true
			zeki.visible = false
			_put(zehra, Vector3(-1.35, 0.45, -1.7), Vector3(-1.5, 0, -6), "reach")
			zehra.rotation.x = 0.5
			_cam(Vector3(1.4, 1.3, -0.2), Vector3(-1.4, 1.5, -2.6), 46.0)
		9:  # Zeki uzanır, portal kapanır
			lamp.light_energy = 1.3
			portal.visible = true
			portal.get_child(0).scale = Vector3(0.45, 0.45, 0.45)
			zehra.visible = false
			_put(zeki, Vector3(-1.1, 0, -1.3), PORTAL_P, "reach")
			_cam(Vector3(-3.4, 1.5, 0.2), Vector3(-1.3, 1.4, -2.4), 48.0)
		10:  # diz çöker
			lamp.light_energy = 1.6
			zehra.visible = false
			toy.visible = true
			_put(zeki, Vector3(-1.1, -0.42, -1.3), Vector3(-1.5, 0, -6), "kneel")
			_cam(Vector3(0.6, 0.75, -0.2), Vector3(-1.1, 0.75, -1.6), 44.0)
		11:  # Kadir Baba kapıda
			lamp.light_energy = 1.6
			zehra.visible = false
			zeki.visible = false
			_put(kadir, Vector3(4.2, 0, 2.6), Vector3(-1, 0, -1), "old", true)
			_cam(Vector3(2.6, 1.55, 1.3), Vector3(4.2, 1.5, 2.6), 36.0)
		12:  # ikisi karşı karşıya
			lamp.light_energy = 1.8
			zehra.visible = false
			toy.visible = true
			_put(zeki, Vector3(0.6, 0, 0.4), Vector3(4.2, 0, 2.6))
			_put(kadir, Vector3(3.6, 0, 2.3), Vector3(0.6, 0, 0.4), "old", true)
			_cam(Vector3(1.6, 1.5, -2.6), Vector3(2.2, 1.4, 1.4), 52.0)
	if id != 9:
		portal.get_child(0).scale = Vector3.ONE
	if id != 6:
		zeki.rotation.x = 0.0
	if id != 8:
		zehra.rotation.x = 0.0
