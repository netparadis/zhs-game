class_name Gfx
extends Node3D
# Grafik test sahnesi. mode: "3d" = İstanbul sokağı, "photo" = gerçek fotoğraf (HDRI) arka plan
var mode := "3d"
var touch: TouchPad
var hero: Hero
var rng := RandomNumberGenerator.new()
var M := {}
var portal_light: OmniLight3D
var t := 0.0
const TEX := "res://assets/ph/tex/"
const HW := 4.2  # sokağın yarı genişliği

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

func _ready() -> void:
	rng.seed = 11
	if mode == "photo":
		_build_photo()
	else:
		_build_3d()
	hero = Hero.new()
	hero.touch = touch
	add_child(hero)
	hero.global_position = Vector3(0, 0.05, -4.0) if mode == "3d" else Vector3(0, 0.05, 0)

func _process(delta: float) -> void:
	t += delta
	if portal_light:
		portal_light.light_energy = 3.2 + sin(t * 7.0) * 0.5 + sin(t * 13.0) * 0.3

# ---------- ortam ----------
func _env(hdri: String, sun_rot: Vector3, sun_col: Color, sun_e: float, fog: Color, fog_d: float, sky_e := 1.0, amb := 0.85, expo := 0.85) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var path := "res://assets/ph/hdri/%s.hdr" % hdri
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
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = amb
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = expo
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	if fog_d > 0.0:
		env.fog_enabled = true
		env.fog_light_color = fog
		env.fog_density = fog_d
		env.fog_sky_affect = 0.2
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = sun_rot
	sun.light_color = sun_col
	sun.light_energy = sun_e
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.04
	sun.shadow_blur = 1.5
	add_child(sun)

# ---------- cephe yardımcıları ----------
# Cephe koordinatı: s = taraf (-1 sol, +1 sağ), z, y, out = duvardan sokağa doğru çıkıntı
func _fb(s: float, z: float, y: float, out: float, depth: float, h: float, w: float, m: Material, shadow := true) -> MeshInstance3D:
	var b := U.box(self, Vector3(depth, h, w), Vector3(s * (HW - out), y, z), m)
	if not shadow:
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b

func _window(s: float, z: float, y: float, w: float, h: float, frame: Material, shut: Material, lit: bool, out := 0.0) -> void:
	var glass: Material = M["glass_lit"] if lit else M["glass"]
	_fb(s, z, y, out + 0.03, 0.06, h, w, glass, false)
	var ft := 0.09
	_fb(s, z, y + h * 0.5 + ft * 0.5, out + 0.07, 0.14, ft, w + ft * 2.0, frame)
	_fb(s, z, y - h * 0.5 - ft * 0.5, out + 0.07, 0.14, ft, w + ft * 2.0, frame)
	_fb(s, z - w * 0.5 - ft * 0.5, y, out + 0.07, 0.14, h, ft, frame)
	_fb(s, z + w * 0.5 + ft * 0.5, y, out + 0.07, 0.14, h, ft, frame)
	_fb(s, z, y, out + 0.05, 0.05, h, 0.05, frame, false)
	_fb(s, z, y + h * 0.18, out + 0.05, 0.05, 0.05, w, frame, false)
	_fb(s, z, y - h * 0.5 - 0.16, out + 0.14, 0.3, 0.08, w + 0.4, M["sill"])
	if shut:
		for d in [-1.0, 1.0]:
			var sh := _fb(s, z + d * (w * 0.5 + ft + w * 0.24), y, out + 0.12, 0.05, h, w * 0.5, shut)
			sh.rotation.y = d * s * 0.35

