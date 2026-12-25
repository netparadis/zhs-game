class_name City
extends Node3D
# Şehir kurucu: bloklar (çevresi evlerle kaplı dikdörtgenler), duvarlar, eşyalar, portal, ortam
var rng := RandomNumberGenerator.new()
var M := {}
var houses: Array = []      # [Node3D, Vector3 merkez]
var blocks: Array = []      # Rect2 (x, z) — harita için
var cull_t := 0.0
var cull_dist := 78.0
const TEX := "res://assets/ph/tex/"
const SLOTS := ["wall_a", "wall_b", "wall_c", "wall_d", "wall_e", "brick"]
const TINTS := [Color(1, 1, 1), Color(1, 0.96, 0.9), Color(0.92, 0.95, 1.0), Color(1.0, 0.92, 0.85)]

func pbr(slot: String, scale := 0.5, tint := Color(1, 1, 1), fb_a := Color(0.5, 0.5, 0.5), fb_b := Color(0.35, 0.35, 0.35)) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [slot, scale, tint]
	if M.has(key):
		return M[key]
	var m: StandardMaterial3D
	if ResourceLoader.exists(TEX + slot + "_diff.jpg"):
		m = StandardMaterial3D.new()
		m.albedo_texture = load(TEX + slot + "_diff.jpg")
		m.albedo_color = tint
		if ResourceLoader.exists(TEX + slot + "_nor.jpg"):
			m.normal_enabled = true
			m.normal_texture = load(TEX + slot + "_nor.jpg")
			m.normal_scale = 1.2
		if ResourceLoader.exists(TEX + slot + "_rough.jpg"):
			m.roughness_texture = load(TEX + slot + "_rough.jpg")
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(scale, scale, scale)
	else:
		m = U.noise_mat(fb_a * tint, fb_b * tint, scale)
	M[key] = m
	return m

func base_mats() -> void:
	M["glass"] = U.mat(Color(0.05, 0.07, 0.09), 0.08, Color(0, 0, 0), 0.0, 0.6)
	M["glass_lit"] = U.mat(Color(0.4, 0.28, 0.15), 0.12, Color(1.0, 0.66, 0.32), 0.5, 0.3)
	M["sill"] = pbr("stone", 0.8, Color(0.92, 0.9, 0.86), Color(0.7, 0.68, 0.62), Color(0.55, 0.53, 0.5))
	M["stone"] = pbr("stone", 0.5, Color(0.8, 0.78, 0.75), Color(0.5, 0.48, 0.45), Color(0.38, 0.36, 0.34))
	M["roof"] = pbr("roof", 0.6, Color(1, 1, 1), Color(0.6, 0.3, 0.2), Color(0.45, 0.22, 0.15))
	M["iron"] = U.mat(Color(0.06, 0.06, 0.07), 0.5, Color(0, 0, 0), 0.0, 0.8)
	M["brass"] = U.mat(Color(0.8, 0.6, 0.25), 0.3, Color(0, 0, 0), 0.0, 1.0)
	M["frame"] = pbr("wood", 1.5, Color(0.9, 0.88, 0.82), Color(0.8, 0.78, 0.7), Color(0.65, 0.62, 0.55))
	M["crate"] = pbr("wood", 1.3, Color(1.6, 1.3, 1.0), Color(0.5, 0.36, 0.2), Color(0.35, 0.25, 0.14))
	M["metalwall"] = pbr("metal", 0.4, Color(0.75, 0.78, 0.82), Color(0.32, 0.34, 0.36), Color(0.22, 0.23, 0.25))