func _house(s: float, z0: float, w: float, floors: int, slot: String, tint: Color, bay: bool, shop: bool) -> void:
	var fh := 3.1
	var h := floors * fh + 0.5
	var zc := z0 - w * 0.5
	var wall := pbr(slot, 0.42, tint, Color(0.75, 0.62, 0.45), Color(0.6, 0.5, 0.36))
	U.solid(self, Vector3(7.0, h, w - 0.04), Vector3(s * (HW + 3.5), h * 0.5, zc), wall)
	# taş kaide, kat silmesi, saçak, çatı
	_fb(s, zc, 0.45, 0.05, 0.1, 0.9, w, M["stone"])
	_fb(s, zc, fh + 0.25, 0.08, 0.16, 0.22, w, M["sill"])
	_fb(s, zc, h - 0.1, 0.25, 0.5, 0.25, w + 0.1, M["sill"])
	var roof := U.box(self, Vector3(4.6, 0.16, w + 0.3), Vector3(s * (HW + 1.6), h + 0.75, zc), M["roof"])
	roof.rotation.z = s * 0.42
	var wood_cols := [Color(0.45, 0.3, 0.2), Color(0.25, 0.35, 0.3), Color(0.3, 0.33, 0.45), Color(0.55, 0.5, 0.42), Color(0.5, 0.22, 0.18)]
	var wc: Color = wood_cols[rng.randi() % wood_cols.size()]
	var frame := pbr("wood", 1.5, Color(0.9, 0.88, 0.82), Color(0.8, 0.78, 0.7), Color(0.65, 0.62, 0.55))
	var shut := pbr("wood", 1.5, wc * 1.6, wc, wc * 0.7)
	var cols := int(max(2.0, floor(w / 2.5)))
	var step := w / cols
	var bay_col := rng.randi() % cols if bay else -1
	for f in range(1, floors):
		var y := f * fh + 1.75
		for c in cols:
			var z := z0 - step * (c + 0.5)
			if c == bay_col and f <= 2:
				continue
			_window(s, z, y, 1.0, 1.55, frame, shut if rng.randf() < 0.8 else null, rng.randf() < 0.3)
	if bay_col >= 0:
		# cumba (çıkma)
		var z := z0 - step * (bay_col + 0.5)
		var bh: float = fh * mini(2, floors - 1)
		var by: float = fh + bh * 0.5 + 0.3
		var bm := pbr("wood", 0.9, wc * 1.9, wc * 1.3, wc)
		var b := U.box(self, Vector3(0.9, bh, 2.3), Vector3(s * (HW - 0.45), by, z), bm)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_fb(s, z, by + bh * 0.5 + 0.08, 0.5, 1.15, 0.14, 2.55, M["sill"])
		_fb(s, z, by - bh * 0.5 - 0.06, 0.5, 1.05, 0.12, 2.45, M["sill"])
		for d in [-0.9, 0.9]:
			var br := _fb(s, z + d, by - bh * 0.5 - 0.45, 0.35, 0.75, 0.1, 0.1, frame)
			br.rotation.z = s * 0.75
		for f in range(1, mini(3, floors)):
			for d in [-0.55, 0.55]:
				_window(s, z + d, f * fh + 1.75, 0.75, 1.5, frame, null, rng.randf() < 0.45, 0.9)
	# zemin kat: kapı + vitrin
	var door_z := z0 - step * 0.5
	var dm := pbr("wood", 1.2, wc * 1.2, wc, wc * 0.6)
	_fb(s, door_z, 1.15, 0.06, 0.12, 2.3, 1.15, dm)
	_fb(s, door_z, 2.42, 0.1, 0.2, 0.22, 1.5, M["sill"])
	_fb(s, door_z, 0.08, 0.3, 0.6, 0.16, 1.5, M["stone"])
	U.sph(self, 0.04, Vector3(s * (HW - 0.16), 1.1, door_z - 0.4), M["brass"])
	if shop:
		var sz := z0 - step * (cols * 0.5 + 0.5)
		var sw: float = min(w - 2.6, 3.4)
		_fb(s, sz, 1.5, 0.04, 0.06, 1.9, sw, M["glass_lit"], false)
		_fb(s, sz, 2.52, 0.08, 0.16, 0.16, sw + 0.2, dm)
		_fb(s, sz, 0.48, 0.08, 0.16, 0.16, sw + 0.2, dm)
		for d in [-0.5, 0.0, 0.5]:
			_fb(s, sz + d * sw, 1.5, 0.08, 0.14, 1.9, 0.1, dm)
		var ac: Color = [Color(0.6, 0.12, 0.1), Color(0.12, 0.3, 0.42), Color(0.75, 0.6, 0.3), Color(0.2, 0.38, 0.22)][rng.randi() % 4]
		var aw := _fb(s, sz, 2.95, 0.75, 1.6, 0.05, sw + 0.5, U.mat(ac, 0.95))
		aw.rotation.z = -s * 0.3
		var l := OmniLight3D.new()
		l.position = Vector3(s * (HW - 0.9), 2.2, sz)
		l.light_color = Color(1.0, 0.74, 0.45)
		l.light_energy = 1.4
		l.omni_range = 6.5
		add_child(l)
	else:
		_window(s, z0 - step * (cols - 0.5), 1.75, 1.0, 1.4, frame, shut, false)
	# duvar feneri
	if rng.randf() < 0.7:
		_lantern(Vector3(s * (HW - 0.45), 3.0, door_z + 1.0), s)