func env(sun_rot: Vector3, sun_col: Color, sun_e: float, fog: Color, fog_d: float, sky_e := 0.75, amb := 0.8, expo := 0.8) -> void:
	var e := Environment.new()
	var sky := Sky.new()
	var path := "res://assets/ph/hdri/sky.hdr"
	if ResourceLoader.exists(path):
		var pm := PanoramaSkyMaterial.new()
		pm.panorama = load(path)
		pm.energy_multiplier = sky_e
		sky.sky_material = pm
	else:
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color(0.16, 0.22, 0.42)
		sm.sky_horizon_color = Color(0.95, 0.6, 0.38)
		sm.ground_horizon_color = Color(0.6, 0.42, 0.33)
		sm.ground_bottom_color = Color(0.1, 0.09, 0.1)
		sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = amb
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_white = 6.0
	e.tonemap_exposure = expo
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.05
	if fog_d > 0.0:
		e.fog_enabled = true
		e.fog_light_color = fog
		e.fog_density = fog_d
		e.fog_sky_affect = 0.2
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.08
	e.adjustment_saturation = 1.06
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = sun_rot
	sun.light_color = sun_col
	sun.light_energy = sun_e
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_bias = 0.04
	sun.shadow_blur = 1.5
	add_child(sun)

# --- ev: yerel çerçeve. Cephe x=0 düzleminde, sokak -x tarafında, ev +x'e doğru; sıra -z yönünde ilerler ---
func _fb(p: Node, z: float, y: float, out: float, depth: float, h: float, w: float, m: Material, shadow := true) -> MeshInstance3D:
	var b := U.box(p, Vector3(depth, h, w), Vector3(-out, y, z), m)
	if not shadow:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

func _window(p: Node, z: float, y: float, w: float, h: float, shut: Material, lit: bool, out := 0.0) -> void:
	var glass: Material = M["glass_lit"] if lit else M["glass"]
	_fb(p, z, y, out + 0.02, 0.08, h + 0.2, w + 0.2, M["frame"])
	_fb(p, z, y, out + 0.07, 0.03, h, w, glass, false)
	_fb(p, z, y - h * 0.5 - 0.16, out + 0.14, 0.3, 0.08, w + 0.4, M["sill"])
	if shut:
		for d in [-1.0, 1.0]:
			var sh := _fb(p, z + d * (w * 0.5 + 0.1 + w * 0.24), y, out + 0.12, 0.05, h, w * 0.5, shut, false)
			sh.rotation.y = d * 0.35

func _lantern(p: Node, pos: Vector3) -> void:
	var iron: Material = M["iron"]
	U.box(p, Vector3(0.45, 0.04, 0.04), pos + Vector3(0.22, 0.25, 0), iron)
	U.box(p, Vector3(0.18, 0.3, 0.18), pos, U.mat(Color(1.0, 0.8, 0.5), 0.3, Color(1.0, 0.72, 0.4), 3.5))
	U.box(p, Vector3(0.24, 0.04, 0.24), pos + Vector3(0, 0.17, 0), iron)
	var l := OmniLight3D.new()
	l.position = pos + Vector3(-0.3, 0, 0)
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 1.6
	l.omni_range = 7.0
	p.add_child(l)