func _lantern(p: Vector3, s: float) -> void:
	var iron: Material = M["iron"]
	U.box(self, Vector3(0.45, 0.04, 0.04), p + Vector3(s * 0.22, 0.25, 0), iron)
	U.box(self, Vector3(0.18, 0.3, 0.18), p, U.mat(Color(1.0, 0.8, 0.5), 0.3, Color(1.0, 0.72, 0.4), 3.5))
	U.box(self, Vector3(0.24, 0.04, 0.24), p + Vector3(0, 0.17, 0), iron)
	U.box(self, Vector3(0.24, 0.04, 0.24), p + Vector3(0, -0.17, 0), iron)
	var l := OmniLight3D.new()
	l.position = p + Vector3(-s * 0.3, 0, 0)
	l.light_color = Color(1.0, 0.72, 0.42)
	l.light_energy = 1.6
	l.omni_range = 7.0
	add_child(l)

func _prop(id: String, p: Vector3, rot_y := 0.0, sc := 1.0) -> bool:
	var path := "res://assets/ph/models/%s/%s.gltf" % [id, id]
	if not ResourceLoader.exists(path):
		return false
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = p
	n.rotation.y = rot_y
	n.scale = Vector3(sc, sc, sc)
	add_child(n)
	return true

func _wire(a: Vector3, b: Vector3, m: Material, r := 0.012) -> void:
	var c := U.cyl(self, r, a.distance_to(b), (a + b) * 0.5, m)
	c.look_at_from_position((a + b) * 0.5, b, Vector3.UP)
	c.rotate_object_local(Vector3.RIGHT, PI / 2.0)

func _base_mats() -> void:
	M["glass"] = U.mat(Color(0.05, 0.07, 0.09), 0.08, Color(0, 0, 0), 0.0, 0.6)
	M["glass_lit"] = U.mat(Color(0.4, 0.28, 0.15), 0.12, Color(1.0, 0.66, 0.32), 0.5, 0.3)
	M["sill"] = pbr("stone", 0.8, Color(0.92, 0.9, 0.86), Color(0.7, 0.68, 0.62), Color(0.55, 0.53, 0.5))
	M["stone"] = pbr("stone", 0.5, Color(0.8, 0.78, 0.75), Color(0.5, 0.48, 0.45), Color(0.38, 0.36, 0.34))
	M["roof"] = pbr("roof", 0.6, Color(1, 1, 1), Color(0.6, 0.3, 0.2), Color(0.45, 0.22, 0.15))
	M["iron"] = U.mat(Color(0.06, 0.06, 0.07), 0.5, Color(0, 0, 0), 0.0, 0.8)
	M["brass"] = U.mat(Color(0.8, 0.6, 0.25), 0.3, Color(0, 0, 0), 0.0, 1.0)

func _build_3d() -> void:
	_env("sky", Vector3(deg_to_rad(-36), deg_to_rad(196), 0), Color(1.0, 0.7, 0.48), 1.5, Color(0.72, 0.5, 0.42), 0.007, 0.75, 0.8, 0.8)
	_base_mats()
	var ground := pbr("ground", 0.45, Color(0.6, 0.57, 0.55), Color(0.36, 0.34, 0.32), Color(0.2, 0.19, 0.18))
	U.solid(self, Vector3(40, 1, 140), Vector3(0, -0.5, -40), ground)
	# kaldırım taşları
	for s in [-1.0, 1.0]:
		U.solid(self, Vector3(0.9, 0.14, 100), Vector3(s * (HW - 0.45), 0.07, -40), M["stone"])
	# su birikintileri
	var wet := U.mat(Color(0.05, 0.05, 0.06), 0.03, Color(0, 0, 0), 0.0, 0.9)
	for i in 7:
		var pd := U.cyl(self, rng.randf_range(0.5, 1.2), 0.012, Vector3(rng.randf_range(-2.6, 2.6), 0.004, -6.0 - i * 9.5 + rng.randf_range(-2, 2)), wet)
		pd.scale = Vector3(1.0, 1.0, rng.randf_range(0.5, 1.6))
		pd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# evler
	var slots := ["wall_a", "wall_b", "wall_c", "wall_d", "wall_e", "brick"]
	var tints := [Color(1, 1, 1), Color(1, 0.96, 0.9), Color(0.92, 0.95, 1.0), Color(1.0, 0.92, 0.85)]
	for s in [-1.0, 1.0]:
		var z := 8.0
		var i := 0
		while z > -78.0:
			var w := rng.randf_range(6.0, 9.5)
			var fl := rng.randi_range(3, 4)
			_house(s, z, w, fl, slots[(i + (0 if s < 0 else 3)) % slots.size()], tints[rng.randi() % tints.size()], rng.randf() < 0.6, rng.randf() < 0.55)
			z -= w
			i += 1
	# arkası kapalı
	U.solid(self, Vector3(30, 14, 4), Vector3(0, 7, 12), pbr("wall_e", 0.42))
	# teller, çamaşır ipleri
	var cable := U.mat(Color(0.03, 0.03, 0.03), 0.7)
	for i in 9:
		var z := -4.0 - i * 8.0
		_wire(Vector3(-HW, rng.randf_range(6.5, 9.0), z), Vector3(HW, rng.randf_range(6.5, 9.0), z + rng.randf_range(-2.5, 2.5)), cable)
	for i in 3:
		var z := -14.0 - i * 21.0
		var y := 5.4
		_wire(Vector3(-HW, y, z), Vector3(HW, y, z), cable, 0.008)
		for k in 6:
			var cc := Color.from_hsv(rng.randf(), rng.randf_range(0.1, 0.5), rng.randf_range(0.7, 0.95))
			var cl := U.box(self, Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.5, 0.9), 0.015), Vector3(-2.8 + k * 1.1, y - 0.36, z), U.mat(cc, 0.95))
			cl.rotation.x = rng.randf_range(-0.08, 0.08)
	# eşyalar (Poly Haven modelleri varsa)
	var props := [["WoodenTable_01", Vector3(-3.0, 0.14, -9.0), 0.3], ["WoodenChair_01", Vector3(-2.3, 0.14, -9.9), 2.0], ["WoodenChair_01", Vector3(-3.1, 0.14, -8.0), -0.6], ["Barrel_01", Vector3(3.3, 0.14, -15.0), 0.0], ["Barrel_01", Vector3(3.2, 0.14, -16.1), 1.0], ["CheeseBox_01", Vector3(3.1, 0.14, -13.6), 0.4], ["CoffeeCart_01", Vector3(-2.9, 0.14, -27.0), 1.57], ["CheeseBox_01", Vector3(-3.2, 0.14, -41.0), 0.2], ["Barrel_01", Vector3(-3.3, 0.14, -42.2), 0.5], ["WoodenTable_01", Vector3(3.0, 0.14, -50.0), 1.4]]
	var crate := pbr("wood", 1.3, Color(1, 1, 1), Color(0.5, 0.36, 0.2), Color(0.35, 0.25, 0.14))
	for p in props:
		if not _prop(p[0], p[1], p[2]):
			U.solid(self, Vector3(0.7, 0.7, 0.7), (p[1] as Vector3) + Vector3(0, 0.35, 0), crate).rotation.y = p[2]
	# sokak sonu: taş kemer + portal
	var zend := -78.0
	var st := pbr("stone", 0.35, Color(0.8, 0.78, 0.74), Color(0.5, 0.48, 0.45), Color(0.38, 0.36, 0.34))
	U.solid(self, Vector3(3.2, 12, 2.5), Vector3(-3.0, 6, zend), st)
	U.solid(self, Vector3(3.2, 12, 2.5), Vector3(3.0, 6, zend), st)
	U.solid(self, Vector3(9.2, 7.2, 2.5), Vector3(0, 8.4, zend), st)
	U.solid(self, Vector3(9.2, 12, 1.0), Vector3(0, 6, zend - 1.6), U.mat(Color(0.02, 0.02, 0.03)))
	_portal(Vector3(0, 2.45, zend + 1.35))
	# uzakta cami silueti
	var far := U.mat(Color(0.42, 0.36, 0.38), 1.0)
	var c := Vector3(26, 0, -150)
	U.box(self, Vector3(40, 22, 40), c + Vector3(0, 11, 0), far)
	U.sph(self, 18.0, c + Vector3(0, 22, 0), far).scale.y = 0.8
	for dx in [-24.0, 24.0]:
		U.cyl(self, 1.3, 56.0, c + Vector3(dx, 28, 18), far)
		U.cyl(self, 1.5, 8.0, c + Vector3(dx, 60, 18), far, 0.0)