func _house(row: Node3D, z0: float, w: float, floors: int, depth: float, simple: bool) -> void:
	var hn := Node3D.new()
	row.add_child(hn)
	var fh := 3.1
	var h := floors * fh + 0.5
	var zc := z0 - w * 0.5
	houses.append([hn, row.to_global(Vector3(0, 0, zc))])
	var wall := pbr(SLOTS[rng.randi() % SLOTS.size()], 0.42, TINTS[rng.randi() % TINTS.size()], Color(0.75, 0.62, 0.45), Color(0.6, 0.5, 0.36))
	U.solid(hn, Vector3(depth, h, w - 0.04), Vector3(depth * 0.5, h * 0.5, zc), wall)
	_fb(hn, zc, 0.45, 0.05, 0.1, 0.9, w, M["stone"])
	_fb(hn, zc, h - 0.1, 0.25, 0.5, 0.25, w + 0.1, M["sill"])
	var roof := U.box(hn, Vector3(min(4.6, depth + 1.0), 0.16, w + 0.3), Vector3(1.6, h + 0.75, zc), M["roof"])
	roof.rotation.z = 0.42
	var wood_cols := [Color(0.45, 0.3, 0.2), Color(0.25, 0.35, 0.3), Color(0.3, 0.33, 0.45), Color(0.55, 0.5, 0.42), Color(0.5, 0.22, 0.18)]
	var wc: Color = wood_cols[rng.randi() % wood_cols.size()]
	var shut := pbr("wood", 1.5, wc * 1.6, wc, wc * 0.7)
	var cols := int(max(1.0, floor(w / (3.2 if simple else 2.5))))
	var step := w / cols
	var bay := not simple and rng.randf() < 0.5 and cols >= 2
	var bay_col := rng.randi() % cols if bay else -1
	for f in range(1, floors):
		var y := f * fh + 1.75
		for c in cols:
			if c == bay_col and f <= 2:
				continue
			_window(hn, z0 - step * (c + 0.5), y, 1.0, 1.55, shut if (not simple and rng.randf() < 0.7) else null, rng.randf() < 0.3)
	if not simple:
		_fb(hn, zc, fh + 0.25, 0.08, 0.16, 0.22, w, M["sill"])
	if bay_col >= 0:
		var z := z0 - step * (bay_col + 0.5)
		var bh: float = fh * mini(2, floors - 1)
		var by: float = fh + bh * 0.5 + 0.3
		var bm := pbr("wood", 0.9, wc * 1.9, wc * 1.3, wc)
		U.box(hn, Vector3(0.9, bh, 2.3), Vector3(-0.45, by, z), bm)
		_fb(hn, z, by + bh * 0.5 + 0.08, 0.5, 1.15, 0.14, 2.55, M["sill"])
		_fb(hn, z, by - bh * 0.5 - 0.06, 0.5, 1.05, 0.12, 2.45, M["sill"])
		for f in range(1, mini(3, floors)):
			for d in [-0.55, 0.55]:
				_window(hn, z + d, f * fh + 1.75, 0.75, 1.5, null, rng.randf() < 0.45, 0.9)
	# zemin kat
	var door_z := z0 - step * 0.5
	var dm := pbr("wood", 1.2, wc * 1.2, wc, wc * 0.6)
	_fb(hn, door_z, 1.15, 0.06, 0.12, 2.3, 1.15, dm)
	_fb(hn, door_z, 2.42, 0.1, 0.2, 0.22, 1.5, M["sill"])
	if not simple and cols >= 2 and rng.randf() < 0.5:
		var sz := z0 - step * (cols * 0.5 + 0.5)
		var sw: float = min(w - 2.6, 3.4)
		_fb(hn, sz, 1.5, 0.04, 0.06, 1.9, sw, M["glass_lit"], false)
		_fb(hn, sz, 1.5, 0.02, 0.1, 2.1, sw + 0.2, dm)
		var ac: Color = [Color(0.6, 0.12, 0.1), Color(0.12, 0.3, 0.42), Color(0.75, 0.6, 0.3), Color(0.2, 0.38, 0.22)][rng.randi() % 4]
		var aw := _fb(hn, sz, 2.95, 0.75, 1.6, 0.05, sw + 0.5, U.mat(ac, 0.95))
		aw.rotation.z = -0.3
	elif cols >= 2:
		_window(hn, z0 - step * (cols - 0.5), 1.75, 1.0, 1.4, null if simple else shut, false)
	if rng.randf() < (0.35 if simple else 0.6):
		_lantern(hn, Vector3(-0.45, 3.0, door_z + 1.0))