func _portal(p: Vector3) -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i), hash(i+vec2(1,0)), f.x), mix(hash(i+vec2(0,1)), hash(i+vec2(1,1)), f.x), f.y); }
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float sw = a + (1.0 - r) * 4.5 - TIME * 1.3;
	float n = noise(vec2(sw * 2.2, r * 5.0 - TIME * 0.9)) * 0.6 + noise(vec2(sw * 5.0, r * 11.0 + TIME * 1.6)) * 0.4;
	float arms = pow(n, 1.6);
	float edge = smoothstep(1.0, 0.86, r);
	float ring = smoothstep(0.62, 0.9, r) * edge;
	float core = smoothstep(0.95, 0.0, r);
	vec3 deep = vec3(0.10, 0.03, 0.35);
	vec3 mid = vec3(0.45, 0.25, 1.0);
	vec3 hot = vec3(0.9, 0.85, 1.0);
	vec3 col = mix(deep, mid, arms) * (0.5 + core) + hot * ring * (0.7 + arms * 1.6) + hot * pow(core, 6.0) * 0.8;
	ALBEDO = col * 1.8;
	ALPHA = edge * clamp(0.55 + arms * 0.6 + ring, 0.0, 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(4.4, 4.4)
	var mi := U.mi(self, q, p, sm)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	U.cyl(self, 2.1, 0.02, p + Vector3(0, 0, -0.06), U.mat(Color(0.01, 0.0, 0.03), 1.0)).rotation.x = PI / 2.0
	# metal halka
	var tm := TorusMesh.new()
	tm.inner_radius = 2.05
	tm.outer_radius = 2.3
	tm.rings = 48
	tm.ring_segments = 12
	U.mi(self, tm, p + Vector3(0, 0, -0.02), U.mat(Color(0.16, 0.15, 0.18), 0.35, Color(0.3, 0.2, 0.8), 0.25, 0.9)).rotation.x = PI / 2.0
	portal_light = OmniLight3D.new()
	portal_light.position = p + Vector3(0, 0, 1.6)
	portal_light.light_color = Color(0.6, 0.42, 1.0)
	portal_light.light_energy = 3.2
	portal_light.omni_range = 20.0
	portal_light.shadow_enabled = true
	add_child(portal_light)
	var ps := CPUParticles3D.new()
	ps.position = p + Vector3(0, 0, 0.1)
	ps.amount = 60
	ps.lifetime = 2.2
	ps.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	ps.emission_ring_axis = Vector3(0, 0, 1)
	ps.emission_ring_radius = 2.0
	ps.emission_ring_inner_radius = 1.7
	ps.emission_ring_height = 0.1
	ps.direction = Vector3(0, 0, 1)
	ps.spread = 35.0
	ps.gravity = Vector3(0, 0.25, 0)
	ps.initial_velocity_min = 0.3
	ps.initial_velocity_max = 1.2
	ps.scale_amount_min = 0.5
	ps.scale_amount_max = 1.2
	var sq := QuadMesh.new()
	sq.size = Vector2(0.06, 0.06)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.8, 0.7, 1.0)
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sq.material = pmat
	ps.mesh = sq
	add_child(ps)

func _build_photo() -> void:
	# Gerçek 360° fotoğraf arka plan + 3B karakter
	_env("street", Vector3(deg_to_rad(-50), deg_to_rad(30), 0), Color(1.0, 0.96, 0.9), 0.45, Color(0, 0, 0), 0.0, 0.6, 1.0, 0.8)
	_base_mats()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_tex = false;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 c = has_tex ? texture(tex, wp.xz * 0.45).rgb : vec3(0.3);
	ALBEDO = c * 0.42;
	ROUGHNESS = 0.85;
	ALPHA = smoothstep(7.0, 2.5, length(wp.xz));
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	if ResourceLoader.exists(TEX + "ground_diff.jpg"):
		sm.set_shader_parameter("tex", load(TEX + "ground_diff.jpg"))
		sm.set_shader_parameter("has_tex", true)
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 16)
	U.mi(self, pm, Vector3(0, 0, 0), sm)
	var sb := StaticBody3D.new()
	add_child(sb)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(200, 1, 200)
	cs.shape = bs
	cs.position.y = -0.5
	sb.add_child(cs)