# Blok: sides içinde "N","S","E","W" (kuzey = -z). Yalnızca sokağa bakan kenarları ver.
func block(x0: float, z0: float, x1: float, z1: float, sides: String, simple := false) -> void:
	blocks.append(Rect2(x0, z0, x1 - x0, z1 - z0))
	var depth: float = min(7.0, min(x1 - x0, z1 - z0))
	# çekirdek dolgu (çarpışma + arkası boş kalmasın)
	var core := StaticBody3D.new()
	core.position = Vector3((x0 + x1) * 0.5, 3.0, (z0 + z1) * 0.5)
	add_child(core)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(x1 - x0 - 0.2, 6.0, z1 - z0 - 0.2)
	cs.shape = bs
	core.add_child(cs)
	var defs := {
		"S": [Vector3(x1, 0, z1), Vector3(0, 0, 1), x1 - x0],
		"N": [Vector3(x0, 0, z0), Vector3(0, 0, -1), x1 - x0],
		"E": [Vector3(x1, 0, z0), Vector3(1, 0, 0), z1 - z0],
		"W": [Vector3(x0, 0, z1), Vector3(-1, 0, 0), z1 - z0],
	}
	for k in defs:
		if not sides.contains(k):
			continue
		var n: Vector3 = defs[k][1]
		var d := n.cross(Vector3.UP)
		var row := Node3D.new()
		row.transform = Transform3D(Basis(-n, Vector3.UP, -d), defs[k][0])
		add_child(row)
		var length: float = defs[k][2]
		var z := 0.0
		while z > -length + 0.1:
			var w := rng.randf_range(11.0, 15.0) if simple else rng.randf_range(6.0, 9.5)
			var left := length + z
			if left - w < 5.0:
				w = left
			_house(row, z, w, rng.randi_range(3, 4), depth, simple)
			z -= w

func wall(x0: float, z0: float, x1: float, z1: float, h: float, m: Material) -> StaticBody3D:
	return U.solid(self, Vector3(x1 - x0, h, z1 - z0), Vector3((x0 + x1) * 0.5, h * 0.5, (z0 + z1) * 0.5), m)

func prop(id: String, p: Vector3, rot_y := 0.0, solid_r := 0.0) -> Node3D:
	var path := "res://assets/ph/models/%s/%s.gltf" % [id, id]
	var n: Node3D
	if ResourceLoader.exists(path):
		n = (load(path) as PackedScene).instantiate()
	else:
		n = Node3D.new()
		U.box(n, Vector3(0.7, 0.7, 0.7), Vector3(0, 0.35, 0), M["crate"])
	n.position = p
	n.rotation.y = rot_y
	add_child(n)
	if solid_r > 0.0:
		var sb := StaticBody3D.new()
		sb.position = p + Vector3(0, 0.6, 0)
		add_child(sb)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = solid_r
		sh.height = 1.2
		cs.shape = sh
		sb.add_child(cs)
	return n

func crate(p: Vector3, s := 1.0, rot_y := 0.0) -> void:
	var b := U.solid(self, Vector3(s, s, s), p + Vector3(0, s * 0.5, 0), M["crate"])
	b.rotation.y = rot_y

func wire(a: Vector3, b: Vector3, r := 0.012) -> void:
	var c := U.cyl(self, r, a.distance_to(b), (a + b) * 0.5, M["iron"])
	c.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
	c.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func laundry(a: Vector3, b: Vector3) -> void:
	wire(a, b, 0.008)
	var n := int(a.distance_to(b) / 1.1)
	for k in range(1, n):
		var cc := Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.5), rng.randf_range(0.7, 0.95))
		var cl := U.box(self, Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.5, 0.9), 0.015), a.lerp(b, float(k) / n) + Vector3(0, -0.36, 0), U.mat(cc, 0.95))
		cl.rotation.y = atan2(-(b - a).z, (b - a).x)

func mosque(c: Vector3, sc := 1.0) -> void:
	var far := U.mat(Color(0.42, 0.36, 0.38), 1.0)
	U.box(self, Vector3(40, 22, 40) * sc, c + Vector3(0, 11, 0) * sc, far)
	U.sph(self, 18.0 * sc, c + Vector3(0, 22, 0) * sc, far).scale.y = 0.8
	for dx in [-24.0, 24.0]:
		U.cyl(self, 1.3 * sc, 56.0 * sc, c + Vector3(dx, 28, 18) * sc, far)
		U.cyl(self, 1.5 * sc, 8.0 * sc, c + Vector3(dx, 60, 18) * sc, far, 0.0)

# Uzak evleri gizle (performans)
func cull(from: Vector3, delta: float) -> void:
	cull_t -= delta
	if cull_t > 0.0:
		return
	cull_t = 0.4
	for h in houses:
		(h[0] as Node3D).visible = (h[1] as Vector3).distance_to(from) < cull_dist
